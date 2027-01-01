#!/bin/bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# 💫 https://github.com/LinuxBeginnings 💫 #
# Hyprland Packages #

# edit your packages desired here.
# WARNING! If you remove packages here, dotfiles may not work properly.
# and also, ensure that packages are present in AUR and official Arch Repo

# add packages wanted here
Extra=(
)

hypr_package=(
  #aylurs-gtk-shell
  7zip          # encrypted 7z archives in Luciole
  bat           # syntax highlighting in Luciole previews
  bc
  bubblewrap    # Luciole .thumbnailer helpers
  cliphist
  curl
  ffmpeg        # video/audio thumbnails in Luciole
  grim
  gvfs
  gvfs-mtp
  gvfs-smb      # SMB remote folders in Luciole
  hyprlauncher  # Hyprland app launcher
  hyprland-guiutils
  hyprpaper     # Hyprland wallpaper utility
  hyprpicker    # Hyprland color picker
  hyprpolkitagent
  hyprpwcenter  # Hyprland PipeWire control center
  hyprshutdown  # Hyprland graceful shutdown
  hyprsunset
  hyprtoolkit   # GUI toolkit used by hyprlauncher and hyprland-guiutils
  imagemagick
  inxi
  jq
  kitty
  foot
  foot-themes
  kvantum
  kvantum-qt5
  libspng
  luciole       # Noctalia Wayland file manager
  lua
  nano
  network-manager-applet
  pamixer
  pavucontrol
  libpulse
  playerctl
  poppler       # PDF thumbnails in Luciole
  python-requests
  python-pyquery
  qt5ct
  qt5-declarative
  qt5-quickcontrols2
  qt6ct
  qt6-5compat # required by quickshell
  qt6-declarative
  qt6-svg
  quickshell # desktop overview (required by the dots)
  rofi
  slurp
  swappy
  swaync
  awww
  unzip # needed later
  util-linux
  uwsm       # In case someone selects USWM login
  waybar     # official repo; a legacy waybar-git is removed below
  wget
  wl-clipboard
  wlogout
  #xfce-polkit
  xdg-terminal-exec # terminal actions in Luciole
  xdg-user-dirs
  xdg-utils
  yad
)

# the following packages can be deleted. however, dotfiles may not work properly
hypr_package_2=(
  brightnessctl
  btop
  cava
  loupe
  fastfetch
  gnome-system-monitor
  mousepad
  mpv
  mpv-mpris
  nvtop
  nwg-look
  nwg-displays
  nwg-dock-hyprland
  pacman-contrib
  qalculate-gtk
  yt-dlp
)

# List of packages to uninstall as it conflicts some packages
uninstall=(
  cachyos-hyprland-settings
  mako
  wallust-git
  rofi-lbonn-wayland
  rofi-lbonn-wayland-git
  waybar-git # AUR variant, conflicts with the repo waybar
)

## WARNING: DO NOT EDIT BEYOND THIS LINE IF YOU DON'T KNOW WHAT YOU ARE DOING! ##
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Change the working directory to the parent directory of the script
PARENT_DIR="$SCRIPT_DIR/.."
cd "$PARENT_DIR" || {
  echo "${ERROR} Failed to change directory to $PARENT_DIR"
  exit 1
}

# Source the global functions script
if ! source "$(dirname "$(readlink -f "$0")")/Global_functions.sh"; then
  echo "Failed to source Global_functions.sh"
  exit 1
fi

# Set the name of the log file to include the current date and time
LOG="Install-Logs/install-$(date +%d-%H%M%S)_hypr-pkgs.log"
WALLUST_STATUS_FILE="$PARENT_DIR/Install-Logs/.wallust-status"
rm -f "$WALLUST_STATUS_FILE"
# rofi v2.x presence check (do not remove if already on v2.x)
skip_rofi_uninstall=false
if pacman -Qq rofi &>/dev/null; then
  rofi_version="$(installed_version_of rofi || true)"
  if [[ "${rofi_version%%.*}" == "2" ]]; then
    skip_rofi_uninstall=true
    echo -e "${INFO} rofi ${rofi_version} detected. Skipping uninstall of rofi."
  fi
fi

# conflicting packages removal
overall_failed=0
printf "\n%s - ${SKY_BLUE}Removing some packages${RESET} as it conflicts with KooL's Hyprland Dots \n" "${NOTE}"
for PKG in "${uninstall[@]}"; do
  if [[ "$PKG" == "rofi" && "$skip_rofi_uninstall" == "true" ]]; then
    continue
  fi
  uninstall_package "$PKG" 2>&1 | tee -a "$LOG"
  # $? would be tee's status here, so read the function's exit code from the pipeline
  if [ "${PIPESTATUS[0]}" -ne 0 ]; then
    overall_failed=1
  fi
done

if [ $overall_failed -ne 0 ]; then
  echo -e "${ERROR} Some packages failed to uninstall. Please check the log."
fi

# waybar-git provides waybar, so a removal that failed above would make the
# install below report "waybar is already installed" and skip, leaving the git
# build in place. uninstall_package has already recorded the failure; spell out
# the consequence and the fix instead of letting the skip look normal.
if package_is_installed waybar-git; then
  echo -e "${ERROR} ${YELLOW}waybar-git${RESET} is still installed, so the repository ${YELLOW}waybar${RESET} cannot replace it."
  echo -e "${INFO} Remove it manually and rerun: ${YELLOW}sudo pacman -R waybar-git${RESET}"
  log_to_file "[ERROR] waybar-git is still installed; the repository waybar was not installed"
fi

printf "\n%.0s" {1..1}

# Installation of main components
printf "\n%s - Installing ${SKY_BLUE}KooL's Hyprland necessary packages${RESET} .... \n" "${NOTE}"

for PKG1 in "${hypr_package[@]}" "${hypr_package_2[@]}" "${Extra[@]}"; do
  install_package "$PKG1" "$LOG"
done

printf "\n%.0s" {1..2}

printf "\n%s - Enforcing ${SKY_BLUE}wallust 3.5.x compatibility${RESET} ... \n" "${NOTE}"
wallust_setup_failed=0
if [ -f "$SCRIPT_DIR/wallust.sh" ]; then
  if ! (
    set -o pipefail
    bash "$SCRIPT_DIR/wallust.sh" 2>&1 | tee -a "$LOG"
  ); then
    wallust_setup_failed=1
    echo -e "${WARN} wallust compatibility setup failed. Continuing installation without wallust. Please check ${YELLOW}$LOG${RESET}."
  fi
else
  wallust_setup_failed=1
  echo -e "${WARN} Missing ${YELLOW}$SCRIPT_DIR/wallust.sh${RESET}. Continuing installation without wallust."
fi

if [ "$wallust_setup_failed" -eq 0 ]; then
  printf 'ok\n' >"$WALLUST_STATUS_FILE"
else
  printf 'failed\n' >"$WALLUST_STATUS_FILE"
fi

printf "\n%.0s" {1..1}

# Ensure hyprpolkitagent user service is enabled and running
if systemctl --user list-unit-files 2>/dev/null | grep -q '^hyprpolkitagent\.service'; then
  if ! systemctl --user is-enabled --quiet hyprpolkitagent 2>/dev/null; then
    systemctl --user enable hyprpolkitagent 2>&1 | tee -a "$LOG" || true
  fi
  if ! systemctl --user is-active --quiet hyprpolkitagent 2>/dev/null; then
    systemctl --user start hyprpolkitagent 2>&1 | tee -a "$LOG" || true
  fi
fi
