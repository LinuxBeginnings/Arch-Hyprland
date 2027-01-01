## CHANGELOG

## Jan 2027

- Added:
  - Foot terminal and foot-themes packages
    - Added `foot` and `foot-themes` to `hypr_package` in `install-scripts/01-hypr-pkgs.sh`
    - Added foot terminal and foot-themes verification and automatic installation to `install-scripts/update-deps.sh`

## Dec 2026

- Added:
  - Witty terminal (`witty-terminal`)
    - Ported `install-scripts/install-witty-terminal.sh` to install, update, remove, or check status of Witty terminal from GitHub releases into `/usr/local`
    - Added `witty` as a selectable component option in `install.sh` checklist menu and preset loader (`witty` and `witty_terminal`)
    - Added automatic version check and update logic to `install-scripts/update-deps.sh` to check for newer Witty terminal releases and update when installed
  - Luciole, the Noctalia Wayland file manager, to the default packages
    - `luciole` comes from the Arch `extra` repo and installs with `pacman`
      through `install_package`, so it needs no AUR helper
    - The Noctalia docs only offer a PPA for Debian and Ubuntu; the Arch
      package is the same app and needs no third-party repository
    - Optional Luciole helpers added to `01-hypr-pkgs.sh`:
      - `7zip` to open encrypted 7z archives
      - `bat` for syntax highlighting in previews
      - `bubblewrap` for the `.thumbnailer` helpers
      - `ffmpeg` for video and audio thumbnails
      - `gvfs-smb` for SMB remote folders
      - `poppler` for PDF thumbnails
      - `xdg-terminal-exec` for "open terminal here" actions
  - Missing Hyprland ecosystem packages added to `01-hypr-pkgs.sh`
    - `hyprlauncher` (app launcher), `hyprpaper` (wallpaper utility),
      `hyprpicker` (color picker), `hyprpwcenter` (PipeWire control center),
      `hyprshutdown` (graceful shutdown)
    - `hyprtoolkit`, the GUI toolkit that `hyprlauncher` and
      `hyprland-guiutils` need
    - These join the ecosystem packages already installed: `hyprland`,
      `hypridle`, `hyprlock`, `hyprpolkitagent`, `hyprsunset` and
      `hyprland-guiutils`
  - `02-Final-Check.sh` now checks all new packages
    - Missing `luciole`, the helpers or the Hyprland apps are reported as a
      failed install, like the other essentials
  - `uninstall.sh` menu offers the new user-facing apps
    - `luciole`, `hyprlauncher`, `hyprpicker`, `hyprpaper`, `hyprshutdown`,
      `hyprpwcenter`
    - All are off by default, so a normal uninstall leaves them installed
  - `assets/AUR-pkgs.md` inventory refreshed
    - 155 unique package names (was 141): 146 go through the helper path,
      145 resolve in official repos, 10 are AUR-only
    - The new packages are listed under "Packages that look like AUR but are not"
  - `AUR-pkgs.md`
    - Lists every package the installer cannot get from the official repos,
      with the source line and the alternative when one exists

- Changed:
  - `install.sh`:
    - GTK themes (`gtk_themes.sh`) now installs by default as part of the desktop stack
    - Input group configuration (`InputGroup.sh`) is now required and enabled by default for Waybar functionality
    - Updated input group whiptail dialog message to "Adding you to input group for waybar features"
    - Removed "gtk_themes" and "input_group" from options checklist menu and dry-run loop
    - Removed remaining option handling, defaults, and loop cases for "ags" and "rog"
  - Removed "ags" and "rog" from install.sh menu
    - Quickshell is already installed by default for desktop overview
    - ROG laptops package configuration removed from the default options checklist
  - Packages come from the official repos whenever they are available
    - `install_package` / `install_package_f` pick their backend per package:
      `pacman` for anything a sync repo provides, `yay`/`paru` otherwise
    - The AUR helper is no longer required for a normal install, and a missing
      helper only skips the AUR-only packages
  - Arch installs the repo `waybar` again instead of `waybar-git`
    - A leftover `waybar-git` is removed first, as it conflicts with `waybar`
    - `02-Final-Check.sh` accepts either name

- Fixed:
  - `nvidia.sh` installs `nvidia-open-dkms`
    - `nvidia-dkms` no longer exists in the repositories or the AUR, so the
      package always failed to install
    - A leftover `nvidia-dkms` is removed first, `nvidia-open-dkms` conflicts
      with it
  - `README.md` and `install.sh` no longer mention the removed `nvidia-dkms`
  - A conflict removal that fails is no longer silent
    - `uninstall_package` records it in `Install-Logs/.failed-packages`, so
      `install.sh` reports it and exits non-zero
    - `01-hypr-pkgs.sh` explains that a surviving `waybar-git` blocks the repo
      `waybar`, instead of the install just reporting "already installed"
    - `update-deps.sh` reads `Install-Logs/.failed-packages` instead of
      scraping the log for one message shape, so removals show up there too

## Nov 2026

- Added:
  - `install.sh --dry-run`
    - Prints the options it would use and the scripts it would run
    - Installs, removes and writes nothing, not even a log file
  - `install.sh --preset <file>` is documented in the README

  - `qalculate-gtk` is part of the final check
    - Required by `rofi-calc` (default keybind `SUPER ALT C`)
  - Core keybind/script dependencies are part of the final check
    - `bc`, `brightnessctl`, `curl`, `grim`, `slurp`, `swappy`, `jq`, `pamixer`, `pavucontrol`, `playerctl`, `network-manager-applet`, `hyprpolkitagent`, `hyprsunset`
  - `hyprsunset` and `hyprland-guiutils` are offered in the uninstall menu

- Changed:
  - Color definitions moved to `install-scripts/colours.sh`
    - Was copied into `install.sh`, `uninstall.sh`, `auto-install.sh`, `yay.sh`, `paru.sh` and `Global_functions.sh`
  - Package checks use one `pacman -Qq` snapshot
    - Previously one `pacman -Q` per package, which made reruns slower
  - `install.sh` completion message now tells users to start Hyprland with `start-hyprland`
    - Was the outdated `Hyprland` command, along with a note about the capital `H`
  - Arch installs `waybar-git` instead of the repo `waybar`
    - The repo `waybar` is removed first, as `waybar-git` conflicts with it
    - `uninstall.sh` offers both `waybar` and `waybar-git`
  - `02-Final-Check.sh` reports the `waybar -v` build tag
    - Shows the exact revision, e.g. `Waybar v0.15.0-1100-gf6f73c81 (branch 'master')`
    - Accepts either `waybar` or `waybar-git` as installed
  - `quickshell` is a hard dependency now
    - `quickshell` and `qt6-5compat` are installed with the packages in `01-hypr-pkgs.sh`
    - No longer a separate install step or menu option
    - `quickshell.sh` can still be run manually to reinstall it
    - Added to the `02-Final-Check.sh` dependency check
  - AGS is kept as an optional desktop overview
    - New `ags` choice in the install checklist
    - Installs `install-scripts/ags.sh`; a failure warns instead of stopping, since quickshell is already installed

- Fixed:
  - Install script logs are anchored to the Arch-Hyprland directory
    - `dotfiles-main.sh` wrote to a relative path after entering the dotfiles clone, so reruns could not stash or pull and `copy.sh` never ran
    - `paru.sh` and `yay.sh` did the same when building the AUR helper, and `pipefail` turned the failed log write into a failed install
    - `gtk_themes.sh` lost its error log lines once it entered the themes clone
  - Package failures are reported instead of silently ignored
    - Failed packages are recorded in `Install-Logs/.failed-packages`
    - `install.sh` prints a summary of what failed and exits non-zero
    - `uninstall.sh` reports the packages, directories, and binaries it could not remove and exits non-zero
    - `uninstall.sh` removes its temporary selection files on exit, cancel, or Ctrl+C
  - `install.sh`
    - Preset options are now read correctly (they were always off)
    - No longer restarts itself when the SDDM theme step fails, it warns and skips
    - Fixed stale "edit line 211" message
  - `02-Final-Check.sh`
    - Undefined `${REST}` used for the reset color
    - `rofi-wayland` replaced with `rofi`
    - Exits with status 1 when essential packages are missing, so `update-deps.sh` surfaces it
  - `uninstall.sh` package list uses `rofi`
  - `pipewire.sh`
    - Force reinstall loop used the old `$PIPEWIRE` list instead of `$PIPEWIRE2`
  - `paru.sh`
    - Log was written to `_yay.log`
    - Now checks that an AUR helper was actually built
  - `yay.sh` now checks that an AUR helper was actually built
  - `01-hypr-pkgs.sh` checked `$?` after a pipeline, so failures were masked
  - `wallust.sh`
    - Exits with an error and cleans up when the package build fails
    - No longer adds the repo when `pushd` fails
  - `battery-monitor.sh` could report the wrong battery when more than one has a charge level
  - `disk-monitor.sh` lost its mount list when reading it in a subshell
  - `auto-install.sh` no longer continues when `git clone` fails
  - `dotfiles-main.sh`, `gtk_themes.sh`, `paru.sh`, `yay.sh` now check `cd` before using the new directory
  - `quickshell.sh` and `ags.sh` removed unused preset code calling an undefined function
  - `README.md` rofi troubleshooting note now matches what the installer installs

## Oct 2026

- Added:
  - `lua` (provides `luac`) and `hyprland-guiutils` added to default dependencies
  - `lua`, `hyprland-guiutils`, `luac`, and `hyprland-dialog` added to final check script

## Sep 2026

- Added:
  - utils-linux dependency for Rofi Emoji menu
  - Removed quickshell and XDPH from menu
    - Installed by default

## Aug 2026

- Added:
  - `nwg-dock-hyprland` to packages

## Jun 2026

- Fixed:
  - `wallust.sh`
    - `pacman -Qi` can return NULL value
      - Script checking more robust now
      - Also it won't exit installation, it will be noted as failure

## May 2026

- Fixed:
  - `wallust.sh` errors were causing installation to fail
  - Set whiptail to dark colors
    - On some terminals/systems the light colored text was unreadable
  - Hightlight button `OK/Cancel` changed colors for readablity
  - `auto-install.sh`
    - The script would got a git pull if Distro-Hyprland directory exsited
    - If user started with JakooLit installer it would not get updated code
    - Changed to remove `Distro-Hyprland` and do fresh git clone

  - Added:

- CLI file manager `yazi`
- `install-scripts/wallust.sh`
  - This will verify the version of wallust v3.5.x
    - If v4.0.x it will uninstall it and install v3.5.2
  - It will also pin wallust in `/etc/pacman.conf`
- `install-scripts/update-deps.sh`
  - This will make sure all dependencies are up to date
  - As new features are added to the dotfiles, this will keep deps in sync
- `install-scripts/wallust.sh`
  - Some Arch distros are shipping `wallust v4.0.0-alpha`
  - That is not backwardly compatible to `v3.5.x`
  - All the theme code will have to be updated
  - It removes `wallust` from the install script
  - The `wallust.sh` will check for v4.x and remove it
    - Then install `wallust v3.5.2` from bundled source
    - It will add `wallust` to the `IgnorePkg` list in `/etc/pocman.conf`
  - If still at `wallust v3.5.2` it will just add to `IgnorePkg`
- `socat` to fix `Tak0` scripts
  - Some scripts not executable
  - Set dark theme for whiptail fixes colors washed out on some terminals
    - Removed some duplicate colors
    - Fixed hight on OK/Cancel button
  - Hyprland-Dots download error due to bad link
- Added:
  - `update-deps.sh` Install new dependencies since last install
    - You don't have to re-install everything, verifies you have all new deps
    - If not it will install them
  - `ddcutil` to support external monitor brightness
  - `socat` to fix `Tak0` scripts
  - `stylua` COPR for LUA support

## April 2026

- Fixed `install.sh` overwriting fastfetch config
- Updated install to use `awww` instead of `swww`
  - `swww` is no longer maintained
  - Thank you ` @tonicatOWO` for submitting fix
- Fixed: Polkit issue
  - Added missing QT kvantum pkgs
  - Which prevented programs like `timeshift` and `easyeffects` from starting
  ```bash
  sudo pacman -S qt5-declarative qt5-quickcontrols2 qt6-declarative qt6-quickcontrols2
  ```
- Improved: Error handling in the `install.sh` script
  - Thank you `@moukhtar22` for finding this and filing an issue
- Removed incorrect `qt` packages
  - Thank you `@moukhtar22` for finding this and filing an issue
- Added `rsync` and `hyprsunset`

## Mar 2026

- Fixed issue with policy kit not properly escalating access
- Added check for `rofi` it was begin removed
  - Script was trying to install `rofi-wayland`
  - Package no longer exists
  - Now checks for rofi installed and correct version
- Added check for `paplay`
  - Removes remove delay in playing notification sounds
  - Also needed for `Toggle-Active-Window-Audio.sh`
- Migrated Jakoolit references to LinuxBeginnings
- Updated discord link
- Added `uwsm` in case someone selects that by default
  - Prevents black screen or exiting back to login manager
- Added Spanish translations for CoC, Commit msg,and contributing docs
- Added missing SDDM package for CachyOS distro

## Dec 2025

Added:

- `qt5-quickcontrols2` to sddm.sh - User reported w/o this SDDM crashed on login
  Fixed:
- AGS v1
  - It now does the following:
  - Clone upstream AGS 1.9.0.
  - Stub out PAM/GUtils via pam.ts.
  - Build and install AGS.
  - Install the known-good launcher from install-scripts/ags.launcher.com.github.Aylur.ags.
  - Points /usr/local/bin/ags at that launcher.
  - AGS is no longer removed when you add quickshell.
  - AGS overview is a backup if quickshell overview fails.
- meson build errors
- `rofi-wayland` package changed to 'rofi'
- Add missing monitor scripts from Fedora-Hyprland PR #234

## 22 July 2025

- Updated sddm theme and script to work with the updated simple_sddm_2 theme

## 17 July 2025

- added quickshell script to replace ags for desktop overview

## 08 June 2025

- updated SDDM theme.

## 20 March 2025

- adjusted hyprland installation script. This is great for those who are using -git packages
- added findutils as dependencies

## 11 March 2025

- Added uninstall script
- forked AGS v1 into JakooLit repo. This is just incase Aylur decide to take down v1

## 10 March 2025

- Dropped pyprland in favor of hyprland built in tool for a drop down like terminal and Desktop magnifier

## 06 March 2025

- Switched to whiptail version for Y & N questions
- switched eza to lsd

## 23 Feb 2025

- added Victor Mono Font for proper hyprlock font rendering for Dots v2.3.12
- added Fantasque Sans Mono Nerd for Kitty

## 22 Feb 2025

- replaced eog with loupe
- changed url for installing oh-my-zsh to get wider coverage. Some countries are blocking github raw url's

## 20 Feb 2025

- Added nwg-displays for the upcoming Kools dots v2.3.12

## 18 Feb 2025

- Change default zsh theme to adnosterzak
- pokemon coloscript integrated with fastfetch when opted with pokemon to add some bling
- additional external oh-my-zsh theme

## 06 Feb 2025

- added semi-unattended function.
- move all the initial questions at the beginning

## 04 Feb 2025

- Re-coded for better visibility
- Offered a new SDDM theme.
- script will automatically detect if you have nvidia but script still offer if you want to set up for user

## 29 Jan 2025

- enhanced nvidia.sh to add additional systemd-bootloader entries for nvidia

## 16 Jan 2025

- updated nvidia.sh to install non-git libva-nvidia-driver

## 13 Jan 2025

- replaced polkit-gnome with hyprpolkitagent

## 12 Jan 2025

- switch to final version of aylurs-gtk-shell-v1

## 11 Jan 2025

- added cachyos-hyprland-settings to uninstall

## 06 Jan 2025

- added copying of modified fastfetch-compact for Arch
- default theme for oh my zsh theme is now "funky"

## 26 Dec 2024

- Removal of Bibata Ice cursor on assets since its integrated in the GTK Themes and Icons extract from a separate repo
- integrated hyprcursor in Bibata Ice Cursor

## 15 Nov 2024

- revert Aylurs GTK Shell (AGS) to install older version
- added aylurs-gtk-shell to uninstall

## 20 Sep 2024

- User will be ask if they want to set Thunar as default file manager if they decided to install it

## 19 Sep 2024

- Added fastfetch on tty. However, will be disabled if user decided to install pokemon colorscripts

## 18 Sep 2024

- dotfiles will now be downloaded from main or master branch instead of from the releases version.

## 14 Sep 2024

- remove the final error checks instead, introduced a final check of essential packages to ran Hyprland

## 08 Sep 2024

- Added final error checks on install-logs

## 07 Sep 2024

- added pulseaudio check
- added sof-firmware

## 29 Aug 2024

- switched over to non-git wallust package
- improved indentions on some install scripts

## 28 Aug 2024

- Added final check if hyprland is installed and will give an error to user

## 26 Aug 2024

- Set to uninstall rofi as conflicts with rofi-wayland
- added nvidia_drm.fbdev=1 for grub

## 14 Aug 2024

- added archlinux-keyring on base.sh

## 08 Aug 2024

- Increased to 1 sec delay for installing base-devel [commit](https://github.com/LinuxBeginnings/Arch-Hyprland/commit/7ebfa06c3b186f9bec0bcf268fae401ba67dfc2a)

## 07 Jul 2024

- added eza (ls replacement for tty). Note only on .zshrc

## 25 Jun 2024

- added fbdev=1 for nvidia.sh on `/etc/modprobe.d/nvidia.conf`. see here `https://wiki.hyprland.org/Nvidia/#drm-kernel-mode-setting`

## 26 May 2024

- Added fzf for zsh (CTRL R to invoke FZF history)

## 23 May 2024

- added qalculate-gtk to work with rofi-calc. Default keybinds (SUPER ALT C)
- added power-profiles-daemon for ROG laptops. Note, I cant add to all since it conflicts with TLP, CPU-Auto-frequency etc.
- added fastfetch

## 22 May 2024

- nwg-look is now in extra repo so replaced with nwg-look from nwg-look-bin
- change the sddm theme destination to /etc/sddm.conf.d/10-theme.conf to theme.conf.user

## 19 May 2024

- Disabled the auto-login in .zprofile as it causes auto-login to Hyprland if any wayland was chosen. Can enabled if only using hyprland

## 10 May 2024

- added wallust-git and remove python-pywal for migration to wallust on Hyprland-Dots v2.2.11

## 08 May 2024

- Adjusted sddm.sh since it does not respect preset.sh
- install.sh have been rearranged so it quits if user choose not to proceed

## 07 May 2024

- Minor typo change on nvidia.sh
- switch back to cava since installing cava-git keep it hanging (see known-issue on readme)

## 05 May 2024

- switched to rofi-wayland Extra Repo

## 04 May 2024

- separated fonts installation script for easy debugging

## 03 May 2024

- added python3-pyquery for new weather-waybar python based on Hyprland-Dots

## 02 May 2024

- Added pyprland (hyprland plugin)

## 26 Apr 2024

- Updated sddm.sh for Qt6 variant

## 23 Apr 2024

- Dropping swayidle and swaylock in favor of hypridle and hyprlock

## 20 Apr 2024

- Change default Oh-my-zsh theme to xiong-chiamiov-plus

## 16 Mar 2024

- added hyprcursor

## 1 Mar 2024

- replaced sddm-git with sddm

## 11 Jan 2024

- dropped wlsunset

## 05 Jan 2024

- Added a preset feature
- Added templates for contributing, and reporting, etc

## 01 Jan 2024

- Re-coded complete and test
- Added to spice up pacman.conf including adding of ILoveCandy on it :)

## 30 Dec 2023

- Install scripts reconstructed

## 29 December 2023

- Remove dunst in favor of swaync. NOTE: Part of the script is to also uninstall mako and dunst (if installed) as on my experience, dunst is sometimes taking over the notification even if it is not set to start

## 16 Dec 2023

- zsh theme switched to `agnoster` theme by default
- pywal tty color change disabled by default

## 13 Dec 2023

- switched hyprland to Extra Repo hyprland (both nvidia and non-nvidia). Seeing they are updating all the time :)

## 11 Dec 2023

- Changing over to zsh automatically if user opted
- If chose to install zsh and have no login manager, zsh auto login will auto start Hyprland
- added as optional, with zsh, pokemon colorscripts
- improved zsh install scripts, so even the existing zsh users of can still opt for zsh and oh-my-zsh installation :)

## 03 Dec 2023

- Added kvantum for qt apps theming
- return of wlogout due to theming issues of rofi-power

## 01 Dec 2023

- Added pipewire to install

## 30 Nov 2023

- switched to swaylock-effects-git as non-git does not seem to work

## 29 Nov 2023

- nvidia.sh edited to remove hyprland-nvidia-git as well

## 26 Nov 2023

- nvidia - Move to hyprland-git. see [`commit`](https://github.com/hyprwm/Hyprland/commit/cd96ceecc551c25631783499bd92c6662c5d3616)

## 25 Nov 2023

- drop wlogout since Hyprland-Dots v2.1.9 uses rofi-power

## 23-Nov-2023

- Added Bibata cursor to install if opted for GTK Themes. However, it is not pre-applied. Use nwg-look utility to apply

## 19-Nov-2023

- Adjust dotfiles script to download from releases instead of from upstream
