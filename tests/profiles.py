"""一時ホームで環境別の配置と設定ファイルの取り込みを検証する。"""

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


def check_wsl_helper(home, env):
    stub = home / "git.exe"
    stub.write_text("""#!/bin/sh
case "$*" in
    "credential-manager --version") exit "$USE_LEGACY" ;;
    "credential-manager get"|"credential-manager-core get")
        grep -q '^host=example.invalid$' || exit 1
        printf 'username=%s\\npassword=dummy\\n' "$1"
        ;;
    *) exit 1 ;;
esac
""")
    stub.chmod(0o755)
    for legacy, command in (("0", "credential-manager"), ("1", "credential-manager-core")):
        result = subprocess.run(
            ["git", "credential", "fill"], cwd=home, text=True, capture_output=True, check=True,
            env=dict(env, PATH=f"{home}:/usr/bin:/bin", USE_LEGACY=legacy, GIT_TERMINAL_PROMPT="0"),
            input="protocol=https\nhost=example.invalid\n\n",
        )
        assert f"username={command}" in result.stdout.splitlines()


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
            HOME=str(home), USERPROFILE=str(home), LOCALAPPDATA=str(home / "local"), GIT_CONFIG_NOSYSTEM="1",
            APPDATA=str(home / "AppData/Roaming"), MISE_OFFLINE="1",
            MISE_TILDE_HOME=str(home), MISE_CONFIG_DIR=str(home / ".config/mise"),
            MISE_STATE_DIR=str(home / "state"), MISE_CACHE_DIR=str(home / "cache"),
            MISE_DATA_DIR=str(home / "data"),
        )
        # 自宅用の外部取得と systemd の操作を隔離する。
        if personal:
            env["MISE_NO_HOOKS"] = "1"

        def mise(*args, project=False):
            """指定したコマンドを一時ホームまたはリポジトリで実行し、終了状態を確認して標準出力を返す。"""
            result = subprocess.run([MISE, *args], env=env, cwd=project_dir if project else home,
                                    capture_output=True, text=True, encoding="utf-8")
            assert result.returncode == 0, (args, result.stdout, result.stderr)
            return result.stdout.strip()

        local = home / ".config/mise/config.local.toml"
        local.parent.mkdir(parents=True)
        initial = "[settings]\njobs = 2\nhistory.enabled = true\n"
        local.write_text(initial)
        conf = local.parent / "conf.d"
        conf.mkdir()
        legacy = [conf / name for name in ("moepig-dotfiles.toml", "moepig-dotfiles-wsl.toml")]
        for path in legacy:
            path.write_text('[dotfiles]\n"~/' + path.stem + '" = { mode = "track" }\n')
        other = conf / "other.toml"
        other.write_text("# keep\n")
        gitconfig = home / ".gitconfig"
        existing_git = "[user]\n\tname = Test\n\temail = test@example.org\n[core]\n\teditor = vim\n"
        if profile != "home-dev-linux":
            gitconfig.write_text(existing_git)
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
        assert mise("settings", "get", "history.enabled", project=True) == "false"
        mise("dot", "apply", "--yes", project=True)
        assert all(path.exists() for path in legacy)
        assert local.read_text() == initial
        assert not (home / ".config/mise/config.toml").exists()
        for _ in range(2):
            mise("-E", profile, "dot", "apply", "--yes", project=True)
        mise("-E", profile, "dot", "status", "--missing", project=True)
        assert not (home / ".config/mise/config.toml").exists()
        assert not (home / "data/installs").exists()
        assert not (local.parent / ".gitconfig").exists()
        common = home / ".config/git/common.gitconfig"
        gcm = home / ".config/git/credential-manager-wsl.sh"
        source_dir = project_dir / "dotfiles"
        local_source = source_dir / ("home" if personal else "work") / "config.local.toml"
        assert local.read_bytes() == local_source.read_bytes()
        tools = tomllib.loads(local.read_text()).get("tools", {})
        assert tools.get("gh") == ("latest" if personal else None)
        assert gcm.exists() == (profile == "home-dev-wsl2")
        if personal:
            platform = profile.removeprefix("home-dev-")
            git_source = source_dir / f"git-{platform}" / ".gitconfig"
            assert gitconfig.read_bytes() == git_source.read_bytes()
            assert common.read_bytes() == (source_dir / "git/common.gitconfig").read_bytes()

            def git_values(key):
                return subprocess.check_output(
                    ["git", "config", "--global", "--includes", "--get-all", key],
                    cwd=home, env=env, text=True,
                ).splitlines()

            assert git_values("user.name") == ["moepig"]
            assert git_values("user.email") == ["5254984+moepig@users.noreply.github.com"]
            if platform == "linux":
                assert git_values("credential.helper") == ["", "manager"]
                assert git_values("credential.credentialStore") == ["cache"]
                assert git_values("credential.gitHubAuthModes") == ["device"]
            elif platform == "wsl2":
                assert git_values("credential.helper") == ["", "!sh ~/.config/git/credential-manager-wsl.sh"]
                assert gcm.read_bytes() == (source_dir / "git-wsl2" / gcm.name).read_bytes()
                check_wsl_helper(home, env)
            else:
                assert git_values("core.autocrlf") == ["false"]
                for host in ("github.com", "gist.github.com"):
                    assert git_values(f"credential.https://{host}.helper") == ["", "!gh auth git-credential"]
        else:
            assert gitconfig.read_text() == existing_git
            assert not common.exists()
        assert mise("settings", "get", "history.enabled") == "false"
        assert mise("settings", "get", "download_cache") == str(personal).lower()
        assert not any(path.exists() for path in legacy)
        assert other.read_text() == "# keep\n"
        assert not json.loads(mise("dot", "paths", "-J"))["entries"]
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

        relative = "wezterm/wezterm.lua" if expected == DESKTOP else "tmux/tmux.conf"
        target = home / ".config" / relative
        source = project_dir / "dotfiles" / relative
        partial = project_dir / "dotfiles" / ("vscode/settings.json" if expected == DESKTOP else "codex/config.toml")
        original = source.read_bytes()
        edited = original + (b"\n-- local edit\n" if expected == DESKTOP else b"\n# local edit\n")
        managed = partial.read_bytes()
        target.write_bytes(edited)
        updated = settings.read_text().replace("true", "false").replace("animations = false", "animations = true")
        settings.write_text(updated)
        local.write_text(local.read_text() + "jobs = 3\n")
        if personal:
            gitconfig.write_text(gitconfig.read_text() + "[alias]\n\tst = status\n")
            common.write_text(common.read_text() + "# local edit\n")
        capture = ("-E", profile, "dot", "add", "--local", "--changed", "--no-apply")
        mise(*capture, "--dry-run", project=True)
        assert source.read_bytes() == original
        mise(*capture, "--yes", project=True)
        assert source.read_bytes() == target.read_bytes() == edited
        assert partial.read_bytes() == managed
        assert local_source.read_bytes() == local.read_bytes()
        if personal:
            assert git_source.read_bytes() == gitconfig.read_bytes()
            assert (source_dir / "git/common.gitconfig").read_bytes() == common.read_bytes()
        assert not (home / "state/history/repo.git").exists()
        if personal:
            assert mise("settings", "get", "download_cache_max_size") == "500MiB"
            assert mise("settings", "get", "cache_prune_age") == "7d"
            env.pop("MISE_NO_HOOKS")
            if expected != DESKTOP:
                (local.parent / "config.toml").symlink_to(project_dir / "bootstrap/tools.toml")
            work = "work-win" if expected == DESKTOP else "work-wsl2"
            gitconfig.write_text(existing_git)
            mise("-E", work, "dot", "apply", "--yes", project=True)
            assert gitconfig.read_text() == existing_git
            assert not (local.parent / "config.toml").is_symlink()
            assert mise("settings", "get", "download_cache") == "false"
            assert local.read_bytes() == (source_dir / "work/config.local.toml").read_bytes()
            assert not (home / "state/history/repo.git").exists()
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
