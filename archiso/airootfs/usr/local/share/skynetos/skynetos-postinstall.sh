#!/usr/bin/env bash
set -euo pipefail

echo "==> Applying SkynetOS post-install configuration (hardware-adaptive)..."

IS_VM=0
if command -v systemd-detect-virt >/dev/null 2>&1 && systemd-detect-virt -q; then
  IS_VM=1
fi

HAS_AMD_GPU=0
HAS_INTEL_GPU=0
if command -v lspci >/dev/null 2>&1; then
  lspci -nn | grep -qiE '(VGA|3D).*AMD/ATI' && HAS_AMD_GPU=1 || true
  lspci -nn | grep -qiE '(VGA|3D).*Intel' && HAS_INTEL_GPU=1 || true
fi

HAS_AMD_CPU=0
grep -qi 'AuthenticAMD' /proc/cpuinfo && HAS_AMD_CPU=1 || true

# 0. Apply SkynetOS OS identity (os-release, lsb-release, /etc/issue)
if [[ -f /usr/local/share/skynetos/os-release ]]; then
  cp -f /usr/local/share/skynetos/os-release /usr/lib/os-release
  ln -sf ../usr/lib/os-release /etc/os-release
fi
if [[ -f /usr/local/share/skynetos/lsb-release ]]; then
  cp -f /usr/local/share/skynetos/lsb-release /etc/lsb-release
fi
echo "SkynetOS \r (\l)" > /etc/issue

# 0b. Initialize pacman GPG keyring (required for pacman, paru & Shelly on unpacked ISO installs)
if command -v pacman-key >/dev/null 2>&1 && [[ ! -f /etc/pacman.d/gnupg/pubring.gpg ]]; then
  pacman-key --init || true
  pacman-key --populate archlinux cachyos || true
fi

# 1. Remove live-ISO artifacts (liveuser autologin, archiso mkinitcpio drop-in, greetd live password drop-in)
rm -f /etc/mkinitcpio.conf.d/archiso.conf
rm -f /etc/sysusers.d/skynetos-live.conf
rm -f /etc/tmpfiles.d/skynetos-live.conf
rm -rf /etc/systemd/system/greetd.service.d
rm -f /usr/share/applications/skynetos-installer.desktop
cat > /etc/greetd/config.toml <<'EOF'
[terminal]
vt = 1

[default_session]
command = "noctalia-greeter-session"
user = "greeter"
EOF
if command -v noctalia-greeter-apply-appearance >/dev/null 2>&1; then
  noctalia-greeter-apply-appearance --setup-system || true
fi

# 2. Apply skynet-matrix Limine branding + Targeting Matrix wallpaper to limine.conf
for limine_cfg in /boot/limine.conf /boot/limine/limine.conf /boot/efi/limine.conf /efi/limine.conf; do
  if [[ -f "${limine_cfg}" ]]; then
    limine_dir="$(dirname "${limine_cfg}")"
    cp -f /usr/share/backgrounds/skynetos/default.jpg "${limine_dir}/skynetos-bg.jpg" || true
    wp_rel="/skynetos-bg.jpg"
    [[ "${limine_dir}" == */limine ]] && wp_rel="/limine/skynetos-bg.jpg"
    if ! grep -q "interface_branding: SkynetOS" "${limine_cfg}"; then
      tmp_cfg="$(mktemp)"
      cat > "${tmp_cfg}" <<EOF
interface_branding: SkynetOS
interface_branding_colour: 1
wallpaper: boot():${wp_rel}
wallpaper_style: stretched
backdrop: 010101
term_background: CC090A0A
term_foreground: E4E6E8
term_palette: 010101;B93937;4E8B63;C88A3B;687A8A;8B475D;5C8D89;E4E6E8
term_palette_bright: 48201F;D64541;62A87C;E0A458;829AB1;A65B73;78B0AB;FFFFFF

EOF
      cat "${limine_cfg}" >> "${tmp_cfg}"
      mv -f "${tmp_cfg}" "${limine_cfg}"
    fi
  fi
done

# 2b. Configure Snapper root config + /etc/default/limine for limine-snapper-sync
if command -v snapper >/dev/null 2>&1; then
  mkdir -p /etc/snapper/configs /etc/conf.d
  if [[ ! -f /etc/snapper/configs/root ]]; then
    cat > /etc/snapper/configs/root <<'SEOF'
SUBVOLUME="/"
FSTYPE="btrfs"
QGROUP=""
SPACE_LIMIT="0.5"
FREE_LIMIT="0.2"
ALLOW_USERS=""
ALLOW_GROUPS="wheel"
SYNC_ACL="yes"
BACKGROUND_COMPARISON="yes"
NUMBER_CLEANUP="yes"
NUMBER_MIN_AGE="1800"
NUMBER_LIMIT="10"
NUMBER_LIMIT_IMPORTANT="5"
TIMELINE_CREATE="no"
TIMELINE_CLEANUP="yes"
TIMELINE_MIN_AGE="1800"
TIMELINE_LIMIT_HOURLY="0"
TIMELINE_LIMIT_DAILY="5"
TIMELINE_LIMIT_WEEKLY="0"
TIMELINE_LIMIT_MONTHLY="0"
TIMELINE_LIMIT_YEARLY="0"
EMPTY_PRE_POST_CLEANUP="yes"
EMPTY_PRE_POST_MIN_AGE="1800"
SEOF
  fi
  echo 'SNAPPER_CONFIGS="root"' > /etc/conf.d/snapper
  chmod 750 /.snapshots 2>/dev/null || true
fi

mkdir -p /etc/default
if [[ ! -f /etc/default/limine ]]; then
  cat > /etc/default/limine <<'LEOF'
ESP_PATH="/boot"
TARGET_OS_NAME="SkynetOS"
SNAPPER_CONFIG_NAME="root"
ROOT_SUBVOLUME_PATH="/@"
ROOT_SNAPSHOTS_PATH="/@snapshots"
MAX_SNAPSHOT_ENTRIES=8
LIMIT_USAGE_PERCENT=85
RESTORE_METHOD="replace"
LEOF
else
  grep -q '^TARGET_OS_NAME=' /etc/default/limine || echo 'TARGET_OS_NAME="SkynetOS"' >> /etc/default/limine
  grep -q '^SNAPPER_CONFIG_NAME=' /etc/default/limine || echo 'SNAPPER_CONFIG_NAME="root"' >> /etc/default/limine
  grep -q '^ROOT_SUBVOLUME_PATH=' /etc/default/limine || echo 'ROOT_SUBVOLUME_PATH="/@"' >> /etc/default/limine
  grep -q '^ROOT_SNAPSHOTS_PATH=' /etc/default/limine || echo 'ROOT_SNAPSHOTS_PATH="/@snapshots"' >> /etc/default/limine
  grep -q '^MAX_SNAPSHOT_ENTRIES=' /etc/default/limine || echo 'MAX_SNAPSHOT_ENTRIES=8' >> /etc/default/limine
  grep -q '^LIMIT_USAGE_PERCENT=' /etc/default/limine || echo 'LIMIT_USAGE_PERCENT=85' >> /etc/default/limine
  grep -q '^RESTORE_METHOD=' /etc/default/limine || echo 'RESTORE_METHOD="replace"' >> /etc/default/limine
fi

# 3. Generate hardware-appropriate mkinitcpio.conf and set Plymouth skynetos theme
EARLY_MODS="btrfs"
if [[ "${HAS_AMD_GPU}" -eq 1 ]]; then
  EARLY_MODS="amdgpu ${EARLY_MODS}"
elif [[ "${HAS_INTEL_GPU}" -eq 1 ]]; then
  EARLY_MODS="xe i915 ${EARLY_MODS}"
fi

cat > /etc/mkinitcpio.conf <<EOF
MODULES=(${EARLY_MODS})
BINARIES=()
FILES=()
HOOKS=(base udev autodetect microcode modconf kms keyboard keymap consolefont block plymouth encrypt filesystems)
COMPRESSION="lz4"
COMPRESSION_OPTIONS=(-9)
EOF

if command -v plymouth-set-default-theme >/dev/null 2>&1; then
  plymouth-set-default-theme -R skynetos || true
fi

# 4. Apply AMD-specific hardware tuning only when AMD hardware is present
rm -f /etc/modules-load.d/hardware.conf
if [[ "${HAS_AMD_CPU}" -eq 1 && "${IS_VM}" -eq 0 ]]; then
  cat > /etc/modules-load.d/hardware.conf <<'EOF'
i2c-dev
i2c-piix4
nct6775
ryzen_smu
EOF
fi

if [[ "${HAS_AMD_GPU}" -eq 1 ]]; then
  mkdir -p /etc/environment.d
  if [[ "${IS_VM}" -eq 0 && -f /etc/default/limine ]] && ! grep -q "amdgpu.ppfeaturemask" /etc/default/limine; then
    echo 'KERNEL_CMDLINE[default]+="amdgpu.ppfeaturemask=0xffffffff"' >> /etc/default/limine
  fi
  cat > /etc/environment.d/55-skynetos-amd.conf <<'EOF'
PROTON_FSR4_RDNA3_UPGRADE=1
LIBVA_DRIVER_NAME=radeonsi
EOF
fi

# 5. Enable core services (adapting cleanly to VM vs. bare metal)
systemctl enable NetworkManager.service iwd.service avahi-daemon.service wsdd.service sshd.service || true
systemctl enable greetd.service ananicy-cpp.service scx_loader.service power-profiles-daemon.service irqbalance.service ufw.service ollama.service || true
systemctl enable fstrim.timer snapper-cleanup.timer paccache.timer btrfs-scrub@-.timer skynet-thermal-guard.timer skynet-update-hosts.timer skye-inventory.timer || true
systemctl enable earlyoom.service smartd.service systemd-resolved.service systemd-timesyncd.service colord.service pcscd.socket || true
systemctl enable cups.socket cups-browsed.service skynet-btrfs-balance.timer docker.socket || true
systemctl enable skynet-hide-eac-limine.path || true
sed -i 's/^#*ParallelDownloads.*/ParallelDownloads = 20/' /etc/pacman.conf || true
systemctl --global enable psd.service 2>/dev/null || true
if [[ -f /etc/nsswitch.conf ]] && ! grep -q 'mdns_minimal' /etc/nsswitch.conf; then
  sed -i 's/^hosts:.*/hosts: mymachines mdns_minimal [NOTFOUND=return] resolve [!UNAVAIL=return] files myhostname dns/' /etc/nsswitch.conf || true
fi
systemctl enable cachyos-rate-mirrors.timer 2>/dev/null || true
# Seamless Plymouth-to-greetd handoff (prevent black VT flicker)
mkdir -p /etc/systemd/system/greetd.service.d
printf '[Service]\nTTYVTDisallocate=no\n' > /etc/systemd/system/greetd.service.d/10-plymouth-smooth.conf
systemctl enable skynet-vram-arbiter.service skynet-firstboot-system.service || true
systemctl mask wpa_supplicant.service NetworkManager-wait-online.service || true

if [[ "${IS_VM}" -eq 1 ]]; then
  systemctl enable qemu-guest-agent.service || true
else
  systemctl enable bluetooth.service coolercontrold.service openrgb.service || true
  [[ "${HAS_AMD_GPU}" -eq 1 ]] && systemctl enable lactd.service || true
fi

# 6. Enable Flathub repository & system overrides (Gear Lever & Flatseal install on first boot via skynet-firstboot-system.service)
if command -v flatpak >/dev/null 2>&1; then
  flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo || true
  flatpak override --system --filesystem=/var/lib/games:rw --filesystem=/mnt/Share:rw --filesystem=xdg-config/gtk-3.0:ro --filesystem=xdg-config/gtk-4.0:ro --env=GTK_THEME=adw-gtk3-dark || true
fi

# 7. Configure IPv4 + IPv6 UFW firewall (guarded for chroot; verified/applied on first boot via skynet-firstboot-system.service)
if command -v ufw >/dev/null 2>&1; then
  ufw --force reset || true
  ufw default deny incoming || true
  ufw default allow outgoing || true
  for net in 192.168.0.0/16 10.0.0.0/8 172.16.0.0/12 fe80::/10 fc00::/7; do
    ufw allow from "${net}" to any port 3702 proto udp comment 'WSDD' || true
    ufw allow from "${net}" to any port 5357 proto tcp comment 'WSDD' || true
    ufw allow from "${net}" to any port 5353 proto udp comment 'Avahi mDNS' || true
    ufw allow from "${net}" to any port 27040 proto tcp comment 'Steam LAN Transfer' || true
    ufw allow from "${net}" to any port 27031:27036 proto udp comment 'Steam LAN Discovery' || true
    ufw allow from "${net}" to any port 22000 comment 'Syncthing' || true
    ufw allow from "${net}" to any port 21027 proto udp comment 'Syncthing Discovery' || true
    ufw allow from "${net}" to any port 53317 comment 'LocalSend LAN' || true
    ufw allow from "${net}" to any port 47984,47989,47990,48010 proto tcp comment 'Sunshine' || true
    ufw allow from "${net}" to any port 47998:48000 proto udp comment 'Sunshine Stream' || true
    ufw allow from "${net}" to any port 48002,48010 proto udp comment 'Sunshine Control' || true
    ufw limit from "${net}" to any port 22 proto tcp comment 'SSH (LAN)' || true
  done
  ufw allow in on tailscale0 comment 'Tailscale' || true
  ufw allow 41641/udp comment 'Tailscale Direct' || true
  ufw --force enable || true
fi

# 8. Prepare /mnt/Share systemd automount template (//192.168.0.2/Share)
mkdir -p /mnt/Share
cat > /etc/systemd/system/mnt-Share.mount <<'EOF'
[Unit]
Description=SkynetOS SMB Share (//192.168.0.2/Share)
After=network-online.target

[Mount]
What=//192.168.0.2/Share
Where=/mnt/Share
Type=cifs
Options=credentials=/etc/samba/skynet-share.cred,iocharset=utf8,nofail,x-gvfs-show,_netdev

[Install]
WantedBy=multi-user.target
EOF

cat > /etc/systemd/system/mnt-Share.automount <<'EOF'
[Unit]
Description=Automount SkynetOS SMB Share

[Automount]
Where=/mnt/Share
TimeoutIdleSec=600

[Install]
WantedBy=multi-user.target
EOF
systemctl enable mnt-Share.automount || true

# 9. Auto-mount secondary internal NVMe partitions cleanly
ROOT_DEV="$(findmnt -no SOURCE / | sed 's/\[.*\]//' || true)"
for dev in /dev/nvme*n*p*; do
  [[ -b "${dev}" ]] || continue
  [[ "${dev}" == "${ROOT_DEV}" ]] && continue
  FSTYPE="$(blkid -s TYPE -o value "${dev}" || true)"
  UUID="$(blkid -s UUID -o value "${dev}" || true)"
  [[ -n "${UUID}" && -n "${FSTYPE}" && "${FSTYPE}" != "vfat" && "${FSTYPE}" != "swap" ]] || continue
  MNT="/mnt/$(basename "${dev}")"
  mkdir -p "${MNT}"
  if ! grep -q "${UUID}" /etc/fstab; then
    echo "UUID=${UUID} ${MNT} ${FSTYPE} defaults,noatime,nofail,x-systemd.device-timeout=5s,x-gvfs-show 0 2" >> /etc/fstab
  fi
done


# 10. Auto-detect Windows EFI bootloader and add dual-boot entry to Limine
if [[ -f /boot/EFI/Microsoft/Boot/bootmgfw.efi || -f /efi/EFI/Microsoft/Boot/bootmgfw.efi ]]; then
  for limine_cfg in /boot/limine.conf /boot/limine/limine.conf /boot/efi/limine.conf /efi/limine.conf; do
    if [[ -f "${limine_cfg}" ]] && ! grep -q "bootmgfw.efi" "${limine_cfg}"; then
      cat >> "${limine_cfg}" <<'WINEOF'

/Windows
    protocol: efi_chainload
    image_path: boot():/EFI/Microsoft/Boot/bootmgfw.efi
WINEOF
    fi
  done
fi

# 10b. Initialize localhost-only PostgreSQL + pgvector + pgcrypto vault for Skye Net
if [[ -x /usr/local/bin/skye-vault-init-pg ]]; then
  FIRST_USER="$(awk -F: '$3>=1000 && $3<60000 && $1!="nobody"{print $1; exit}' /etc/passwd || true)"
  /usr/local/bin/skye-vault-init-pg "${FIRST_USER}" || true
fi

# 11. Hide linux-cachyos-eac from Limine (EAC boots exclusively via signed systemd-boot)
if [[ -x /usr/local/bin/skynet-hide-eac-limine ]]; then
  /usr/local/bin/skynet-hide-eac-limine || true
fi

echo "==> SkynetOS post-install complete."

# Compile SkynetOS GSettings dark-mode/theme schema override
if command -v glib-compile-schemas >/dev/null 2>&1; then
  glib-compile-schemas /usr/share/glib-2.0/schemas || true
fi
