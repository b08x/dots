#!/usr/bin/env bash
# 04-uv_tool_installer.sh [options] [manifest] uses the default list in files/ when omitted.

set -uo pipefail

# ------------------------------------------------------------------------------
# Configuration
# ------------------------------------------------------------------------------

# Default list of Python CLI tools to install when no input file is given.
# Supports package specs accepted by `uv tool install` (e.g., "ruff", "httpie==3.2.4").
# shellcheck source=../scripts/syncopated-theme.sh
source "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/../scripts/syncopated-theme.sh" || exit 1
DEFAULT_FILE="$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/../files/uv-tools.txt"
SYSTEM_PYTHON=${SYNCOPATED_SYSTEM_PYTHON:-/usr/bin/python3}

# Optional extra flags passed to `uv tool install`.
UV_FLAGS=()

# Array that will hold the final list of Python apps to install
APPS=()

# ------------------------------------------------------------------------------
# Terminal Colors (disabled automatically when output is not a TTY)
# ------------------------------------------------------------------------------
# ------------------------------------------------------------------------------
# Helper Functions
# ------------------------------------------------------------------------------

log_info()  { info "$1"; }
log_ok()    { ok "$1"; }
log_warn()  { warn "$1"; }
log_error() { err "$1"; }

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

# Ensure the system Python version is installed via uv if not already managed by uv.
ensure_uv_python() {
    if [[ ! -x "$SYSTEM_PYTHON" ]]; then
        log_warn "System Python not found at $SYSTEM_PYTHON; skipping uv python install."
        return 0
    fi

    local version_output version
    version_output=$("$SYSTEM_PYTHON" --version 2>&1) || {
        log_warn "Could not read version from $SYSTEM_PYTHON; skipping uv python install."
        return 0
    }
    version=$(awk '{print $2}' <<<"$version_output")
    if [[ ! "$version" =~ ^[0-9]+(\.[0-9]+)*$ ]]; then
        log_warn "Unrecognized Python version '$version_output' from $SYSTEM_PYTHON; skipping uv python install."
        return 0
    fi

    # AlmaLinux 10 may ship a patch release absent from the installed uv catalog.
    if [[ $(detect_distro) == almalinux && $(os_field VERSION_ID) =~ ^10(\.|$) &&
          $version =~ ^([0-9]+\.[0-9]+)\.[0-9]+$ ]]; then
        version=${BASH_REMATCH[1]}
    fi

    if uv python find --managed-python "$version" >/dev/null 2>&1; then
        log_info "Python $version is already installed via uv."
        return 0
    fi

    log_info "Python $version not detected in uv; installing..."
    run_item "Python $version" uv python install "$version"
}

# Install a single Python CLI tool using `uv tool install`
install_app() {
    local app="$1"

    if (( ${#UV_FLAGS[@]} > 0 )); then
        run_item "$app" uv tool install "${UV_FLAGS[@]}" "$app"
    else
        run_item "$app" uv tool install "$app"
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

    if ! ensure_uv_python; then
        log_error "Failed to install Python via uv."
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
        if install_app "$app"; then
            installed+=("$app")
        else
            failed+=("$app")
        fi
    done

    log_ok "Installed (${#installed[@]}): ${installed[*]:-none}"

    if (( ${#failed[@]} > 0 )); then
        log_error "Failed (${#failed[@]}): ${failed[*]}"
        exit 1
    else
        log_info "All Python tools installed successfully."
    fi
}

main "$@"