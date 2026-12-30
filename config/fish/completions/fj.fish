if test -x "$HOME/.local/bin/fj"
    env -C "$HOME" "$HOME/.local/bin/fj" completion fish | source
else if type -q fj
    command fj completion fish | source
end
