---
name: skynetos-gaming
description: Control SkynetOS gaming optimizations, AMD GPU profiles, Ryzen X3D core parking, HDR launches, Proton tuning, OptiScaler, and VRAM arbitration.
---

# SkynetOS Gaming & AMD Performance Stack

Use the built-in SkynetOS gaming tools rather than hand-editing ad-hoc scripts:

- **Battle Mode (`skynet-battle-mode`)**: Toggles low-latency gaming mode (pauses background AI/Ollama inference, switches power/scheduler profile, reduces compositor distractions).
- **AMD GPU Profiles (`skynet-gpu-profile`)**: Applies LACT (`lactd`) profiles for AMD Radeon cards. **Hard boundary**: LACT exclusively owns AMD GPU clocks, power limits, and GPU fan curves—never configure GPU fans in CoolerControl.
- **Ryzen X3D Core Parking (`skynet-x3d-mode`)**: Switches AMD 3D V-Cache bias (`cache` for gaming vs `frequency` for productivity) on supported Zen 4/5 X3D CPUs.
- **HDR & Proton Launchers**:
  - `skynet-hdr-launch <cmd>`: Launches games with Wayland HDR / Gamescope / VK_hdr_layer env vars when the display supports HDR.
  - `skynet-proton-tune` / `skynet-proton-update`: Tunes Steam/Proton launch options and updates Proton-GE / CachyOS Proton.
  - `skynet-optiscaler-sync`: Syncs OptiScaler FSR4/XeSS/DLSS-to-FSR translation DLLs for supported games.
  - `skynet-clean-shaders`: Clears stale Mesa/Steam/DXVK shader caches to fix stutter or corrupted shaders.
- **VRAM Arbitration (`skynet-vram-arbiter`)**: Automatically yields Ollama VRAM when a 3D game launches and notifies the active desktop session.
- **Anti-Cheat / Dual-Boot & Decky**: `skynet-eac-boot`, `skynet-eac-setup`, `skynet-hide-eac-limine`, `skynet-install-decky`.
