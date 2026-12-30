# Activate after other PATH entries so project tool versions take precedence.
if command -q mise
    if status is-interactive
        mise activate fish | source
    else
        mise activate fish --shims | source
        # mise emits nothing if inherited PATH already contains its shims.
        set -l mise_data "$HOME/.local/share/mise"
        if set -q XDG_DATA_HOME; and test -n "$XDG_DATA_HOME"
            set mise_data "$XDG_DATA_HOME/mise"
        end
        if set -q MISE_DATA_DIR; and test -n "$MISE_DATA_DIR"
            set mise_data "$MISE_DATA_DIR"
        end
        fish_add_path --path --move "$mise_data/shims"
    end
    # Keep Fleet's fixed ~/.local/bin/python3 available by absolute path.
    set -l python_bin "$HOME/.local/share/bootstrap/mise-python/bin"
    if test -x "$python_bin/python3"
        fish_add_path --path --move "$python_bin"
        if set -q VIRTUAL_ENV; and test -n "$VIRTUAL_ENV"; and contains -- "$VIRTUAL_ENV/bin" $PATH
            fish_add_path --path --move "$VIRTUAL_ENV/bin"
        end
    end
else
    _warn_no_command mise
end
