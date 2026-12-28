# SkynetOS ISO Builder

Complete, zero-manual-hunting `archiso` + dark-mode TUI installer build project for **SkynetOS**.

## One-Command Build (Arch or CachyOS Host)

Unzip the archive and run:

```bash
cd skynetos-iso-builder
chmod +x build-iso.sh fetch-custom-pkgs.sh
sudo ./build-iso.sh
```

That's it—`build-iso.sh` automatically:
1. Installs `archiso` and required build tools via `pacman`.
2. Runs `fetch-custom-pkgs.sh` as your normal user to check your CachyOS/Arch repos, automatically clone and compile any missing AUR packages into `local-repo/`, and enable them in `archiso/packages.x86_64`.
3. Indexes `local-repo/` into `[skynetos]`, stages the dark-mode TUI installer, and runs `mkarchiso` to produce `out/skynetos-YYYY.MM.DD-x86_64.iso`.

*(Pass `SKIP_AUR=1 sudo -E ./build-iso.sh` if you ever want to build a fast base ISO using only official Arch/CachyOS repos.)*
