---
name: skynetos-admin
description: Manage, update, snapshot, and troubleshoot SkynetOS safely using tiered permissions, Snapper/Limine rollbacks, and audit logging.
---

# SkynetOS System Administration

1. **Inspect First**: Read `/etc/os-manifest.toml` and `/etc/skynetos/AGENTS.md` before changing any system configuration.
2. **Tiered Permission Model**:
   - **Tier 0 (Auto-allowed)**: Read-only commands, user dotfiles under `~/.config/`, and non-destructive file creation. Log actions via `skye-vault log-action`.
   - **Tier 1 (Audited Root)**: Always wrap privileged changes (`/etc/`, `systemctl`, `pacman`, boot config) with `/usr/local/bin/hermes-exec-root <cmd>` so Snapper creates an automatic pre/post rollback snapshot and logs to `/var/log/skynetos-agent-audit.log`.
   - **Tier 2 (Explicit Approval Required)**: Never run file deletions, disk partitioning/formatting, `snapper delete`, firmware flashes, `/mnt/Share` destructive ops, or `/etc/sudoers*` / `/etc/pam.d/*` edits without explicit user confirmation.
3. **Core Admin Tools (`/usr/local/bin/`)**:
   - `skynet-update`: Full system update (`pacman -Syu`, `paru -Sua`, `flatpak update`, `limine-snapper-sync`).
   - `skynet-clean`: Safe cache & orphan cleanup.
   - `skynet-diagnose-crash`: Dumps latest `coredumpctl` stack trace + journal errors for root-cause analysis.
   - `skynet-rescue`: Guided Btrfs/Snapper/Limine recovery helper.
   - `skynet-boot-watchdog`: Verifies clean boot & marks healthy snapshot state.
   - `skynet-tpm-unlock` / `skynet-secureboot-setup`: LUKS2 TPM2 auto-unlock and `sbctl` Secure Boot helpers.
4. **Verify Before Declaring Success**: Validate TOML/bash/systemd syntax (`umbriel config validate`, `systemd-analyze verify`, `bash -n`) before restarting services.
