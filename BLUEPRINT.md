# SkynetOS Master Architecture Blueprint

## Core System
- **Base**: Rolling Arch Linux with CachyOS optimized repositories (`x86-64-v3` / `v4` / `znver4`).
- **Installer**: Fullscreen dark-mode `gum` TUI installer (`cage` + `kitty`) with optional LUKS2 + TPM2 auto-unlock, passwordless `sudo` for `%wheel`, and smooth `polkit` rules.
- **Bootloader & Splash**: Limine (`limine-snapper-sync`, `amd-ucode`, `amdgpu.ppfeaturemask=0xffffffff`, `quiet splash`) with `default.jpg` backdrop and custom `skynetos` Plymouth boot splash (`amdgpu` early KMS, `lz4` initramfs).
- **Kernels & Schedulers**: Single kernel (`linux-cachyos-rc` + `linux-cachyos-rc-headers`). BORE desktop baseline + `scx_loader` (`scx_lavd` / `scx_bpfland` / `scx_flash` in Gaming mode via D-Bus) + `ananicy-cpp` + `game-performance`.
- **Storage**: 6-subvolume Btrfs layout (`@`, `@home`, `@hermes`, `@games`, `@models`, `@cache`) with `noatime,compress=zstd:1,space_cache=v2,discard=async`, plus `zram-generator` (`zstd`, priority `100`). Secondary internal NVMe drives auto-mount under `/mnt/nvme-*` (`nofail,x-systemd.device-timeout=5s,x-gvfs-show`); SMB share `//192.168.0.2/Share` automounts at `/mnt/Share`.

## Desktop, Theme & Apps
- **Wayland Compositor**: Umbriel 1.0 with native on-demand `xorg-xwayland` (no `xwayland-satellite`), HDR, VRR, tearing, direct scanout, virtual outputs, `wobbly-lifecycle` GLSL shader, and Num Lock enabled at login and session start.
- **Shell & Greeter**: Noctalia Shell + Noctalia Greeter (`greetd`, `pam_gnome_keyring`), official plugins (`noctalia/umbriel-companion`, `noctalia/umbriel-shaders`, `noctalia/screen_recorder`, `noctalia/wallhaven` on `Super+Shift+W`, `noctalia/wallpaper_depth`) + `muhammadessam/network-control`.
- **Default Theme (`skynet-matrix`)**:
  - Void Canvas `#010101` | Ash Surface `#090A0A` | Storm Slate `#111212`
  - Reticle Crimson `#48201F` | Targeting Red `#B93937`
  - HUD Text `#E4E6E8` | Muted `#7D8285` | Info `#687A8A` | Warn `#C88A3B` | Ok `#4E8B63`
- **Curated Wallpapers (6)**: `default.jpg` (default), `01-endoskeleton-shadow.jpg`, `02-ash-and-searchlights.jpg`, `03-subterranean-mainframe.jpg`, `07-neural-awakening.jpg`, `10-obsidian-monolith.jpg`.
- **Packages & Formats**: Shelly ALPM (isolated AUR + `shelly-flatpak-backend`), Flatpak (Flathub), AppImage (`fuse2`, `fuse3`, Gear Lever), Nautilus + Luciole, Zen Browser, Kitty + Fish + Starship + Zoxide + Fastfetch, Loupe, Papers, MPV, Zed, Satty, Kudu (`AdventDevInc/kudu`), Syncthing.

## Gaming, Hardware & Networking
- **Graphics & Gaming (RDNA 3)**: Pure RADV (`mesa`, `vulkan-radeon`, `lib32-vulkan-radeon`), `cachyos-gaming-applications`, Proton-CachyOS + Proton-GE, OptiScaler (`PROTON_USE_OPTISCALER=1`), RDNA 3 FSR 4 (`PROTON_FSR4_RDNA3_UPGRADE=1`), `PROTON_ENABLE_WAYLAND=1`, `DXVK_HDR=1`, PipeWire + `winepipewire.drv`, `gpu-screen-recorder`, Sunshine.
- **Hardware**: LACT (`lactd`), ZenSMU (`ryzen_smu` DKMS), OCCT, TMOG, OpenRGB (`i2c-dev`, `i2c-piix4`, `nct6775`), `lian-li-linux` (SL V2), `trcc-linux` (official release), `coolercontrold`, AM4 sleep/wake guard.
- **Networking**: NetworkManager + `iwd` backend (`wpa_supplicant` masked, `wifi.powersave=2`), `ieee80211_regdom=US`, 6 GHz / 5 GHz band preference (`BandModifier6GHz=2.0`, `BandModifier5GHz=1.5`), multi-NIC metrics (`eth0=100`, `wlan1=200`, `wlan0=600`), Bluetooth (`AutoEnable=true`, `FastConnectable=true`), IPv4+IPv6 `ufw` firewall allowing LAN-only `wsdd`/`avahi`/Steam LAN/Syncthing.

## Native Local AI Layer (`ai.slice`)
- **Hermes Agent** + `hermes-agent-self-evolution` (idle-gated cadence, `@hermes` snapshot + eval gate, seeded from `/etc/os-manifest.toml`, privileged execution via `hermes-exec-root` with automatic Snapper pre-snapshots).
- **Ollama** (`ollama-rocm`, `127.0.0.1:11434`, `@models`, `OLLAMA_CONTEXT_LENGTH=131072`, `OLLAMA_FLASH_ATTENTION=1`, `OLLAMA_KV_CACHE_TYPE=q4_0`).
- **VRAM Arbiter** (`skynet-vram-arbiter`): Evicts Ollama (`keep_alive: 0`) whenever Umbriel enters fullscreen, `game-performance` activates, or `occt` launches.
- **Voice**: `Kokoro-82M` (`kokoro-fastapi` on `127.0.0.1:8880`, CPU-first / 0 VRAM) with built-in Piper fallback.
