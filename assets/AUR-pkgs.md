# AUR packages used by `install-scripts/`

Inventory of every package that the installer cannot satisfy from the official
Arch repositories, plus whether a non-AUR alternative exists.

Verified 2026-12-19 against a synced Arch package database
(`core` / `extra` / `multilib`, `extra` = 15324 packages) and the AUR RPC
(`https://aur.archlinux.org/rpc/v5`).

## Scope

`install-scripts/` installs 155 unique package names: 146 through the AUR-helper
path (`install_package` / `install_package_f`) and 9 explicitly with `pacman`
(the `00-base.sh` list plus `cage`). 145 of the 155 resolve in the official
repositories, so only the 10 below ever need the AUR.

## AUR-only packages

Line references point at the state before the corrections listed at the end of
this file.

| Package | Referenced in | In official repos (core/extra/multilib) | Official alternative | AUR version |
| --- | --- | --- | --- | --- |
| `waybar-git` | `install-scripts/01-hypr-pkgs.sh:62` | No | **`extra/waybar` 0.16.0-3** | 0.15.0.r822.g4e76d73-1 |
| `wlogout` | `install-scripts/01-hypr-pkgs.sh:65` | No | none (CachyOS `cachyos` repo provides it) | 1.2.2-0 |
| `ttf-victor-mono` | `install-scripts/fonts.sh:24` | No | none (closest: `extra/ttf-victor-mono-nerd` 3.5.1-2) | 1.5.6-1 |
| `gtk-engine-murrine` | `install-scripts/gtk_themes.sh:13` | No (dropped from `extra`) | none | 0.98.2-5 |
| `supergfxctl` | `install-scripts/rog.sh:14` | No | none (`asusctl` and `rog-control-center` **are** in `extra`) | 5.2.7-2 |
| `pokemon-colorscripts-git` | `install-scripts/zsh_pokemon.sh:33` | No | none (CachyOS `cachyos` repo provides it) | r112.0483c85b-2 |
| `yay-bin` | `install-scripts/yay.sh:12` | No | none (AUR-helper bootstrap) | 13.1.0-1 |
| `paru-bin` | `install-scripts/paru.sh:12` | No | none (AUR-helper bootstrap) | 2.2.1-1 |
| `wallust` | `install-scripts/wallust.sh:32` (bundled 3.5.2 tarball) | No | none | 3.5.2-2 |
| `nvidia-dkms` | `install-scripts/nvidia.sh:12` | No | **`extra/nvidia-open-dkms` 620.85.02-1** | not in the AUR |

### Notes

- `nvidia-dkms` no longer exists anywhere: not in the configured repos and not
  in the AUR. The proprietary kernel module was superseded by the open module,
  so `extra/nvidia-open-dkms` is the replacement. It `provides` `NVIDIA-MODULE`
  and `conflicts` with `nvidia-dkms`, so the two cannot be installed together.
- `wlogout` and `pokemon-colorscripts-git` are AUR-only for vanilla Arch, but
  the CachyOS `cachyos` repository ships both, so on CachyOS neither needs the
  AUR helper.
- `wallust` is AUR-only. `install-scripts/wallust.sh` deliberately builds the
  bundled 3.5.2 tarball and pins the package through `IgnorePkg = wallust` in
  `/etc/pacman.conf`, so a newer AUR release cannot replace it.
- Dynamically generated names are not listed above because they resolve in the
  repositories: `<kernel-pkgbase>-headers` from `install-scripts/nvidia.sh:60`
  (for example `linux-headers`, `linux-cachyos-headers`).

## Packages that look like AUR but are not

These were AUR-only in the past and are now in `extra`, so they are ordinary
repository packages and must not require an AUR helper:

`hyprland`, `hypridle`, `hyprlock`, `hyprpolkitagent`, `hyprsunset`,
`hyprland-guiutils`, `hyprlauncher`, `hyprpaper`, `hyprpicker`, `hyprpwcenter`,
`hyprshutdown`, `hyprtoolkit`, `luciole`, `quickshell`, `uwsm`, `cliphist`,
`swaync`, `awww`, `asusctl`, `rog-control-center`, `libdbusmenu-gtk3`, `yazi`,
`nwg-look`, `nwg-displays`, `nwg-dock-hyprland`, `gtk-layer-shell`,
`python-pyquery`, `7zip`, `bat`, `bubblewrap`, `poppler`, `xdg-terminal-exec`,
`gvfs-smb`.

## Corrections applied on this branch

- `waybar-git` replaced with the repository package `extra/waybar`
  (`install-scripts/01-hypr-pkgs.sh`), and the installer now removes a legacy
  `waybar-git` install instead of deleting the repository `waybar`.
- `install_package` / `install_package_f` now choose their backend per package:
  `pacman` for anything a sync repository provides, and `yay`/`paru` only for
  the AUR-only packages above. The AUR helper is no longer a hard requirement
  for a normal install.
- `nvidia-dkms` replaced with `nvidia-open-dkms`
  (`install-scripts/nvidia.sh`).
