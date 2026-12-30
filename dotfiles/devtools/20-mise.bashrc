if [[ -f "$HOME/.config/mise/conf.d/moepig-tools.toml" && -x "$HOME/.local/bin/mise" ]]; then
    eval "$("$HOME/.local/bin/mise" activate bash)"
fi
