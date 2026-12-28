#!/usr/bin/env bash
set -euo pipefail

# One-shot GitHub publisher for SkynetOS ISO builder.
# Run as your normal user (NOT sudo) from inside the extracted builder folder:
#   ./publish-github.sh

if [[ "${EUID}" -eq 0 ]]; then
  echo "ERROR: Run ./publish-github.sh as your normal user, not with sudo." >&2
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "${SCRIPT_DIR}"

# 1. Ensure git and GitHub CLI (gh) are installed
MISSING=()
command -v git >/dev/null 2>&1 || MISSING+=(git)
command -v gh >/dev/null 2>&1 || MISSING+=(github-cli)
if [[ ${#MISSING[@]} -gt 0 ]]; then
  echo "==> Installing required tools (${MISSING[*]})..."
  sudo pacman -S --needed --noconfirm "${MISSING[@]}"
fi

# 2. Ensure GitHub CLI is authenticated
if ! gh auth status >/dev/null 2>&1; then
  echo "==> Signing in to GitHub..."
  gh auth login
fi

# 3. Ensure git author identity is configured
if [[ -z "$(git config --get user.name || true)" ]]; then
  read -rp "Git user.name (for commits): " GIT_NAME
  git config --global user.name "${GIT_NAME}"
fi
if [[ -z "$(git config --get user.email || true)" ]]; then
  read -rp "Git user.email (for commits): " GIT_EMAIL
  git config --global user.email "${GIT_EMAIL}"
fi

# 4. Ensure .gitignore exists so work/, out/, local-repo/, aur-build/ stay out of Git
if [[ ! -f .gitignore ]]; then
  cat > .gitignore <<'GIEOF'
# SkynetOS ISO build & output artifacts
work/
out/
*.iso
*.iso.part-*
*.iso.sha256
SHA256SUMS.txt

# Local AUR build & repo caches
aur-build/
local-repo/
GIEOF
fi

# 5. Gather repo preferences
read -rp "GitHub repository name [skynetos]: " REPO_NAME
REPO_NAME="${REPO_NAME:-skynetos}"

read -rp "Visibility (private/public) [private]: " VISIBILITY
VISIBILITY="${VISIBILITY:-private}"
if [[ "${VISIBILITY}" != "private" && "${VISIBILITY}" != "public" ]]; then
  echo "ERROR: Visibility must be 'private' or 'public'." >&2
  exit 1
fi

read -rp "Commit message [SkynetOS 1.0.0 ISO builder]: " COMMIT_MSG
COMMIT_MSG="${COMMIT_MSG:-SkynetOS 1.0.0 ISO builder}"

read -rp "Release tag (leave blank to skip) [v1.0.0]: " RELEASE_TAG
RELEASE_TAG="${RELEASE_TAG:-v1.0.0}"

# 6. Initialize repo & commit
if [[ ! -d .git ]]; then
  git init -b main
fi

git add -A
if ! git diff --cached --quiet; then
  git commit -m "${COMMIT_MSG}"
else
  echo "==> No new changes to commit."
fi

# 7. Create GitHub repo or push to existing origin
if git remote get-url origin >/dev/null 2>&1; then
  echo "==> Pushing main to existing origin..."
  git push -u origin main
else
  echo "==> Creating GitHub repository '${REPO_NAME}' (${VISIBILITY}) and pushing..."
  gh repo create "${REPO_NAME}" "--${VISIBILITY}" --source=. --remote=origin --push
fi

# 8. Tag release if requested
if [[ -n "${RELEASE_TAG}" ]]; then
  if ! git rev-parse "${RELEASE_TAG}" >/dev/null 2>&1; then
    git tag -a "${RELEASE_TAG}" -m "SkynetOS ${RELEASE_TAG}"
  fi
  git push origin "${RELEASE_TAG}" || true
fi

# 9. Optional: upload a built ISO from out/ to GitHub Releases (auto-splits >1.9 GiB files)
ISO_FILE="$(ls -t out/skynetos-*.iso 2>/dev/null | head -n 1 || true)"
if [[ -n "${ISO_FILE}" && -n "${RELEASE_TAG}" ]]; then
  echo ""
  read -rp "Found built ISO (${ISO_FILE}). Upload to GitHub Release ${RELEASE_TAG}? [y/N]: " UPLOAD_ISO
  if [[ "${UPLOAD_ISO,,}" == "y" || "${UPLOAD_ISO,,}" == "yes" ]]; then
    ISO_BASE="$(basename "${ISO_FILE}")"
    ISO_SIZE="$(stat -c%s "${ISO_FILE}")"
    STAGE_DIR="$(mktemp -d)"
    trap 'rm -rf "${STAGE_DIR}"' EXIT

    (cd out && sha256sum "${ISO_BASE}") > "${STAGE_DIR}/SHA256SUMS.txt"

    # GitHub Releases max file size is 2 GiB (2147483648 bytes); split at 1900 MiB if larger
    if (( ISO_SIZE > 2000000000 )); then
      echo "==> ISO exceeds GitHub's 2 GiB per-file limit; splitting into 1900 MiB parts..."
      split -b 1900M -d "${ISO_FILE}" "${STAGE_DIR}/${ISO_BASE}.part-"
      NOTES="Reassemble the ISO after downloading all parts:\n\`\`\`bash\ncat ${ISO_BASE}.part-* > ${ISO_BASE}\nsha256sum -c SHA256SUMS.txt\n\`\`\`"
      ASSETS=( "${STAGE_DIR}/${ISO_BASE}.part-"* "${STAGE_DIR}/SHA256SUMS.txt" )
    else
      NOTES="Verify integrity after download:\n\`\`\`bash\nsha256sum -c SHA256SUMS.txt\n\`\`\`"
      ASSETS=( "${ISO_FILE}" "${STAGE_DIR}/SHA256SUMS.txt" )
    fi

    if gh release view "${RELEASE_TAG}" >/dev/null 2>&1; then
      gh release upload "${RELEASE_TAG}" --clobber "${ASSETS[@]}"
    else
      gh release create "${RELEASE_TAG}" "${ASSETS[@]}" \
        --title "SkynetOS ${RELEASE_TAG}" \
        --notes "$(printf '%b' "${NOTES}")"
    fi
  fi
fi

REPO_URL="$(gh repo view --json url -q .url 2>/dev/null || git remote get-url origin)"
echo ""
echo "==> Done! Your SkynetOS repo is live at: ${REPO_URL}"
