#!/usr/bin/env bash
set -euo pipefail

# Automated AUR package fetcher & builder for SkynetOS (verified AUR slugs only).
# Checks AUR RPC for newer versions on every build so local-repo never goes stale.
# Set KEEP_CACHED_AUR=1 to skip version checks and reuse existing local-repo packages.

if [[ "${EUID}" -ne 0 ]]; then
  :
else
  echo "ERROR: fetch-custom-pkgs.sh must run as a non-root user (makepkg refuses root)." >&2
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOCAL_REPO_DIR="${SCRIPT_DIR}/local-repo"
AUR_WORK_DIR="${SCRIPT_DIR}/aur-build"
PKG_LIST_FILE="${SCRIPT_DIR}/archiso/packages.x86_64"

mkdir -p "${LOCAL_REPO_DIR}" "${AUR_WORK_DIR}"

AUR_PACKAGES=(
  zen-browser-bin
  kudu-bin
  zensmu-bin
  ryzen_smu-dkms-git
  tmog-bin
  thermalright-trcc
  xpadneo-dkms
  bibata-cursor-theme-bin
  lib32-lsfg-vk
)

BUILT_PKGS=()
SKIPPED_PKGS=()

get_aur_version() {
  local pkg="$1"
  curl -fsSL --max-time 10 "https://aur.archlinux.org/rpc/v5/info?arg[]=${pkg}" 2>/dev/null \
    | python3 -c 'import json,sys; d=json.load(sys.stdin); r=d.get("results") or []; print(r[0].get("Version","") if r else "")' 2>/dev/null || true
}

for pkg in "${AUR_PACKAGES[@]}"; do
  if pacman -Si "${pkg}" >/dev/null 2>&1; then
    echo "==> [repo] ${pkg} is already in your CachyOS/Arch repos (always latest)"
    BUILT_PKGS+=("${pkg}")
    continue
  fi

  EXISTING_FILES=()
  while IFS= read -r -d '' f; do
    EXISTING_FILES+=("$f")
  done < <(find "${LOCAL_REPO_DIR}" -maxdepth 1 -type f -name "${pkg}-*.pkg.tar.*" ! -name "*.sig" -print0 2>/dev/null)

  if [[ "${KEEP_CACHED_AUR:-0}" == "1" && ${#EXISTING_FILES[@]} -gt 0 ]]; then
    echo "==> [cached] ${pkg}"
    BUILT_PKGS+=("${pkg}")
    continue
  fi

  AUR_VER=""
  if [[ "${pkg}" != *-git ]]; then
    AUR_VER="$(get_aur_version "${pkg}")"
    if [[ -n "${AUR_VER}" ]] && compgen -G "${LOCAL_REPO_DIR}/${pkg}-${AUR_VER}-*.pkg.tar.*" >/dev/null; then
      echo "==> [up-to-date] ${pkg} (${AUR_VER})"
      BUILT_PKGS+=("${pkg}")
      continue
    fi
  fi

  echo "==> Fetching & building latest ${pkg}${AUR_VER:+ (${AUR_VER})} from AUR..."
  PKG_DIR="${AUR_WORK_DIR}/${pkg}"
  STAGE_DIR="${AUR_WORK_DIR}/stage-${pkg}"
  rm -rf "${PKG_DIR}" "${STAGE_DIR}"
  mkdir -p "${STAGE_DIR}"

  if git clone --depth=1 "https://aur.archlinux.org/${pkg}.git" "${PKG_DIR}" >/dev/null 2>&1 && [[ -f "${PKG_DIR}/PKGBUILD" ]]; then
    if (cd "${PKG_DIR}" && PKGDEST="${STAGE_DIR}" makepkg -s --noconfirm --needed); then
      # Replace old cached build(s) only after the new build succeeds
      for oldf in "${EXISTING_FILES[@]}"; do
        rm -f "${oldf}" "${oldf}.sig"
      done
      mv -f "${STAGE_DIR}"/*.pkg.tar.* "${LOCAL_REPO_DIR}/"
      BUILT_PKGS+=("${pkg}")
    else
      if [[ ${#EXISTING_FILES[@]} -gt 0 ]]; then
        echo "WARN: Rebuild failed for ${pkg}; keeping previous cached package." >&2
        BUILT_PKGS+=("${pkg}")
      else
        echo "WARN: Build failed for ${pkg}; skipping from ISO image." >&2
        SKIPPED_PKGS+=("${pkg}")
      fi
    fi
  else
    if [[ ${#EXISTING_FILES[@]} -gt 0 ]]; then
      echo "WARN: Could not reach AUR for ${pkg}; keeping previous cached package." >&2
      BUILT_PKGS+=("${pkg}")
    else
      echo "WARN: ${pkg} not found on AUR; skipping." >&2
      SKIPPED_PKGS+=("${pkg}")
    fi
  fi
  rm -rf "${STAGE_DIR}"
done

for pkg in "${BUILT_PKGS[@]}"; do
  sed -i -E "s|^#[[:space:]]*${pkg}$|${pkg}|" "${PKG_LIST_FILE}"
done

echo "==> Custom package preparation finished."
echo "    Included (${#BUILT_PKGS[@]}): ${BUILT_PKGS[*]:-none}"
if [[ ${#SKIPPED_PKGS[@]} -gt 0 ]]; then
  echo "    Skipped  (${#SKIPPED_PKGS[@]}): ${SKIPPED_PKGS[*]}"
fi
