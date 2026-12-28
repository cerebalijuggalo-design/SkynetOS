---
name: skynetos-desktop
description: Configure and control the Umbriel Wayland compositor, Noctalia Shell, themes, wallpapers, displays, ICC profiles, audio presets, and keybinds.
---

# SkynetOS Desktop (Umbriel + Noctalia)

- **Umbriel Compositor (`~/.config/umbriel/config.toml`)**:
  - Always validate edits before relying on live reload: `umbriel config validate`.
  - Window rules use singular `[[window_rule]]` with `match.app_id = "^regex$"` and `default_floating = true`.
  - Inspect live outputs with `umbriel outputs` or schema with `umbriel config schema`.
- **Noctalia Shell (`noctalia msg ...`)**:
  - Reload config: `noctalia msg config-reload`.
  - Toggle panels: `noctalia msg panel-toggle control-center` or `noctalia msg panel-toggle noctalia/wallhaven:browser`.
- **SkynetOS Desktop Utilities (`/usr/local/bin/`)**:
  - `skynet-theme-switch`: Switches cohesive dark themes across GTK, Qt, Kitty, Zed, and Noctalia, then reloads Noctalia.
  - `skynetos-apply-wallpaper` / `skynetos-apply-branding`: Applies wallpapers and SkynetOS visual branding.
  - `skynet-display-autotune`: Auto-configures refresh rate, VRR, and HDR capabilities for connected monitors.
  - `skynet-icc-load`: Loads calibrated monitor ICC color profiles.
  - `skynet-audio-preset`: Switches PipeWire/EasyEffects audio presets (gaming, studio, cinema, voice).
  - `skynet-status-pill`: Updates or sends desktop status pill notifications.
  - `skynet-keybinds`: Displays the interactive keybind cheat sheet (`Mod+F1` or `Mod+/`).
  - `skynet-quake-term`: Toggles the drop-down Kitty quake terminal (`Mod+grave`).
  - `skynet-inhibit-guard`: Manages idle/sleep inhibit locks.
