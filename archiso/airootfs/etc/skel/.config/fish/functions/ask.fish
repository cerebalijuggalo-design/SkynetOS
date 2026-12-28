function ask --description "Quick one-line local AI answer via Ollama"
    if test (count $argv) -eq 0
        echo "Usage: ask <question>"
        return 1
    end
    set -l model (ollama list 2>/dev/null | awk 'NR==2{print $1}')
    if test -z "$model"
        echo "No local Ollama model installed. Run: sudo skynet-bootstrap-ai"
        return 1
    end
    ollama run "$model" "You are Skye Net on SkynetOS 1.0.0 (Arch/CachyOS, Umbriel, Noctalia, Fish). Answer concisely: $argv"
end
