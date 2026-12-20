#!/usr/bin/env bash
# 85-vs_code_extension_installer.sh [options] [manifest] uses the default list in files/ when omitted.

set -uo pipefail

# ------------------------------------------------------------------------------
# Configuration
# ------------------------------------------------------------------------------

# Default list of VS Code extension IDs (publisher.extension) to install
# when no input file is provided.
# shellcheck source=../scripts/syncopated-theme.sh
source "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/../scripts/syncopated-theme.sh" || exit 1
# shellcheck source=../scripts/user-defaults.sh
source "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/../scripts/user-defaults.sh" || exit 1
DEFAULT_FILE="$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/../files/default-vscode-extensions.txt"

# Flatpak application ID for Visual Studio Code


# Optional extra flags passed to `code --install-extension`
VSCODE_FLAGS=()

# Prefer Flatpak over system package if both are installed
PREFER_FLATPAK=false

# Command array populated by detect_vscode()
CODE_CMD=()

# Array that will hold the final list of extensions to install
EXTENSIONS=()

# ------------------------------------------------------------------------------
# Terminal Colors (disabled automatically when output is not a TTY)
# ------------------------------------------------------------------------------
if [[ -t 1 ]]; then
    COLOR_BLUE='\033[0;34m'
    COLOR_GREEN='\033[0;32m'
    COLOR_YELLOW='\033[0;33m'
    COLOR_RED='\033[0;31m'
    COLOR_BOLD='\033[1m'
    COLOR_RESET='\033[0m'
else
    COLOR_BLUE=''
    COLOR_GREEN=''
    COLOR_YELLOW=''
    COLOR_RED=''
    COLOR_BOLD=''
    COLOR_RESET=''
fi

# ------------------------------------------------------------------------------
# Helper Functions
# ------------------------------------------------------------------------------

log_info() {
    printf "%b[INFO]%b %s\n" "$COLOR_BLUE" "$COLOR_RESET" "$1"
}

log_ok() {
    printf "%b[ OK ]%b %s\n" "$COLOR_GREEN" "$COLOR_RESET" "$1"
}

log_warn() {
    printf "%b[WARN]%b %s\n" "$COLOR_YELLOW" "$COLOR_RESET" "$1"
}

log_error() {
    printf "%b[ERR ]%b %s\n" "$COLOR_RED" "$COLOR_RESET" "$1" >&2
}

print_usage() {
    cat <<EOF
Usage: $(basename "$0") [OPTIONS] [extensions_file]

Options:
  --force            Pass '--force' to update or reinstall existing extensions
  --prefer-flatpak   Use Flatpak VS Code if both system and Flatpak are installed
  -h, --help         Show this help message and exit

Arguments:
  extensions_file    Optional path to a text file with one extension ID per line
                     (e.g., publisher.extension). Blank lines and '#' comments
                     are ignored. If omitted, installs $DEFAULT_FILE.
EOF
}

# Detect VS Code installation (system package or Flatpak) and populate CODE_CMD
detect_vscode() {
    local system_code=""
    local has_flatpak=false

    if command -v code >/dev/null 2>&1; then
        system_code="$(command -v code)"
    fi

    # Check if Flatpak is available and VS Code Flatpak is installed
    if command -v flatpak >/dev/null 2>&1; then
        if flatpak info "$FLATPAK_APP_ID" >/dev/null 2>&1; then
            has_flatpak=true
        fi
    fi

    # Choose which VS Code installation to use
    if [[ "$PREFER_FLATPAK" == true && "$has_flatpak" == true ]]; then
        CODE_CMD=("flatpak" "run" "$FLATPAK_APP_ID")
        log_info "VS Code detected (Flatpak): $FLATPAK_APP_ID"
    elif [[ -n "$system_code" ]]; then
        CODE_CMD=("$system_code")
        log_info "VS Code detected (System package): $system_code"
        if [[ "$has_flatpak" == true ]]; then
            log_info "Note: Flatpak VS Code is also installed. Use --prefer-flatpak to target it instead."
        fi
    elif [[ "$has_flatpak" == true ]]; then
        CODE_CMD=("flatpak" "run" "$FLATPAK_APP_ID")
        log_info "VS Code detected (Flatpak): $FLATPAK_APP_ID"
    else
        log_error "VS Code was not detected as a system package (/usr/bin/code) or Flatpak ($FLATPAK_APP_ID)."
        log_info "Please install Visual Studio Code and re-run this script."
        exit "$RC_SKIPPED"
    fi
}

# Install a single VS Code extension
install_extension() {
    local extension="$1"

    if (( ${#VSCODE_FLAGS[@]} > 0 )); then
        "${CODE_CMD[@]}" --install-extension "$extension" "${VSCODE_FLAGS[@]}"
    else
        "${CODE_CMD[@]}" --install-extension "$extension"
    fi
}

# Load extension IDs from a file, stripping comments and surrounding whitespace
load_extensions_from_file() {
    local file="$1"

    if [[ ! -f "$file" ]]; then
        log_error "File not found: $file"
        exit 1
    fi

    if [[ ! -r "$file" ]]; then
        log_error "File is not readable: $file"
        exit 1
    fi

    local line=""
    while IFS= read -r line || [[ -n "$line" ]]; do
        # Strip inline comments starting with '#'
        line="${line%%#*}"
        # Trim leading whitespace
        line="${line#"${line%%[![:space:]]*}"}"
        # Trim trailing whitespace
        line="${line%"${line##*[![:space:]]}"}"

        # Skip empty lines
        if [[ -n "$line" ]]; then
            EXTENSIONS+=("$line")
        fi
    done < "$file"
}

# ------------------------------------------------------------------------------
# Main Execution
# ------------------------------------------------------------------------------

main() {
    local input_file=""

    # Parse CLI arguments
    for arg in "$@"; do
        case "$arg" in
            --force)
                VSCODE_FLAGS+=("--force")
                ;;
            --prefer-flatpak)
                PREFER_FLATPAK=true
                ;;
            -h|--help)
                print_usage
                exit 0
                ;;
            -*)
                log_error "Unknown option: $arg"
                print_usage
                exit 1
                ;;
            *)
                if [[ -n "$input_file" ]]; then
                    log_error "Multiple input files provided. Please specify only one file."
                    print_usage
                    exit 1
                fi
                input_file="$arg"
                ;;
        esac
    done

    detect_vscode

    load_extensions_from_file "${input_file:-$DEFAULT_FILE}"

    if (( ${#EXTENSIONS[@]} == 0 )); then
        log_warn "No extensions to install. Exiting."
        exit 0
    fi

    log_info "Starting installation of ${#EXTENSIONS[@]} VS Code extension(s)..."
    echo

    local -a installed=()
    local -a failed=()

    # Iterate through each extension and install it
    for ext in "${EXTENSIONS[@]}"; do
        log_info "Installing: $ext"

        if install_extension "$ext"; then
            log_ok "Successfully installed: $ext"
            installed+=("$ext")
        else
            log_error "Failed to install: $ext"
            failed+=("$ext")
        fi
        echo
    done

    # Print final summary
    printf "%b========================================%b\n" "$COLOR_BOLD" "$COLOR_RESET"
    printf "%bInstallation Summary%b\n" "$COLOR_BOLD" "$COLOR_RESET"
    printf "%b========================================%b\n" "$COLOR_BOLD" "$COLOR_RESET"
    log_ok "Installed (${#installed[@]}): ${installed[*]:-none}"

    if (( ${#failed[@]} > 0 )); then
        log_error "Failed (${#failed[@]}): ${failed[*]}"
        exit 1
    else
        log_info "All VS Code extensions installed successfully."
    fi
}

main "$@"