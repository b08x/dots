#!/usr/bin/env bash
# bootstrap: needs-sudo
# 40-cargo_crate_installer.sh [options] [manifest] uses the default list in files/ when omitted.

set -uo pipefail


# ------------------------------------------------------------------------------
# Configuration
# ------------------------------------------------------------------------------

# Default list of crates to install when no input file is provided.
# shellcheck source=../scripts/syncopated-theme.sh
source "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/../scripts/syncopated-theme.sh" || exit 1
# shellcheck source=../scripts/bootstrap-defaults.sh
source "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/../scripts/bootstrap-defaults.sh" || exit 1
# shellcheck source=../scripts/user-defaults.sh
source "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/../scripts/user-defaults.sh" || exit 1
export CARGO_BUILD_JOBS
DEFAULT_FILE="$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/../files/cargo-crates.txt"

# Optional extra flags passed to `cargo install`.
# `--locked` ensures Cargo uses the crate's published Cargo.lock for reproducible builds.
CARGO_FLAGS=("--locked")

# Optional extra flags passed to `cargo binstall`.
# `-y` skips interactive prompts; `--locked` is forwarded if it falls back to source builds.
BINSTALL_FLAGS=("-y" "--locked")

# Use cargo-binstall automatically when installed (can be overridden with --no-binstall)
USE_BINSTALL=true
BINSTALL_AVAILABLE=false

# Array that will hold the final list of crates to install
CRATES=()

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
Usage: $(basename "$0") [OPTIONS] [crates_file]

Options:
  --no-binstall    Force compiling from source using 'cargo install'
  -h, --help       Show this help message and exit

Arguments:
  crates_file      Optional path to a text file with one crate name per line.
                   Blank lines and '#' comments are ignored.
                   If omitted, the script installs $DEFAULT_FILE.
EOF
}

# Install cargo-binstall only when the command is missing.
install_cargo_binstall_if_missing() {
    if command -v cargo-binstall >/dev/null 2>&1; then
        log_info "cargo-binstall is already installed."
        return 0
    fi

    log_info "Installing cargo-binstall..."
    curl -L --proto '=https' --tlsv1.2 -sSf \
        "$BINSTALL_URL" | bash
}

# Install Cargo via dnf (Fedora 44).
install_cargo_dnf() {
    if ! command -v "$DNF" >/dev/null 2>&1; then
        log_error "Package manager '$DNF' not found."
        return 1
    fi
    run_item "cargo" sudo "$DNF" install -y cargo
}

# Install Cargo via rustup (AlmaLinux EL10).
install_cargo_rustup() {
    if ! command -v curl >/dev/null 2>&1; then
        log_error "curl is required to install Rust via rustup."
        return 1
    fi
    # shellcheck disable=SC2016
    if run_item "rustup" bash -c 'curl --proto "=https" --tlsv1.2 -sSf "$1" | sh -s -- -y' _ "$RUSTUP_URL"; then
        if [[ -f "$HOME/.cargo/env" ]]; then
            # shellcheck disable=SC1091
            source "$HOME/.cargo/env"
        fi
        if [[ ":$PATH:" != *":$HOME/.cargo/bin:"* ]]; then
            export PATH="$PATH:$HOME/.cargo/bin"
        fi
        return 0
    fi
    return 1
}

# Offer to install Cargo based on the detected distribution and version.
# Returns 0 if Cargo is installed and available, RC_SKIPPED if declined/unsupported,
# or 1 if installation failed.
offer_install_cargo() {
    local distro version_id method label choice
    distro=$(detect_distro)
    version_id=$(os_field VERSION_ID 2>/dev/null || true)

    if [[ "$distro" == "fedora" && "$version_id" == "44" ]]; then
        method="dnf"
        label="dnf (Fedora 44)"
    elif [[ "$distro" == "almalinux" && ( "$version_id" == "10" || "$version_id" == 10.* ) ]]; then
        method="rustup"
        label="rustup (AlmaLinux EL10)"
    else
        log_info "Install Rust and Cargo via https://rustup.rs/ and try again."
        return "$RC_SKIPPED"
    fi

    if ! interactive; then
        log_info "Non-interactive mode: skipping Cargo installation ($label)."
        return "$RC_SKIPPED"
    fi

    choice=$(choose "Cargo is not installed. Install Cargo via $label?" "Yes" "No") || return "$RC_SKIPPED"
    if [[ "$choice" != "Yes" ]]; then
        log_info "Skipping Cargo installation."
        return "$RC_SKIPPED"
    fi

    log_info "Installing Cargo via $label..."
    case "$method" in
        dnf)
            install_cargo_dnf || return 1
            ;;
        rustup)
            install_cargo_rustup || return 1
            ;;
    esac

    if ! command -v cargo >/dev/null 2>&1; then
        log_error "Cargo installation completed, but 'cargo' is still not in PATH."
        return 1
    fi

    log_ok "Cargo installed successfully."
    return 0
}

# Verify that Cargo is available in PATH and check for cargo-binstall
check_dependencies() {
    if ! command -v cargo >/dev/null 2>&1; then
        log_error "Cargo is not installed or not in your PATH."
        local rc=0
        offer_install_cargo || rc=$?
        if (( rc != 0 )); then
            exit "$rc"
        fi
    fi

    if [[ "$USE_BINSTALL" == true ]]; then
        install_cargo_binstall_if_missing || log_warn "Using cargo instead"

        if command -v cargo-binstall >/dev/null 2>&1; then
            BINSTALL_AVAILABLE=true
            log_info "cargo-binstall detected. Prebuilt binaries will be used when available."
        else
            BINSTALL_AVAILABLE=false
            log_warn "cargo-binstall not found. Falling back to 'cargo install' (compiling from source)."
            log_info "Tip: Run 'cargo install cargo-binstall' for much faster future installs."
        fi
    else
        BINSTALL_AVAILABLE=false
        log_info "cargo-binstall disabled (--no-binstall). Compiling crates from source."
    fi
}

# Install a single crate using cargo-binstall or cargo install
install_crate() {
    local crate="$1"

    if [[ "$BINSTALL_AVAILABLE" == true ]]; then
        run_item "$crate" cargo binstall "${BINSTALL_FLAGS[@]}" "$crate"
    else
        run_item "$crate" cargo install "${CARGO_FLAGS[@]}" "$crate"
    fi
}

# Load crate names from a file, stripping comments and surrounding whitespace
load_crates_from_file() {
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
            CRATES+=("$line")
        fi
    done < "$file"
}

# Print a final summary of succeeded and failed installations
print_summary() {
    local -a installed_list=("$@")
    # This helper is called directly from main with global arrays for Bash 3.2+ compatibility
    : "${installed_list[*]:-}"
}

# ------------------------------------------------------------------------------
# Main Execution
# ------------------------------------------------------------------------------

main() {
    local input_file=""

    # Parse CLI arguments
    for arg in "$@"; do
        case "$arg" in
            --no-binstall)
                USE_BINSTALL=false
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

    check_dependencies

    load_crates_from_file "${input_file:-$DEFAULT_FILE}"

    if (( ${#CRATES[@]} == 0 )); then
        log_warn "No crates to install. Exiting."
        exit 0
    fi

    log_info "Starting installation of ${#CRATES[@]} crate(s)..."
    echo

    local -a installed=()
    local -a failed=()
    local installed_count=0
    local failed_count=0

    # Iterate through each crate and install it
    for crate in "${CRATES[@]}"; do
        if install_crate "$crate"; then
            installed+=("$crate")
            ((installed_count += 1))
        else
            failed+=("$crate")
            ((failed_count += 1))
        fi
    done

    log_ok "Installed (${installed_count}): ${installed[*]:-none}"

    if (( failed_count > 0 )); then
        log_error "Failed (${failed_count}): ${failed[*]}"
        exit 1
    else
        log_info "All crates installed successfully."
    fi
}

main "$@"
