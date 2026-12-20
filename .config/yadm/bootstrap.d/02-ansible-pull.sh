#!/usr/bin/env bash
# bootstrap: needs-sudo
# =============================================================================
# 02-ansible-pull.sh: converge the entire workstation via one ansible-pull run
# Executes local.yml directly via ansible-pull with privilege elevation
# (--ask-become-pass, i.e. -K) to converge the full workstation configuration.
#
# Hardware and subsystem capabilities (KVM, GPU, containers, desktop UI) are
# evaluated natively by local.yml pre-flight tasks.
#
# Desktop environment override: SYNCOPATED_DESKTOP_UI_ENVIRONMENT
# (leading SYNCOPATED_DESKTOP / detect_desktop).
# Optional tags override: SYNCOPATED_ANSIBLE_TAGS
# =============================================================================

set -uo pipefail

THEME_FILE="$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/../scripts/syncopated-theme.sh"
if [[ -f "$THEME_FILE" ]]; then
  # shellcheck source=/dev/null
  source "$THEME_FILE"
elif [[ -f "${HOME}/.config/yadm/scripts/syncopated-theme.sh" ]]; then
  # shellcheck source=/dev/null
  source "${HOME}/.config/yadm/scripts/syncopated-theme.sh"
fi

RUNNER_FILE="$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/../scripts/ansible-runner.sh"
if [[ -f "$RUNNER_FILE" ]]; then
  # shellcheck source=/dev/null
  source "$RUNNER_FILE"
elif [[ -f "${HOME}/.config/yadm/scripts/ansible-runner.sh" ]]; then
  # shellcheck source=/dev/null
  source "${HOME}/.config/yadm/scripts/ansible-runner.sh"
fi

: "${SYNCOPATED_STEP:=ansible-pull}"
: "${SYNCOPATED_TERMINAL:=kitty}"
export SYNCOPATED_TERMINAL

main() {
  # Honor an external firstboot marker. A normal pull may run again on
  # subsequent bootstraps. Only the pull itself requires sudo.
  local firstboot_marker="${SYNCOPATED_ANSIBLE_PULL_FIRSTBOOT_MARKER:-${HOME:-/home/$(id -un)}/.initial-firstboot}"
  local force="${SYNCOPATED_ANSIBLE_PULL_FORCE:-}"
  if [[ -z $force ]] || [[ $force != 1 && $force != yes && $force != true ]]; then
    if test -f "$firstboot_marker"; then
      info "firstboot ansible-pull already completed; skipping ($firstboot_marker exists; set SYNCOPATED_ANSIBLE_PULL_FORCE=1 to re-converge)"
      return "${RC_SKIPPED:-2}"
    fi
  fi

  # --- desktop environment --------------------------------------------------
  local default_de="none"
  local detected_env=${SYNCOPATED_DESKTOP:-$(detect_desktop)}
  case $detected_env in
    cosmic|gnome|sway) default_de="$detected_env" ;;
    *) default_de="none" ;;
  esac

  local desktop_env=""
  if [[ -n ${SYNCOPATED_DESKTOP_UI_ENVIRONMENT:-} ]]; then
    desktop_env="$SYNCOPATED_DESKTOP_UI_ENVIRONMENT"
  elif [[ $detected_env == "shell" || $detected_env == "none" ]]; then
    desktop_env="$detected_env"
  elif interactive; then
    desktop_env=$(choose_selected "Select desktop environment to configure" "$default_de" "cosmic" "gnome" "sway" "none") || desktop_env="$default_de"
  else
    desktop_env="$default_de"
  fi
  [[ -z $desktop_env ]] && desktop_env="$default_de"

  local extra_vars=""
  case $desktop_env in
    cosmic|gnome|sway)
      extra_vars="desktop_environment=$desktop_env"
      info "Converging workstation (desktop: $desktop_env)"
      ;;
    none|shell)
      info "Converging workstation (headless: $desktop_env)"
      ;;
    *)
      err "Unsupported desktop: $desktop_env"
      return "$RC_FAILED"
      ;;
  esac

  # Optional tag override via environment variable
  local tags_csv="${SYNCOPATED_ANSIBLE_TAGS:-}"

  # -K: single privileged pull (--ask-become-pass) for the whole convergence
  run_ansible_playbook "ansible-pull" 1 "$extra_vars" "$tags_csv"
}

main "$@"
