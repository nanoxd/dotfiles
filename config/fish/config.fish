set -gx VISUAL nvim
set -gx FZF_DEFAULT_COMMAND 'rg --files'

if test -f "$HOME/.fish"
    source "$HOME/.fish"
end

if status is-interactive; and command -q starship
    starship init fish | source

    # Collapse earlier prompts to the starship character (fish 4.1 transient prompt).
    function starship_transient_prompt_func
        starship module character $argv
    end
    enable_transience
end
