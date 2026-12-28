# SkynetOS 1.0.0 — Pre-Seeded System Memory

## Hard System Invariants (Never Violate)
- **Hardware Cooling Boundary**: `lactd` (LACT) exclusively owns AMD Radeon GPU clocks, power limits, and GPU fan curves. `coolercontrold` + `liquidctl` + `lm_sensors` exclusively own CPU, AIO pump, and case fans. Never mix these.
- **Bootloader & Snapper**: `/boot/limine.conf` uses `/+SkynetOS` with nested `//linux-cachyos-rc` sub-entries and `rootflags=subvol=/@` (leading slash required). `/etc/default/limine` defines `ESP_PATH="/boot"`, `SNAPPER_CONFIG_NAME="root"`, `ROOT_SUBVOLUME_PATH="/@"`, `ROOT_SNAPSHOTS_PATH="/@snapshots"`.
- **Compositor (Umbriel)**: `~/.config/umbriel/config.toml` uses singular `[[window_rule]]`, regex `match.app_id = "^...$"`, and `default_floating = true`. Always validate edits with `umbriel config validate`.
- **File Manager & Shell**: Default file manager is **Luciole** (`Mod+E`), shell is **Fish** with Starship + `thefuck` + `yazi` (`y`) + `ask`.
- **Vault & Self-Repair**: Store durable knowledge in `skye-vault` (`self_inventory`, `network_inventory`, `people`, `animals`, `reference`, `lesson`). Repair failing SkynetOS/Hermes tools atomically via `skynet-self-patch` / `skynet_self_patch`.
