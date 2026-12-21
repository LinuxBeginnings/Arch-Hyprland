#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Manage the VAUR AUR repository (https://vaur.butterfly.so) in yay.
# Usage: ./add-vaur.sh [-i|-r|-c|-s|-h]

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
COLOURS="$SCRIPT_DIR/src/Arch-Hyprland/install-scripts/colours.sh"

if [ ! -r "$COLOURS" ]; then
  printf '[ERROR] Missing colour helper: %s\n' "$COLOURS" >&2
  exit 1
fi
# shellcheck source=src/Arch-Hyprland/install-scripts/colours.sh
source "$COLOURS"

VAUR_URL="https://vaur.butterfly.so"
VAUR_RPC="https://vaur.butterfly.so/rpc"
DEFAULT_URL="https://aur.archlinux.org"
DEFAULT_RPC="https://aur.archlinux.org/rpc"
YAY_CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}/yay/config.json"

TMP_DIR=""
cleanup() {
  if [ -n "$TMP_DIR" ]; then
    rm -rf "$TMP_DIR"
  fi
  return 0
}
trap cleanup EXIT

usage() {
  cat <<EOF
Usage: $(basename "$0") [option]

Manage the VAUR AUR repository ($VAUR_URL) in yay.

Options:
  -i, --install   Set the VAUR URL in the yay config
  -r, --remove    Remove the VAUR URL and restore the default AUR URL
  -c, --check     Check if the VAUR URL is set on this host
  -s, --stats     Show stats for installed AUR (foreign) packages
  -h, --help      Show this help and exit

Examples:
  $(basename "$0") -i
  $(basename "$0") -c
EOF
}

os_field() {
  [ -r /etc/os-release ] || return 0
  (
    # shellcheck disable=SC1091
    . /etc/os-release 2>/dev/null || exit 0
    case "$1" in
      ID) printf '%s' "${ID:-}" ;;
      ID_LIKE) printf '%s' "${ID_LIKE:-}" ;;
      PRETTY_NAME) printf '%s' "${PRETTY_NAME:-}" ;;
    esac
  )
}

verify_arch() {
  if ! command -v pacman >/dev/null 2>&1; then
    error "pacman not found. This script only supports Arch Linux and Arch-based systems."
    return 1
  fi

  local os_id os_like
  os_id="$(os_field ID)"
  os_like="$(os_field ID_LIKE)"
  if [ -n "$os_id" ] && [ "$os_id" != "arch" ] && [[ " $os_like " != *" arch "* ]]; then
    error "This system is not Arch Linux (ID=${os_id}). Exiting."
    return 1
  fi

  ok "Arch system detected: $(os_field PRETTY_NAME)"
  return 0
}

require_non_root() {
  if [ "${EUID:-$(id -u)}" -eq 0 ]; then
    error "Do not run this script as root. Run it as your normal user."
    return 1
  fi
}

yay_version() {
  yay --version 2>/dev/null | head -n 1 || true
}

# Read one string value from the yay JSON config
config_get() {
  local key="$1"
  [ -r "$YAY_CONFIG" ] || return 0
  sed -nE 's/.*"'"$key"'"[[:space:]]*:[[:space:]]*"([^"]*)".*/\1/p' "$YAY_CONFIG" | head -n 1
}

mentions_vaur() {
  [ -r "$YAY_CONFIG" ] && grep -q 'vaur\.butterfly\.so' "$YAY_CONFIG"
}

is_vaur_set() {
  local url rpc
  url="$(config_get aururl)"
  rpc="$(config_get aurrpcurl)"
  # yay saves the RPC URL with a trailing "?"
  rpc="${rpc%\?}"
  [ "$url" = "$VAUR_URL" ] && [ "$rpc" = "$VAUR_RPC" ]
}

ensure_yay() {
  if command -v yay >/dev/null 2>&1; then
    ok "yay is installed: $(yay_version)"
    return 0
  fi

  note "yay is not installed. Installing yay-bin from the AUR."

  if ! command -v git >/dev/null 2>&1 || ! pacman -Qq base-devel >/dev/null 2>&1; then
    info "Installing build tools: base-devel and git"
    if ! sudo pacman -S --needed --noconfirm base-devel git; then
      error "Could not install base-devel and git."
      return 1
    fi
  fi

  TMP_DIR="$(mktemp -d)" || {
    error "Could not create a temporary directory."
    return 1
  }

  info "Cloning yay-bin from the AUR"
  if ! git clone --depth 1 https://aur.archlinux.org/yay-bin.git "$TMP_DIR/yay-bin"; then
    error "Failed to clone yay-bin from the AUR."
    return 1
  fi

  if ! cd "$TMP_DIR/yay-bin"; then
    error "Could not enter the yay-bin source directory."
    return 1
  fi

  info "Building and installing yay-bin"
  if ! makepkg -si --noconfirm; then
    error "Failed to build or install yay-bin."
    return 1
  fi
  cd "$SCRIPT_DIR" || true

  if ! command -v yay >/dev/null 2>&1; then
    error "yay is still not available after installing yay-bin."
    return 1
  fi

  ok "yay-bin installed: $(yay_version)"
}

save_urls() {
  local url="$1" rpc="$2"
  # yay saves the config only together with a query; -Q does not change packages
  if ! yay --save --aururl "$url" --aurrpcurl "$rpc" -Q >/dev/null; then
    error "yay could not save the AUR URL settings."
    return 1
  fi
}

cmd_install() {
  verify_arch || return 1
  require_non_root || return 1
  ensure_yay || return 1

  section "Set VAUR URL"

  if is_vaur_set; then
    ok "VAUR URL is already set on this host."
    info "AUR URL: $VAUR_URL"
    info "AUR RPC URL: $VAUR_RPC"
    info "Config file: $YAY_CONFIG"
    return 0
  fi

  if mentions_vaur; then
    note "VAUR URL is only partially set. Fixing it."
  fi

  info "Setting AUR URL: $VAUR_URL"
  info "Setting AUR RPC URL: $VAUR_RPC"
  save_urls "$VAUR_URL" "$VAUR_RPC" || return 1

  if is_vaur_set; then
    ok "VAUR URL is now set in $YAY_CONFIG"
  else
    error "yay wrote the config, but the VAUR URL was not found in $YAY_CONFIG."
    return 1
  fi
}

cmd_remove() {
  verify_arch || return 1
  require_non_root || return 1

  section "Remove VAUR URL"

  if ! mentions_vaur; then
    ok "VAUR URL is not set. yay already uses the default AUR URL."
    return 0
  fi

  if command -v yay >/dev/null 2>&1; then
    info "Restoring the default AUR URL: $DEFAULT_URL"
    save_urls "$DEFAULT_URL" "$DEFAULT_RPC" || return 1
  else
    note "yay is not installed. Editing $YAY_CONFIG directly."
    if ! sed -i -E \
      -e "s#\"$VAUR_RPC\"#\"$DEFAULT_RPC\"#g" \
      -e "s#\"$VAUR_URL\"#\"$DEFAULT_URL\"#g" "$YAY_CONFIG"; then
      error "Could not update $YAY_CONFIG."
      return 1
    fi
  fi

  if mentions_vaur; then
    error "The VAUR URL is still present in $YAY_CONFIG."
    return 1
  fi

  ok "VAUR URL removed. yay now uses: $DEFAULT_URL"
}

cmd_check() {
  verify_arch || return 1

  section "VAUR status"

  if command -v yay >/dev/null 2>&1; then
    ok "yay is installed: $(yay_version)"
  else
    warn "yay is not installed."
  fi

  if [ -r "$YAY_CONFIG" ]; then
    info "Config file: $YAY_CONFIG"
    info "AUR URL: $(config_get aururl)"
    info "AUR RPC URL: $(config_get aurrpcurl)"
  else
    info "Config file not found: $YAY_CONFIG"
  fi

  if is_vaur_set; then
    ok "VAUR URL is set on this host."
    return 0
  elif mentions_vaur; then
    warn "VAUR URL is only partially set. Run: $(basename "$0") --install"
    return 1
  else
    note "VAUR URL is not set on this host."
    return 1
  fi
}

cmd_stats() {
  verify_arch || return 1

  section "Installed AUR package stats"

  if command -v yay >/dev/null 2>&1; then
    ok "yay is installed: $(yay_version)"
  else
    note "yay is not installed."
  fi

  local foreign_raw
  foreign_raw="$(pacman -Qm 2>/dev/null || true)"

  if [ -z "$foreign_raw" ]; then
    note "No foreign packages are installed. No AUR package stats available."
    return 0
  fi

  local -a foreign
  mapfile -t foreign <<<"$foreign_raw"

  info "Installed foreign packages (AUR and manually built): ${#foreign[@]}"
  local pkg
  for pkg in "${foreign[@]}"; do
    printf '  %s %s\n' "${SKY_BLUE}${ICON_BULLET}${RESET}" "$pkg"
  done
}

ACTION=""
while [ $# -gt 0 ]; do
  case "$1" in
    -i | --install)
      ACTION="install"
      ;;
    -r | --remove)
      ACTION="remove"
      ;;
    -c | --check)
      ACTION="check"
      ;;
    -s | --stats)
      ACTION="stats"
      ;;
    -h | --help)
      usage
      exit 0
      ;;
    *)
      error "Unknown option: $1"
      usage >&2
      exit 1
      ;;
  esac
  shift
  if [ $# -gt 0 ] && [ -n "$ACTION" ]; then
    error "Use only one option at a time."
    usage >&2
    exit 1
  fi
done

case "$ACTION" in
  install) cmd_install ;;
  remove) cmd_remove ;;
  check) cmd_check ;;
  stats) cmd_stats ;;
  "")
    usage
    exit 0
    ;;
esac
