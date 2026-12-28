#!/usr/bin/env bash
set -euo pipefail

case "${1:-}" in
  pre)
    # Evict Ollama models cleanly before suspend
    curl -s --max-time 2 -X POST http://127.0.0.1:11434/api/generate       -d '{"model":"","keep_alive":0}' >/dev/null 2>&1 || true
    # Pause background AI services if active
    systemctl is-active --quiet kokoro-fastapi.service && systemctl stop kokoro-fastapi.service || true
    ;;
  post)
    # Brief settle window for AM4/ZenSMU resume stability
    sleep 2
    systemctl is-enabled --quiet kokoro-fastapi.service && systemctl start kokoro-fastapi.service || true
    ;;
esac
