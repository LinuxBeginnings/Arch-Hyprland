# AGENTS.md

This file provides guidance to AI agents (such as Warp / Oz) when working with code in this repository.

## Repo essentials
- Active development happens on the `development` branch; fork or branch from there as documented in `CONTRIBUTING.md`.
- Target distribution is **Arch Linux** and Arch-based distros using `pacman`.
- Non-root execution is strictly enforced; scripts escalate with `sudo` when needed.
- Pull requests must use `.github/PULL_REQUEST_TEMPLATE.md` and honor `COMMIT_MESSAGE_GUIDELINES.md`; tests or dry-runs are expected before requesting review.

## Architecture overview
- `install.sh` is the interactive orchestrator:
  - Enforces non-root execution and verifies prerequisites (`pacman`, `sudo`, `base-devel`, `libnewt`/`whiptail`, `pciutils`).
  - Supports `--dry-run` (reports options and scripts without modifying system) and `--preset <file>` (pre-selects checklist options from a shell file).
  - Detects and prompts for AUR helper (`yay` or `paru`) if neither is installed.
  - Checks for active login managers and hardware (NVIDIA GPU).
  - Calls module scripts in `install-scripts/` via `execute_script`.
- `install-scripts/` contains modular installation scripts:
  - `00-base.sh`, `pacman.sh`, `paru.sh`, `yay.sh`: Base system setup and AUR helpers.
  - `01-hypr-pkgs.sh`: Essential and additional Hyprland packages.
  - Component scripts: `hyprland.sh`, `xdph.sh`, `pipewire.sh`, `fonts.sh`, `gtk_themes.sh`, `thunar.sh`, `zsh.sh`, `install-witty-terminal.sh`, `sddm.sh`, `dotfiles-main.sh`, etc.
  - `update-deps.sh`: Keeps dependencies up to date, checks for newer releases of components (such as Witty terminal if installed), and verifies the environment.
  - `02-Final-Check.sh`: Performs final verification of all essential packages.
- `install-scripts/Global_functions.sh` & `colours.sh`:
  - Centralizes logging (`LOG`), formatting, colors, and progress spinners.
  - `install_package`: Checks if a package is provided by configured sync repos and installs with `pacman`; only delegates to AUR helper if the package is AUR-only.
  - `FAILED_PACKAGES_FILE`: Records failed package installations/removals so `install.sh` and `update-deps.sh` report them accurately.
  - `request_sudo`: Keeps sudo credentials alive for background processes.

## Mandatory Changelog Rule
- **Every fix, addition, or behavior change requires updating `CHANGELOGS.md`**:
  - Add an entry under the current month section (e.g. `## Dec 2026`).
  - Group entries under `Added:`, `Changed:`, or `Fixed:`.
  - Include summary and nested bullets explaining the rationale, files modified, and exact behavior change.
  - Nothing ships undocumented.

## Testing and Verification
- Always syntax-check scripts before finishing:
  ```bash
  bash -n install.sh
  bash -n install-scripts/<script>.sh
  shellcheck -x install-scripts/<script>.sh
  ```
- Use `--dry-run` to verify orchestrators:
  ```bash
  ./install.sh --dry-run
  ./install-scripts/update-deps.sh --dry-run
  ```
- Root scripts (`install.sh`, `auto-install.sh`, `uninstall.sh`) and module scripts in `install-scripts/` are designed to be run from the repository root.
