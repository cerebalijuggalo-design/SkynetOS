---
name: skynetos-packages
description: Install, search, and maintain software across CachyOS/Arch repos, AUR, Flatpak, AppImages, and Shelly on SkynetOS.
---

# SkynetOS Package & Repo Management

SkynetOS ships with all four package ecosystems pre-configured and enabled:

1. **CachyOS & Arch Repos (`pacman`)**: Primary native packages (`x86-64-v3` optimized). Install/remove via `hermes-exec-root pacman -S <pkg>` so Snapper captures a rollback snapshot.
2. **AUR (`paru`)**: User-space AUR helper. Run as the regular user (never as root): `paru -Ss <query>` or `paru -S <pkg>`.
3. **Flatpak (`flatpak`)**: Flathub is pre-enabled (`Flatseal` & `Gear Lever` installed on first boot). Use `flatpak search <query>` / `flatpak install flathub <app-id>`.
4. **AppImages (`Gear Lever`)**: Managed via Gear Lever (`it.mijorus.gearlever`) and enabled in Shelly.
5. **Shelly (`shelly` / `shelly-ui`)**: Unified graphical & CLI package manager with AUR, Flatpak, and AppImage enabled in `~/.config/shelly/settings.json`.
6. **Full System Upgrade & Hosts**:
   - `skynet-update`: Updates `pacman`, `paru`, `flatpak`, and runs `limine-snapper-sync`.
   - `skynet-update-hosts`: Refreshes the system ad/tracker blocking `/etc/hosts` list.
