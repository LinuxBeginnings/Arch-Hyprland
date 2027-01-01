#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# 💫 https://github.com/LinuxBeginnings 💫 #
# Update dependencies and summarize results

usage() {
  cat <<'EOF'
Usage: install-scripts/update-deps.sh [options]

Options:
  -d, --dry-run           Print scripts that would run, then exit.
  -p, --pre-cleanup       Run 0*-pre-cleanup.sh if present.
  -h, --help              Show this help and exit.

Env overrides:
  DEPENDENCIES_SCRIPT     Path to dependencies script
  PACKAGES_SCRIPT         Path to packages script
  WITTY_SCRIPT            Path to witty terminal script
  CHECK_SCRIPT            Path to final check script
EOF
}

DRY_RUN=0
INCLUDE_PRE_CLEANUP=0

while [ $# -gt 0 ]; do
  case "$1" in
  -d|--dry-run)
    DRY_RUN=1
    shift
    ;;
  -p|--pre-cleanup)
    INCLUDE_PRE_CLEANUP=1
    shift
    ;;
  -h|--help)
    usage
    exit 0
    ;;
  *)
    echo "Unknown option: $1"
    usage
    exit 1
    ;;
  esac
done

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PARENT_DIR="$SCRIPT_DIR/.."
LOG_DIR="$PARENT_DIR/Install-Logs"
# Global_functions.sh records every package it failed to install or remove here
FAILED_PACKAGES_FILE="$LOG_DIR/.failed-packages"

mkdir -p "$LOG_DIR"
cd "$PARENT_DIR" || {
  echo "Failed to change directory to $PARENT_DIR"
  exit 1
}

shopt -s nullglob
scripts=("$SCRIPT_DIR"/0*-*.sh)
shopt -u nullglob

pick_script() {
  local pattern="$1"
  local s
  for s in "${scripts[@]}"; do
    case "$s" in
      *"$pattern"*) echo "$s"; return 0 ;;
    esac
  done
  return 1
}

DEPENDENCIES_SCRIPT="${DEPENDENCIES_SCRIPT:-$(pick_script "dependencies" || pick_script "base")}"
PACKAGES_SCRIPT="${PACKAGES_SCRIPT:-$(pick_script "hypr-pkgs" || pick_script "pkgs")}"
CHECK_SCRIPT="${CHECK_SCRIPT:-$(pick_script "Final-Check" || pick_script "Final")}"
PRE_CLEANUP_SCRIPT="$(pick_script "pre-cleanup" || true)"
WITTY_SCRIPT="${WITTY_SCRIPT:-$SCRIPT_DIR/install-witty-terminal.sh}"

if [ -n "$DEPENDENCIES_SCRIPT" ] && [ ! -f "$DEPENDENCIES_SCRIPT" ]; then
  echo "Script not found: $DEPENDENCIES_SCRIPT"
  exit 1
fi
if [ -n "$PACKAGES_SCRIPT" ] && [ ! -f "$PACKAGES_SCRIPT" ]; then
  echo "Script not found: $PACKAGES_SCRIPT"
  exit 1
fi
if [ -n "$CHECK_SCRIPT" ] && [ ! -f "$CHECK_SCRIPT" ]; then
  echo "Script not found: $CHECK_SCRIPT"
  exit 1
fi
if [ "$INCLUDE_PRE_CLEANUP" -eq 1 ] && [ -n "$PRE_CLEANUP_SCRIPT" ] && [ ! -f "$PRE_CLEANUP_SCRIPT" ]; then
  echo "Script not found: $PRE_CLEANUP_SCRIPT"
  exit 1
fi
if [ -n "$WITTY_SCRIPT" ] && [ ! -f "$WITTY_SCRIPT" ]; then
  echo "Script not found: $WITTY_SCRIPT"
  exit 1
fi

is_foot_installed() {
  command -v foot >/dev/null 2>&1 && {
    if command -v pacman >/dev/null 2>&1; then
      pacman -Q foot-themes &>/dev/null
    else
      [ -d /usr/share/foot/themes ]
    fi
  }
}

is_witty_installed() {
  command -v witty >/dev/null 2>&1 || [ -x /usr/local/bin/witty ]
}

get_witty_installed_version() {
  local bin="witty"
  if ! command -v witty >/dev/null 2>&1 && [ -x /usr/local/bin/witty ]; then
    bin="/usr/local/bin/witty"
  fi
  "$bin" --version 2>/dev/null | sed -nE 's/^[Ww]itty[[:space:]]+v?([0-9]+(\.[0-9]+)+).*/\1/p' | head -n1
}

get_witty_latest_version() {
  local tag=""
  local release_json=""
  release_json="$(curl -fsSL --connect-timeout 5 -m 10 "https://api.github.com/repos/witty-terminal/witty/releases/latest" 2>/dev/null)" || true
  if [ -n "$release_json" ]; then
    if command -v jq >/dev/null 2>&1; then
      tag="$(printf '%s' "$release_json" | jq -r '.tag_name // empty' 2>/dev/null)"
    elif command -v python3 >/dev/null 2>&1; then
      tag="$(printf '%s' "$release_json" | python3 -c 'import json, sys; data = json.load(sys.stdin); print(data.get("tag_name", ""))' 2>/dev/null)"
    fi
    if [ -z "$tag" ]; then
      tag="$(printf '%s' "$release_json" | sed -nE 's/.*"tag_name":[[:space:]]*"([^"]+)".*/\1/p' | head -n1)"
    fi
  fi
  if [ -z "$tag" ]; then
    local eff_url
    eff_url="$(curl -fsSLI --connect-timeout 5 -m 10 -o /dev/null -w "%{url_effective}" "https://github.com/witty-terminal/witty/releases/latest" 2>/dev/null)" || true
    if [ -n "$eff_url" ] && [ "$eff_url" != "https://github.com/witty-terminal/witty/releases/latest" ]; then
      tag="$(basename "$eff_url")"
    fi
  fi
  tag="${tag#v}"
  printf '%s' "$tag"
}

witty_needs_update() {
  if ! is_witty_installed; then
    return 1
  fi
  local installed_ver latest_ver
  installed_ver="$(get_witty_installed_version)"
  if [ -z "$installed_ver" ]; then
    return 0
  fi
  latest_ver="$(get_witty_latest_version)"
  if [ -z "$latest_ver" ]; then
    return 1
  fi
  if command -v vercmp >/dev/null 2>&1; then
    [ "$(vercmp "$installed_ver" "$latest_ver")" -lt 0 ]
    return $?
  fi
  if [ "$installed_ver" != "$latest_ver" ] && [ "$(printf '%s\n%s\n' "$installed_ver" "$latest_ver" | sort -V | head -n1)" = "$installed_ver" ]; then
    return 0
  fi
  return 1
}

if [ "$DRY_RUN" -eq 1 ]; then
  echo "Dry run. Scripts that would execute:"
  [ -n "$DEPENDENCIES_SCRIPT" ] && echo "  dependencies: $DEPENDENCIES_SCRIPT"
  [ -n "$PACKAGES_SCRIPT" ] && echo "  packages: $PACKAGES_SCRIPT"
  [ "$INCLUDE_PRE_CLEANUP" -eq 1 ] && [ -n "$PRE_CLEANUP_SCRIPT" ] && echo "  pre-cleanup: $PRE_CLEANUP_SCRIPT"
  if ! is_foot_installed; then
    echo "  foot terminal / themes: not installed (will install foot foot-themes)"
  else
    echo "  foot terminal / themes: skipped (already installed at $(command -v foot))"
  fi
  if is_witty_installed; then
    local_witty_ver="$(get_witty_installed_version)"
    latest_witty_ver="$(get_witty_latest_version)"
    if witty_needs_update; then
      [ -n "$WITTY_SCRIPT" ] && echo "  witty terminal: $WITTY_SCRIPT (update available: ${local_witty_ver:-unknown} -> ${latest_witty_ver:-latest})"
    else
      echo "  witty terminal: skipped (already up-to-date at ${local_witty_ver:-unknown})"
    fi
  fi
  [ -n "$CHECK_SCRIPT" ] && echo "  final check: $CHECK_SCRIPT"
  exit 0
fi

RUN_STAMP="$(date +%d-%H%M%S)"
DEPENDENCIES_LOG="$LOG_DIR/update-deps-${RUN_STAMP}_dependencies.log"
PACKAGES_LOG="$LOG_DIR/update-deps-${RUN_STAMP}_packages.log"
PRE_CLEANUP_LOG="$LOG_DIR/update-deps-${RUN_STAMP}_pre-cleanup.log"
WITTY_LOG="$LOG_DIR/update-deps-${RUN_STAMP}_witty.log"
CHECK_LOG="$LOG_DIR/update-deps-${RUN_STAMP}_check.log"

# Start with a clean failure report, so the summary covers this run only
rm -f "$FAILED_PACKAGES_FILE"

strip_ansi() {
  sed -r 's/\x1B\[[0-9;]*[mK]//g'
}

dependencies_status=0
packages_status=0
pre_cleanup_status=0
witty_status=0
witty_ran=0
check_status=0

if [ -n "$DEPENDENCIES_SCRIPT" ]; then
  echo "Running dependencies script: $(basename "$DEPENDENCIES_SCRIPT")"
  bash "$DEPENDENCIES_SCRIPT" 2>&1 | tee "$DEPENDENCIES_LOG"
  dependencies_status=${PIPESTATUS[0]}
fi

if [ -n "$PACKAGES_SCRIPT" ]; then
  echo
  echo "Running packages script: $(basename "$PACKAGES_SCRIPT")"
  bash "$PACKAGES_SCRIPT" 2>&1 | tee "$PACKAGES_LOG"
  packages_status=${PIPESTATUS[0]}
fi

# Ensure foot terminal and foot-themes are installed
if ! is_foot_installed; then
  echo
  echo "foot or foot-themes not found. Installing foot and foot-themes..."
  if ! sudo pacman -S --noconfirm --needed foot foot-themes 2>&1 | tee -a "$PACKAGES_LOG"; then
    echo "foot / foot-themes install failed."
  fi
fi

if [ "$INCLUDE_PRE_CLEANUP" -eq 1 ] && [ -n "$PRE_CLEANUP_SCRIPT" ]; then
  echo
  echo "Running pre-cleanup script: $(basename "$PRE_CLEANUP_SCRIPT")"
  bash "$PRE_CLEANUP_SCRIPT" 2>&1 | tee "$PRE_CLEANUP_LOG"
  pre_cleanup_status=${PIPESTATUS[0]}
fi

if is_witty_installed; then
  installed_witty="$(get_witty_installed_version)"
  latest_witty="$(get_witty_latest_version)"
  if witty_needs_update; then
    if [ -n "$WITTY_SCRIPT" ]; then
      echo
      echo "Witty terminal update available (${installed_witty:-unknown} -> ${latest_witty:-latest}). Running witty terminal script: $(basename "$WITTY_SCRIPT")"
      bash "$WITTY_SCRIPT" --update 2>&1 | tee "$WITTY_LOG"
      witty_status=${PIPESTATUS[0]}
      witty_ran=1
    fi
  else
    echo
    echo "Witty terminal already up-to-date (${installed_witty:-unknown}). Skipping witty terminal script."
  fi
fi

if [ -n "$CHECK_SCRIPT" ]; then
  echo
  echo "Running final check: $(basename "$CHECK_SCRIPT")"
  bash "$CHECK_SCRIPT" 2>&1 | tee "$CHECK_LOG"
  check_status=${PIPESTATUS[0]}
fi

clean_dependencies_log="$(mktemp)"
clean_packages_log="$(mktemp)"
clean_witty_log="$(mktemp)"
clean_check_log="$(mktemp)"
if [ -f "$DEPENDENCIES_LOG" ]; then
  strip_ansi < "$DEPENDENCIES_LOG" > "$clean_dependencies_log"
fi
if [ -f "$PACKAGES_LOG" ]; then
  strip_ansi < "$PACKAGES_LOG" > "$clean_packages_log"
fi
if [ -f "$WITTY_LOG" ]; then
  strip_ansi < "$WITTY_LOG" > "$clean_witty_log"
fi
if [ -f "$CHECK_LOG" ]; then
  strip_ansi < "$CHECK_LOG" > "$clean_check_log"
fi

mapfile -t installed_pkgs < <(cat "$clean_packages_log" "$clean_witty_log" 2>/dev/null | awk '/\[OK\] (Package |.*Witty terminal)/{print $3}' | sort -u)

# Read the failure report the scripts wrote instead of scraping the log for one
# message shape, so failed removals are reported next to failed installs
failed_pkgs=()
if [ -s "$FAILED_PACKAGES_FILE" ]; then
  mapfile -t failed_pkgs < <(sort -u "$FAILED_PACKAGES_FILE")
fi

latest_final_log="$(ls -t "$LOG_DIR"/00_CHECK-*_installed.log 2>/dev/null | head -n 1)"
missing_pkgs=()
if [ -n "$latest_final_log" ] && [ -f "$latest_final_log" ]; then
  mapfile -t missing_pkgs < <(strip_ansi < "$latest_final_log" | awk 'NF==1')
fi

rm -f "$clean_dependencies_log" "$clean_packages_log" "$clean_witty_log" "$clean_check_log"

echo
echo "Summary"
echo "-------"
echo "Dependencies script: ${DEPENDENCIES_SCRIPT:-none}"
echo "Packages script: ${PACKAGES_SCRIPT:-none}"
if [ "$INCLUDE_PRE_CLEANUP" -eq 1 ]; then
  echo "Pre-cleanup script: ${PRE_CLEANUP_SCRIPT:-none}"
fi
if is_witty_installed; then
  local_witty_ver="$(get_witty_installed_version)"
  if [ "$witty_ran" -eq 1 ]; then
    echo "Witty terminal script: ${WITTY_SCRIPT:-none} (updated from ${local_witty_ver:-unknown} to ${latest_witty:-latest})"
    echo "Witty terminal exit status: $witty_status"
  else
    echo "Witty terminal: present and up-to-date (${local_witty_ver:-unknown})"
  fi
fi
echo "Final check script: ${CHECK_SCRIPT:-none}"
if is_foot_installed; then
  echo "Foot terminal & themes: present"
else
  echo "Foot terminal & themes: missing"
fi
echo "Dependencies exit status: $dependencies_status"
echo "Packages exit status: $packages_status"
if [ "$INCLUDE_PRE_CLEANUP" -eq 1 ]; then
  echo "Pre-cleanup exit status: $pre_cleanup_status"
fi
echo "Check exit status: $check_status"
echo

if [ ${#installed_pkgs[@]} -gt 0 ]; then
  echo "Installed packages (${#installed_pkgs[@]}): ${installed_pkgs[*]}"
else
  echo "Installed packages: none detected"
fi

if [ ${#failed_pkgs[@]} -gt 0 ]; then
  echo "Failed installs (${#failed_pkgs[@]}): ${failed_pkgs[*]}"
else
  echo "Failed installs: none detected"
fi

if [ ${#missing_pkgs[@]} -gt 0 ]; then
  echo "Missing packages from final check (${#missing_pkgs[@]}): ${missing_pkgs[*]}"
else
  echo "Missing packages from final check: none detected"
fi

if [ "$dependencies_status" -ne 0 ] || [ "$packages_status" -ne 0 ] ||
  [ "$check_status" -ne 0 ] || [ "$pre_cleanup_status" -ne 0 ] || [ "$witty_status" -ne 0 ]; then
  echo
  echo "One or more steps failed; review the logs above."
  exit 1
fi

exit 0
