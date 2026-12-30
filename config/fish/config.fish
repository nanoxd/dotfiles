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

# Added by OrbStack: command-line tools and integration
# This won't be added again if you remove it.
source ~/.orbstack/shell/init2.fish 2>/dev/null || :
