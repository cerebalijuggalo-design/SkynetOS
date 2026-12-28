---
name: skynetos-voice-vision
description: Use SkynetOS local voice synthesis (Kokoro-82M/Piper), Whisper speech-to-text, wake-word detection, and local screen-vision AI tools.
---

# SkynetOS Local Voice & Vision Tools

All voice and vision workflows run locally first without requiring cloud APIs:

- **Speak Aloud (`skynet-speak "<text>"`)**: Synthesizes speech using Kokoro-82M FastAPI (`127.0.0.1:8880`, voice `bf_emma`) with automatic fallback to local Piper TTS. Respects quiet hours and active game sessions.
- **Dictation (`skynet-dictate`)**: Records microphone input via `whisper-cli` (`ggml-base.en.bin`) and types/copies the transcription (`Mod+V`).
- **Voice AI Assistant (`skynet-voice-ai`)**: Push-to-talk local voice interaction loop (`Mod+Shift+V`).
- **Screen Vision AI (`skynet-screen-ai`)**: Captures a screen region/window and sends it to the local multimodal model for analysis (`Mod+Shift+A`).
- **Wake-Word Daemon (`skynet-wake`)**: Background wake-word listener for hands-free activation.
- **AI Hub & Bootstrap**: `skynet-agent` launches the interactive agent selector (`Mod+A`); `sudo skynet-bootstrap-ai` installs/updates Hermes Agent, Kokoro-82M FastAPI, and optional hardware extras under `/opt/skynetos-ai`.
