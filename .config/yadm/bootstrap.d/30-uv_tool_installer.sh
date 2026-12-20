#!/usr/bin/env bash
# 30-uv_tool_installer.sh [options] [manifest] uses the default list in files/ when omitted.

set -uo pipefail

# ------------------------------------------------------------------------------
# Configuration
# ------------------------------------------------------------------------------

# Default list of Python CLI tools to install when no input file is given.
# Supports package specs accepted by `uv tool install` (e.g., "ruff", "httpie==3.2.4").
# shellcheck source=../scripts/syncopated-theme.sh
source "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/../scripts/syncopated-theme.sh" || exit 1
DEFAULT_FILE="$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/../files/uv-tools.txt"

# Optional extra flags passed to `uv tool install`.
UV_FLAGS=()

# Array that will hold the final list of Python apps to install
APPS=()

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
Usage: $(basename "$0") [OPTIONS] [apps_file]

Options:
  --upgrade        Pass '--upgrade' to 'uv tool install' to update existing tools
  --force          Pass '--force' to 'uv tool install' to force reinstallation
  -h, --help       Show this help message and exit

Arguments:
  apps_file        Optional path to a text file with one Python app per line.
                   Blank lines and '#' comments are ignored.
                   If omitted, the script installs $DEFAULT_FILE.
EOF
}

# Install a single Python CLI tool using `uv tool install`
install_app() {
    local app="$1"

    if (( ${#UV_FLAGS[@]} > 0 )); then
        uv tool install "${UV_FLAGS[@]}" "$app"
    else
        uv tool install "$app"
    fi
}

# Load app names from a file, stripping comments and surrounding whitespace
load_apps_from_file() {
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
            APPS+=("$line")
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
            --upgrade)
                UV_FLAGS+=("--upgrade")
                ;;
            --force)
                UV_FLAGS+=("--force")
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

    if ! command -v uv >/dev/null 2>&1; then
        log_error "Missing bootstrap prerequisite: uv"
        exit "$RC_FAILED"
    fi

    load_apps_from_file "${input_file:-$DEFAULT_FILE}"

    if (( ${#APPS[@]} == 0 )); then
        log_warn "No Python apps to install. Exiting."
        exit 0
    fi

    log_info "Starting installation of ${#APPS[@]} Python tool(s)..."
    echo

    local -a installed=()
    local -a failed=()

    # Iterate through each app and install it
    for app in "${APPS[@]}"; do
        log_info "Installing: $app"

        if install_app "$app"; then
            log_ok "Successfully installed: $app"
            installed+=("$app")
        else
            log_error "Failed to install: $app"
            failed+=("$app")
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
        log_info "All Python tools installed successfully."
    fi
}

main "$@"