if [[ -f "$HOME/.config/mise/config.toml" && -x "$HOME/.local/bin/mise" ]]; then
    eval "$("$HOME/.local/bin/mise" activate bash)"
fi
