"""一時ホームで各環境の配置対象、履歴、同期設定を検証する。"""

import json
import os
from pathlib import Path
import shutil
import subprocess
from tempfile import TemporaryDirectory
import tomllib

ROOT = Path(__file__).resolve().parents[1]
MISE = shutil.which("mise")
SHELL = {
    ".bashrc", ".codex/config.toml", ".config/bash/dotfiles.bashrc",
    ".config/bash/rc.d/10-prompt.bashrc", ".config/bash/rc.d/90-wezterm.bashrc",
    ".config/tmux/tmux.conf", ".config/tmux/git-pane-info.sh",
    ".config/tmux/copy-to-clipboard.sh",
}
DESKTOP = {".config/wezterm/wezterm.lua", "AppData/Roaming/Code/User/settings.json"}
DEV = SHELL | {".config/bash/rc.d/20-mise.bashrc"}
WSL = DEV | {".config/systemd/user/mise-upgrade.service", ".config/systemd/user/mise-upgrade.timer"}


def check(profile, expected):
    """指定した環境の設定を 2 回適用し、配置結果とグローバル設定を確認する。"""
    with TemporaryDirectory() as temp:
        home = Path(temp).resolve()
        # 実際のホームの mise 設定を親ディレクトリから読み込まないようにする。
        project_dir = home / "dotfiles"
        shutil.copytree(
            ROOT, project_dir,
            ignore=shutil.ignore_patterns(".git", ".claude", ".codex", "__pycache__"),
        )
        personal = profile.startswith("home-dev-")
        env = {k: v for k, v in os.environ.items() if not k.startswith(("MISE_", "XDG_", "GIT_"))}
        env.update(
            HOME=str(home), USERPROFILE=str(home), LOCALAPPDATA=str(home / "local"),
            APPDATA=str(home / "AppData/Roaming"), MISE_OFFLINE="1",
            MISE_TILDE_HOME=str(home), MISE_CONFIG_DIR=str(home / ".config/mise"),
            MISE_STATE_DIR=str(home / "state"), MISE_CACHE_DIR=str(home / "cache"),
            MISE_DATA_DIR=str(home / "data"),
        )
        # 自宅用の外部取得と systemd の操作を隔離し、仕事用の同期先解除は実行する。
        if personal:
            env["MISE_NO_HOOKS"] = "1"

        def mise(*args, project=False, success=True):
            """指定したコマンドを一時ホームまたはリポジトリで実行し、終了状態を確認して標準出力を返す。"""
            result = subprocess.run([MISE, *args], env=env, cwd=project_dir if project else home,
                                    capture_output=True, text=True, encoding="utf-8")
            assert (result.returncode == 0) == success, (args, result.stdout, result.stderr)
            return result.stdout.strip()

        local = home / ".config/mise/config.local.toml"
        local.parent.mkdir(parents=True)
        initial = '[settings]\njobs = 2\nhistory.sync = "sync"\n'
        if not personal:
            initial += '[history.origin]\nurl = "file:///unused"\nbranch = "main"\n'
        local.write_text(initial)
        if expected == DESKTOP:
            settings = home / "AppData/Roaming/Code/User/settings.json"
            settings.parent.mkdir(parents=True)
            settings.write_text('{\n  // keep\n  "[terraform]": {"other": true},\n}\n')
        else:
            settings = home / ".codex/config.toml"
            settings.parent.mkdir()
            settings.write_text('# keep\n[tui]\nother = true\nanimations = true\n')
            (home / ".bashrc").write_text("export KEEP=1\n")

        mise("trust", project=True)
        # 環境別ファイルを 1 つだけ読み込み、開発ツールがプロジェクト設定に混入しないことを確認する。
        configs = json.loads(mise("-E", profile, "config", "ls", "-J", project=True))
        assert not any(c["tools"] for c in configs), configs
        project_configs = {Path(c["path"]).name for c in configs if Path(c["path"]).parent == project_dir}
        assert project_configs == {"mise.toml", f"mise.{profile}.toml"}, configs
        mise("dot", "apply", "--dry-run", project=True)
        assert local.read_text() == initial
        assert not (home / ".config/mise/config.toml").exists()
        for _ in range(2):
            mise("-E", profile, "dot", "apply", "--yes", project=True)
        mise("-E", profile, "dot", "status", "--missing", project=True)
        assert not (home / ".config/mise/config.toml").exists()
        assert not (home / "data/installs").exists()
        # 履歴設定の確認は環境名を指定せず、リポジトリ外から行う。
        assert mise("settings", "get", "history.enabled") == str(personal).lower()
        assert mise("settings", "get", "history.sync") == "manual"
        assert mise("settings", "get", "download_cache") == str(personal).lower()
        assert mise("settings", "get", "jobs") == "2"
        assert "origin" not in tomllib.loads(local.read_text()).get("history", {})
        paths = json.loads(mise("dot", "paths", "-J"))
        assert not paths["invalid"] and not paths["incomplete"]
        assert all(e["mode"] == "track" and e["files"] == 1 for e in paths["entries"])
        tracked = set()
        for entry in paths["entries"]:
            path = entry["path"].replace("\\", "/")
            tracked.add(home / path[2:] if path.startswith("~/") else Path(path))
        assert tracked == ({home / p for p in expected} if personal else set()), tracked
        for path in WSL | DESKTOP:
            assert (home / path).is_file() == (path in expected), path
        assert not list(home.glob(".config/*/README.md"))
        if expected == DESKTOP:
            assert (home / ".config/wezterm/state/workspace").is_dir()
            assert all(t in settings.read_text() for t in ("// keep", '"other"', '"editor.formatOnSave"'))
        else:
            assert tomllib.loads(settings.read_text())["tui"] == {"other": True, "animations": False}
            assert "# keep" in settings.read_text()
            assert (home / ".bashrc").read_text().count("&& . ~/.config/bash/dotfiles.bashrc") == 1
            assert os.access(home / ".config/tmux/git-pane-info.sh", os.X_OK)
            assert settings.stat().st_mode & 0o777 == 0o600

        history = home / "state/history/repo.git"
        assert history.exists() == personal
        if personal:
            assert mise("settings", "get", "download_cache_max_size") == "500MiB"
            assert mise("settings", "get", "cache_prune_age") == "7d"
            assert json.loads(mise("dot", "status", "-J"))["history"]["checkpoints"] > 0
            # 自宅の設定が残る端末でも、仕事用に切り替えた後は新しい内容を保存しない。
            before = mise("dot", "history")
            env.pop("MISE_NO_HOOKS")
            settings.write_text(settings.read_text() + "\n")
            if expected != DESKTOP:
                (local.parent / "config.toml").symlink_to(project_dir / "bootstrap/tools.toml")
            work = "work-win" if expected == DESKTOP else "work-wsl2"
            mise("-E", work, "dot", "apply", "--yes", project=True)
            assert not (local.parent / "config.toml").is_symlink()
            assert mise("dot", "history") == before
            assert not json.loads(mise("dot", "paths", "-J"))["entries"]
        mise("dot", "save", success=False)
        mise("dot", "sync", success=False)
        assert history.exists() == personal
        print(profile, "OK")


def check_setup():
    """一時ホームで旧リンクの移行と解除を試し、他の設定を上書きしないことを確認する。"""
    with TemporaryDirectory() as temp:
        home = Path(temp)
        config = home / ".config/mise/config.toml"
        config.parent.mkdir(parents=True)
        # パッケージの導入を行わず、セットアップが install を呼んだことを確認する。
        stub = home / ".local/bin/mise"
        stub.parent.mkdir(parents=True)
        stub.write_text('#!/bin/sh\ntest "$1" = install && touch "$HOME/installed"\n')
        stub.chmod(0o755)
        setup = ROOT / "bootstrap/setup.sh"
        env = {"HOME": temp, "PATH": "/usr/bin:/bin"}
        config.symlink_to(ROOT / "mise/config.toml")
        subprocess.run([setup], env=env, check=True)
        assert config.samefile(ROOT / "bootstrap/tools.toml") and (home / "installed").exists()
        subprocess.run([setup, "--detach"], env=env, check=True)
        assert not config.is_symlink()
        config.write_text("[settings]\njobs = 3\n")
        assert subprocess.run([setup], env=env, capture_output=True).returncode != 0
        subprocess.run([setup, "--detach"], env=env, check=True)
        assert config.read_text() == "[settings]\njobs = 3\n"
        print("setup OK")


if __name__ == "__main__":
    if os.name != "nt":
        check_setup()
        check("home-dev-linux", DEV)
        check("home-dev-wsl2", WSL)
        check("work-wsl2", SHELL)
    check("home-dev-win", DESKTOP)
    check("work-win", DESKTOP)
