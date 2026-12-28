# Silence default Fish greeting
set -g fish_greeting ""

if status is-interactive
    # Starship prompt
    command -q starship && starship init fish | source

    # Zoxide smart directory jumping (replaces cd, plus z / zi interactive fuzzy jump)
    command -q zoxide && zoxide init fish --cmd cd | source

    # FZF fuzzy history (Ctrl+R) & file search (Ctrl+T)
    command -q fzf && fzf --fish | source

    # thefuck (type 'fuck' to auto-correct and re-run the last failed command)
    command -q thefuck && thefuck --alias | source

    # Clean SkynetOS system banner on fresh top-level interactive Kitty windows
    if test "$TERM" = "xterm-kitty"; and test "$SHLVL" = "1"; and command -q fastfetch
        fastfetch
    end
end

# SkynetOS modern Rust CLI & quick shortcuts
alias ls='eza --icons --group-directories-first'
alias ll='eza -la --icons --group-directories-first'
alias lt='eza --tree --level=2 --icons'
alias cat='bat --paging=never'
alias grep='rg'
alias find='fd'
alias df='duf'
alias du='dust'
alias snap-now='sudo snapper create --description "Manual SkynetOS Snapshot"'
alias battle-mode='skynet-battle-mode'
alias eac-setup-wizard='skynet-eac-setup'
alias eac-boot='skynet-eac-boot'
alias eac-status='sudo eac-status'
alias ai='skynet-agent'

# Yazi terminal file manager wrapper (keeps directory on exit)
function y
    set tmp (mktemp -t "yazi-cwd.XXXXXX")
    yazi $argv --cwd-file="$tmp"
    if set cwd (command cat -- "$tmp"); and [ -n "$cwd" ]; and [ "$cwd" != "$PWD" ]
        builtin cd -- "$cwd"
    end
    rm -f -- "$tmp"
end

alias doctor='skynet-doctor'
alias reboot-menu='skynet-reboot'
alias mount-nas='skynet-mount-nas'

alias vnote='skynet-voice-note'
alias ai-status='skynet-ai-status'
alias lg='lazygit'
alias webapp='skynet-webapp'
alias nightlight='skynet-nightlight'
