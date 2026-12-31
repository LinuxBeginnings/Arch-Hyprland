#!/bin/bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# 💫 https://github.com/LinuxBeginnings 💫 #
# Witty terminal install / update / remove / status #

WITTY_GITHUB_RELEASE_API="https://api.github.com/repos/witty-terminal/witty/releases/latest"
WITTY_REPO_URL="https://github.com/witty-terminal/witty"

## WARNING: DO NOT EDIT BEYOND THIS LINE IF YOU DON'T KNOW WHAT YOU ARE DOING! ##
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Change the working directory to the parent directory of the script
PARENT_DIR="$SCRIPT_DIR/.."
cd "$PARENT_DIR" || {
  echo "${ERROR:-[ERROR]} Failed to change directory to $PARENT_DIR"
  exit 1
}

# Source the global functions script
# shellcheck source=install-scripts/Global_functions.sh
if ! source "$(dirname "$(readlink -f "$0")")/Global_functions.sh"; then
  echo "Failed to source Global_functions.sh"
  exit 1
fi

# Set the name of the log file to include the current date and time
LOG="Install-Logs/install-$(date +%d-%H%M%S)_witty-terminal.log"
mkdir -p "$(dirname "$LOG")"

usage() {
  cat <<'EOF'
Usage: install-scripts/install-witty-terminal.sh [options]

Options:
  -h, --help       Show this help message and exit
  -i, --install    Install the latest version of Witty terminal
  -u, --update     Update Witty terminal to current/latest version
  -r, --remove     Remove/uninstall Witty terminal from /usr/local
  -s, --status     Show status (installed yes/no and current version installed)
  -d, --dry-run    Simulate actions without making changes
  -f, --force      Force installation/reinstallation even if version is current
EOF
}

ACTION="install"
FORCE=0

while [ $# -gt 0 ]; do
  case "$1" in
  -h | --help)
    usage
    exit 0
    ;;
  -i | --install)
    ACTION="install"
    shift
    ;;
  -u | --update)
    ACTION="update"
    shift
    ;;
  -r | --remove)
    ACTION="remove"
    shift
    ;;
  -s | --status)
    ACTION="status"
    shift
    ;;
  -d | --dry-run)
    DRY_RUN=1
    shift
    ;;
  -f | --force)
    FORCE=1
    shift
    ;;
  *)
    echo "Unknown option: $1" >&2
    usage >&2
    exit 1
    ;;
  esac
done

detect_arch_target() {
  local raw_arch=""
  raw_arch="$(uname -m 2>/dev/null || echo "x86_64")"

  case "$raw_arch" in
  amd64 | x86_64)
    printf "x86_64"
    ;;
  arm64 | aarch64)
    printf "aarch64"
    ;;
  *)
    printf "%s" "$raw_arch"
    ;;
  esac
}

is_witty_installed() {
  command -v witty >/dev/null 2>&1 || [ -x /usr/local/bin/witty ]
}

get_installed_witty_version() {
  local bin="witty"
  if ! command -v witty >/dev/null 2>&1 && [ -x /usr/local/bin/witty ]; then
    bin="/usr/local/bin/witty"
  fi
  if command -v "$bin" >/dev/null 2>&1 || [ -x "$bin" ]; then
    "$bin" --version 2>/dev/null | sed -nE 's/^[Ww]itty[[:space:]]+v?([0-9]+(\.[0-9]+)+).*/\1/p' | head -n1
  fi
}

witty_version_needs_update() {
  local cur="$1"
  local latest="$2"

  [ -z "$cur" ] && return 0
  [ -z "$latest" ] && return 1

  if command -v vercmp >/dev/null 2>&1; then
    [ "$(vercmp "$cur" "$latest")" -lt 0 ]
    return $?
  fi

  if [ "$cur" != "$latest" ] && [ "$(printf '%s\n%s\n' "$cur" "$latest" | sort -V | head -n1)" = "$cur" ]; then
    return 0
  fi
  return 1
}

fetch_latest_release_info() {
  local arch_target="$1"
  local release_json=""
  local tag=""
  local tarball_url=""
  local tarball_name=""

  echo "${INFO} Querying current release version from ${YELLOW}${WITTY_REPO_URL}${RESET}..." >&2

  release_json="$(curl -fsSL --connect-timeout 10 -m 20 "$WITTY_GITHUB_RELEASE_API" 2>>"$LOG")" || true

  if [ -n "$release_json" ]; then
    if command -v jq >/dev/null 2>&1; then
      tag="$(printf '%s' "$release_json" | jq -r '.tag_name // empty' 2>/dev/null)" || true
      tarball_url="$(printf '%s' "$release_json" | jq -r --arg a "witty-linux-${arch_target}.tar.gz" '[.assets[] | select(.name == $a) | .browser_download_url] | first // empty' 2>/dev/null)" || true
      tarball_name="$(printf '%s' "$release_json" | jq -r --arg a "witty-linux-${arch_target}.tar.gz" '[.assets[] | select(.name == $a) | .name] | first // empty' 2>/dev/null)" || true
    elif command -v python3 >/dev/null 2>&1; then
      local parsed=""
      parsed="$(python3 -c '
import json, sys
arch = sys.argv[1]
target_name = f"witty-linux-{arch}.tar.gz"
try:
    data = json.load(sys.stdin)
    tag = data.get("tag_name", "")
    t_name, t_url = "", ""
    for asset in data.get("assets", []):
        if asset.get("name") == target_name:
            t_name = asset.get("name", "")
            t_url = asset.get("browser_download_url", "")
            break
    print(f"{tag}\t{t_name}\t{t_url}")
except Exception:
    pass
' "$arch_target" <<<"$release_json" 2>/dev/null)" || true
      if [ -n "$parsed" ]; then
        IFS=$'\t' read -r tag tarball_name tarball_url <<<"$parsed"
      fi
    fi

    if [ -z "$tag" ]; then
      tag="$(printf '%s' "$release_json" | sed -nE 's/.*"tag_name":[[:space:]]*"([^"]+)".*/\1/p' | head -n1)" || true
    fi
  fi

  # Fallback if API was unavailable or rate-limited: resolve from GitHub web redirect
  if [ -z "$tag" ]; then
    local eff_url=""
    eff_url="$(curl -fsSLI --connect-timeout 10 -m 20 -o /dev/null -w "%{url_effective}" "${WITTY_REPO_URL}/releases/latest" 2>>"$LOG")" || true
    if [ -n "$eff_url" ] && [ "$eff_url" != "${WITTY_REPO_URL}/releases/latest" ]; then
      tag="$(basename "$eff_url")"
    fi
  fi

  tag="${tag#v}"

  if [ -z "$tarball_url" ] && [ -n "$tag" ]; then
    tarball_name="witty-linux-${arch_target}.tar.gz"
    tarball_url="${WITTY_REPO_URL}/releases/download/${tag}/${tarball_name}"
  elif [ -z "$tarball_url" ]; then
    tarball_name="witty-linux-${arch_target}.tar.gz"
    tarball_url="${WITTY_REPO_URL}/releases/latest/download/${tarball_name}"
  fi

  printf '%s\t%s\t%s\n' "$tag" "$tarball_name" "$tarball_url"
}

show_status() {
  local arch_target
  arch_target="$(detect_arch_target)"

  local installed="no"
  local installed_ver="none"
  if is_witty_installed; then
    installed="yes"
    installed_ver="$(get_installed_witty_version)"
    [ -z "$installed_ver" ] && installed_ver="unknown"
  fi

  local release_info
  release_info="$(fetch_latest_release_info "$arch_target" 2>>"$LOG")" || true
  local latest_ver=""
  IFS=$'\t' read -r latest_ver _ _ <<<"$release_info"

  echo "Witty terminal status:"
  echo "  Installed: $installed"
  echo "  Current version: $installed_ver"
  if [ -n "$latest_ver" ]; then
    echo "  Latest available: $latest_ver"
    if [ "$installed" = "yes" ] && [ "$installed_ver" != "unknown" ]; then
      if witty_version_needs_update "$installed_ver" "$latest_ver"; then
        echo "  Update available: yes"
      else
        echo "  Update available: no (up-to-date)"
      fi
    fi
  fi
}

remove_witty() {
  if ! is_witty_installed; then
    echo "${INFO} Witty terminal is not installed." | tee -a "$LOG"
    return 0
  fi

  echo "${NOTE} Removing Witty terminal from /usr/local..." | tee -a "$LOG"

  if [ "${DRY_RUN:-0}" = "1" ] || [ "${DRY_RUN:-}" = "true" ]; then
    echo "[DRY-RUN] Would remove Witty terminal files and directories from /usr/local" | tee -a "$LOG"
    return 0
  fi

  if command -v request_sudo >/dev/null 2>&1; then
    request_sudo || true
  fi

  local files_to_remove=(
    /usr/local/bin/witty
    /usr/local/share/applications/com.witty_terminal.witty.desktop
    /usr/local/share/metainfo/com.witty_terminal.witty.metainfo.xml
    /usr/local/share/pkgconfig/libwitty-vt.pc
    /usr/local/share/bash-completion/completions/witty.bash
    /usr/local/share/fish/vendor_completions.d/witty.fish
    /usr/local/share/fish/vendor_conf.d/witty-shell-integration.fish
    /usr/local/share/zsh/site-functions/_witty
    /usr/local/share/terminfo/w/witty
    /usr/local/share/terminfo/x/xterm-witty
    /usr/local/share/man/man1/witty.1
    /usr/local/share/man/man5/witty.5
  )

  local f
  for f in "${files_to_remove[@]}"; do
    if [ -e "$f" ] || [ -L "$f" ]; then
      sudo rm -f "$f" 2>/dev/null || true
    fi
  done

  # Remove icons matching com.witty_terminal.witty.*
  for f in /usr/local/share/icons/hicolor/*/apps/com.witty_terminal.witty.*; do
    if [ -e "$f" ] || [ -L "$f" ]; then
      sudo rm -f "$f" 2>/dev/null || true
    fi
  done

  # Remove shared library files
  for f in /usr/local/lib/libwitty-vt.so*; do
    if [ -e "$f" ] || [ -L "$f" ]; then
      sudo rm -f "$f" 2>/dev/null || true
    fi
  done

  # Remove directories
  if [ -d /usr/local/include/witty ]; then
    sudo rm -rf /usr/local/include/witty 2>/dev/null || true
  fi
  if [ -d /usr/local/share/witty ]; then
    sudo rm -rf /usr/local/share/witty 2>/dev/null || true
  fi

  sudo ldconfig 2>/dev/null || true
  command -v update-desktop-database >/dev/null 2>&1 && sudo update-desktop-database /usr/local/share/applications 2>/dev/null || true
  command -v gtk-update-icon-cache >/dev/null 2>&1 && sudo gtk-update-icon-cache -q /usr/local/share/icons/hicolor 2>/dev/null || true

  if [ ! -f /usr/local/bin/witty ]; then
    echo "${OK} Witty terminal has been removed from /usr/local." | tee -a "$LOG"
  else
    echo "${ERROR} Failed to remove /usr/local/bin/witty." | tee -a "$LOG"
    return 1
  fi
}

do_install() {
  local arch_target
  arch_target="$(detect_arch_target)"
  case "$arch_target" in
  x86_64 | aarch64)
    ;;
  *)
    echo "${ERROR} Unsupported architecture for prebuilt Witty terminal binary: ${YELLOW}${arch_target}${RESET}" | tee -a "$LOG"
    exit 1
    ;;
  esac

  local release_info latest_ver tarball_name tarball_url
  release_info="$(fetch_latest_release_info "$arch_target")" || true
  IFS=$'\t' read -r latest_ver tarball_name tarball_url <<<"$release_info"

  if [ -z "$tarball_url" ]; then
    echo "${ERROR} Could not determine download URL for Witty terminal release." | tee -a "$LOG"
    exit 1
  fi

  echo "${INFO} Current Witty terminal version: ${YELLOW}${latest_ver:-latest}${RESET} (architecture: ${arch_target})" | tee -a "$LOG"

  local installed_ver
  installed_ver="$(get_installed_witty_version)"
  if [ -n "$installed_ver" ] && [ -n "$latest_ver" ]; then
    if ! witty_version_needs_update "$installed_ver" "$latest_ver" && [ "${FORCE:-0}" -ne 1 ] && [ "${FORCE_REINSTALL:-0}" -ne 1 ] && [ "${HYPR_FORCE_REINSTALL:-0}" -ne 1 ]; then
      echo "${OK} Witty terminal is already up to date: ${GREEN}${installed_ver}${RESET} (latest: ${latest_ver})" | tee -a "$LOG"
      return 0
    fi
    echo "${INFO} Upgrading Witty terminal from ${YELLOW}${installed_ver}${RESET} to ${GREEN}${latest_ver}${RESET}..." | tee -a "$LOG"
  fi

  if [ "${DRY_RUN:-0}" = "1" ] || [ "${DRY_RUN:-}" = "true" ]; then
    echo "[DRY-RUN] Target release: ${latest_ver:-latest} (${tarball_name})" | tee -a "$LOG"
    echo "[DRY-RUN] Download URL: ${tarball_url}" | tee -a "$LOG"
    echo "[DRY-RUN] Would install Witty binary and assets to /usr/local" | tee -a "$LOG"
    return 0
  fi

  if ! command -v curl >/dev/null 2>&1; then
    echo "${ERROR} curl is required to download Witty terminal." | tee -a "$LOG"
    return 1
  fi
  if ! command -v tar >/dev/null 2>&1; then
    echo "${ERROR} tar is required to extract Witty terminal archive." | tee -a "$LOG"
    return 1
  fi

  local tmp_dir
  tmp_dir="$(mktemp -d)"
  cleanup_tmp() {
    rm -rf "$tmp_dir"
  }
  trap cleanup_tmp EXIT

  echo "${INFO} Downloading ${YELLOW}${tarball_name}${RESET}..." | tee -a "$LOG"
  if ! curl -fsSL "$tarball_url" -o "$tmp_dir/$tarball_name" 2>&1 | tee -a "$LOG"; then
    echo "${ERROR} Failed to download Witty terminal archive from ${tarball_url}" | tee -a "$LOG"
    cleanup_tmp
    trap - EXIT
    return 1
  fi

  echo "${INFO} Extracting ${YELLOW}${tarball_name}${RESET}..." | tee -a "$LOG"
  mkdir -p "$tmp_dir/extracted"
  if ! tar -xzf "$tmp_dir/$tarball_name" -C "$tmp_dir/extracted" 2>&1 | tee -a "$LOG"; then
    echo "${ERROR} Failed to extract Witty terminal archive." | tee -a "$LOG"
    cleanup_tmp
    trap - EXIT
    return 1
  fi

  local witty_root
  witty_root="$(find "$tmp_dir/extracted" -maxdepth 2 -type f -name "witty" -perm -111 -exec dirname {} + 2>/dev/null | head -n1)"
  if [ -n "$witty_root" ]; then
    witty_root="$(dirname "$witty_root")"
  fi
  if [ -z "$witty_root" ] || [ ! -d "$witty_root" ]; then
    witty_root="$tmp_dir/extracted/witty"
  fi

  if [ ! -f "$witty_root/bin/witty" ]; then
    echo "${ERROR} Extracted files do not contain 'bin/witty'." | tee -a "$LOG"
    cleanup_tmp
    trap - EXIT
    return 1
  fi

  if command -v request_sudo >/dev/null 2>&1; then
    request_sudo || true
  fi

  echo "${INFO} Installing Witty terminal to ${YELLOW}/usr/local${RESET}..." | tee -a "$LOG"
  sudo install -d -m 0755 /usr/local/bin
  sudo install -m 0755 "$witty_root/bin/witty" /usr/local/bin/witty 2>&1 | tee -a "$LOG"

  if [ -d "$witty_root/lib" ]; then
    sudo install -d -m 0755 /usr/local/lib
    sudo cp -a "$witty_root/lib/." /usr/local/lib/ 2>&1 | tee -a "$LOG"
  fi

  if [ -d "$witty_root/include" ]; then
    sudo install -d -m 0755 /usr/local/include
    sudo cp -a "$witty_root/include/." /usr/local/include/ 2>&1 | tee -a "$LOG"
  fi

  if [ -d "$witty_root/share" ]; then
    sudo install -d -m 0755 /usr/local/share
    sudo cp -a "$witty_root/share/." /usr/local/share/ 2>&1 | tee -a "$LOG"
  fi

  if ! sudo grep -qxF "/usr/local/lib" /etc/ld.so.conf.d/usr-local.conf 2>/dev/null; then
    echo "/usr/local/lib" | sudo tee -a /etc/ld.so.conf.d/usr-local.conf >/dev/null
  fi
  sudo ldconfig 2>/dev/null || true

  command -v update-desktop-database >/dev/null 2>&1 && sudo update-desktop-database /usr/local/share/applications 2>/dev/null || true
  command -v gtk-update-icon-cache >/dev/null 2>&1 && sudo gtk-update-icon-cache -q /usr/local/share/icons/hicolor 2>/dev/null || true

  cleanup_tmp
  trap - EXIT

  if command -v witty >/dev/null 2>&1 || [ -x /usr/local/bin/witty ]; then
    installed_ver="$(get_installed_witty_version)"
    echo "${OK} ${YELLOW}Witty terminal${RESET} is ready: ${GREEN}${installed_ver:-installed}${RESET}" | tee -a "$LOG"
  else
    echo "${ERROR} Witty terminal was installed but 'witty' was not found on PATH." | tee -a "$LOG"
    return 1
  fi
}

case "$ACTION" in
status)
  show_status
  ;;
remove)
  remove_witty
  ;;
install | update)
  printf "\n%s - Witty terminal (%s)...\n" "${NOTE}" "$ACTION"
  do_install
  ;;
esac

printf "\n%.0s" {1..1}
