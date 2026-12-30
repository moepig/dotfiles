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
DEV = SHELL | {
    ".config/bash/rc.d/20-mise.bashrc",
    ".config/systemd/user/mise-upgrade.service", ".config/systemd/user/mise-upgrade.timer",
}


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
        if os.name != "nt":
            # 配置後のコマンドを記録し、外部取得や systemd の操作を避ける。
            for command in ("mise", "bash"):
                stub = home / command
                stub.write_text('#!/bin/sh\necho "${0##*/} $*" >> "$HOME/hooks.log"\n')
                stub.chmod(0o755)
            env["PATH"] = f"{home}:{env['PATH']}"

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
        if profile == "home-dev-linux-wsl2":
            (home / ".config/git").mkdir()
            (home / ".config/git/credential-manager-wsl.sh").write_text("legacy")
        if profile != "home-dev-linux-sub":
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
        if personal:
            definition = project_dir / "profiles" / profile / "mise.toml"
            mise("-C", str(definition.parent), "trust", project=True)
            before = json.loads(mise("-C", str(definition.parent), "config", "ls", "-J", project=True))
            assert {t for c in before for t in c["tools"]} == set(tomllib.loads(definition.read_text())["tools"])
        mise("dot", "apply", "--yes", project=True)
        assert all(path.exists() for path in legacy)
        assert local.read_text() == initial
        assert not (home / ".config/mise/config.toml").exists()
        for _ in range(2):
            mise("-E", profile, "dot", "apply", "--yes", project=True)
        if os.name != "nt":
            log = home / "hooks.log"
            hooks = []
            if expected == DEV:
                scripts = project_dir / "profiles/type_home-dev-linux/post-dotfiles"
                hooks = [
                    f"bash {scripts}/shell-extras.sh",
                    f"bash {scripts}/enable-upgrade.sh",
                ]
            assert (log.read_text().splitlines() if log.exists() else []) == hooks * 2
        mise("-E", profile, "dot", "status", "--missing", project=True)
        assert not (home / ".config/mise/config.toml").exists()
        assert not (home / "data/installs").exists()
        assert not (local.parent / ".gitconfig").exists()
        common = home / ".config/git/common.gitconfig"
        gcm = home / ".config/git/credential-manager-wsl.sh"
        source_dir = project_dir / "dotfiles"
        local_source = source_dir / "mise" / ("home" if personal else "work") / "config.local.toml"
        assert local.read_bytes() == local_source.read_bytes()
        tools = tomllib.loads(local.read_text()).get("tools", {})
        assert not tools
        windows_tools = conf / "moepig-win.toml"
        linux_tools = conf / "moepig-tools.toml"
        assert windows_tools.exists() == (profile == "home-dev-win")
        assert linux_tools.exists() == (expected == DEV)
        active = {tool for c in json.loads(mise("config", "ls", "-J")) for tool in c["tools"]}
        if personal:
            fragment = windows_tools if expected == DESKTOP else linux_tools
            assert fragment.read_bytes() == definition.read_bytes()
            assert active == set(tomllib.loads(definition.read_text())["tools"])
            if expected == DEV:
                assert {"gh", "tmux", "go"} <= active
                assert mise("settings", "get", "minimum_release_age") == "3d"
            else:
                assert active == {"gh"}
        else:
            assert not active
        assert not gcm.exists()

        def git_values(key):
            return subprocess.check_output(
                ["git", "config", "--global", "--includes", "--get-all", key],
                cwd=home, env=env, text=True,
            ).splitlines()

        if personal:
            if os.name != "nt":
                stub = home / "gh"
                stub.write_text("""#!/bin/sh
test "$*" = "auth git-credential get" || exit 1
printf 'username=test\\npassword=dummy\\n'
""")
                stub.chmod(0o755)
            for host in ("github.com", "gist.github.com"):
                assert git_values(f"credential.https://{host}.helper") == ["", "!gh auth git-credential"]
                if os.name != "nt":
                    result = subprocess.run(
                        ["git", "credential", "fill"], cwd=home, text=True, capture_output=True, check=True,
                        env=dict(env, PATH=f"{home}:/usr/bin:/bin", GIT_TERMINAL_PROMPT="0"),
                        input=f"protocol=https\nhost={host}\n\n",
                    )
                    assert "password=dummy" in result.stdout.splitlines()
            platform = "win" if expected == DESKTOP else "linux"
            git_source = source_dir / f"git-{platform}" / ".gitconfig"
            assert gitconfig.read_bytes() == git_source.read_bytes()
            assert common.read_bytes() == (source_dir / "git/common.gitconfig").read_bytes()
            assert git_values("user.name") == ["moepig"]
            assert git_values("user.email") == ["5254984+moepig@users.noreply.github.com"]
            if platform == "win":
                assert git_values("core.autocrlf") == ["false"]
        else:
            assert gitconfig.read_text() == existing_git
            assert git_values("user.name") == ["Test"]
            assert not common.exists()
        assert mise("settings", "get", "history.enabled") == "false"
        assert mise("settings", "get", "download_cache") == str(personal).lower()
        assert not any(path.exists() for path in legacy)
        assert other.read_text() == "# keep\n"
        assert not json.loads(mise("dot", "paths", "-J"))["entries"]
        for path in DEV | DESKTOP:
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
            work = "work-win" if expected == DESKTOP else "work-wsl2"
            gitconfig.write_text(existing_git)
            mise("-E", work, "dot", "apply", "--yes", project=True)
            assert gitconfig.read_text() == existing_git
            assert not windows_tools.exists() and not linux_tools.exists()
            assert not any(c["tools"] for c in json.loads(mise("config", "ls", "-J")))
            assert other.read_text() == "# keep\n"
            assert mise("settings", "get", "download_cache") == "false"
            assert local.read_bytes() == (source_dir / "mise/work/config.local.toml").read_bytes()
            assert not (home / "state/history/repo.git").exists()
        print(profile, "OK")


if __name__ == "__main__":
    if os.name != "nt":
        check("home-dev-linux-sub", DEV)
        check("home-dev-linux-wsl2", DEV)
        check("work-wsl2", SHELL)
    check("home-dev-win", DESKTOP)
    check("work-win", DESKTOP)
