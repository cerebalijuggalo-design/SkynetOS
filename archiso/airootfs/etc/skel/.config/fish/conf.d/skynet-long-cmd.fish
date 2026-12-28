# Notify via Noctalia when a Fish command takes longer than 15 seconds
function __skynet_long_cmd_notify --on-event fish_postexec
    test -n "$CMD_DURATION"; or return
    if test "$CMD_DURATION" -gt 15000; and command -q notify-send
        set -l secs (math -s1 "$CMD_DURATION / 1000")
        set -l cmd_name (string sub -l 60 -- $argv[1])
        if test "$status" -eq 0
            notify-send -u low -t 4000 "Command Finished (${secs}s)" "$cmd_name"
        else
            notify-send -u normal -t 5000 "Command Failed (${secs}s)" "$cmd_name"
        end
    end
end
