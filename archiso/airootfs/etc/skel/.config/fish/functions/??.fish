function ?? --description "Ask local Skynet Ollama AI to generate a shell command and confirm before running"
    if test (count $argv) -eq 0
        echo "Usage: ?? <describe what you want to do>"
        return 1
    end
    set -l model (ollama list 2>/dev/null | awk 'NR==2{print $1}')
    if test -z "$model"
        echo "No local Ollama model installed. Run: sudo skynet-bootstrap-ai"
        return 1
    end
    set -l query (string join " " $argv)
    set -l prompt "Output ONLY a single safe Arch Linux / Fish shell command with zero explanation, zero markdown, and zero backticks for: $query"
    set -l cmd (ollama run "$model" "$prompt" 2>/dev/null | string trim | head -n 1 | string replace -r '^`|`$' '')
    if test -z "$cmd"
        echo "No command returned."
        return 1
    end
    echo ""
    set_color --bold brred
    echo -n "Skynet suggests: "
    set_color normal
    echo "$cmd"
    read -l -P "Run this command? [y/N] " confirm
    if test "$confirm" = "y" -o "$confirm" = "Y"
        eval "$cmd"
    end
end
