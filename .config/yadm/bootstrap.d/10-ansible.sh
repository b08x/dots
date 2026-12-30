#!/usr/bin/env bash
# bootstrap: needs-sudo
# =============================================================================
# 10-ansible.sh: converge the entire workstation via git clone + ansible-playbook
# The playbook repo is cloned into the cache checkout (existing checkouts are
# updated with git pull --ff-only by the runner), then executed locally with
# ansible-playbook -c local and privilege elevation via --ask-become-pass
# (-K), to converge the full workstation configuration.
#
# Hardware and subsystem capabilities (KVM, GPU, containers, desktop UI) are
# evaluated natively by playbooks/workstation.yml pre-flight tasks.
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

: "${SYNCOPATED_STEP:=ansible}"
: "${SYNCOPATED_TERMINAL:=kitty}"
export SYNCOPATED_TERMINAL

main() {
  # Honor an external firstboot marker. A normal run may converge again on
  # subsequent bootstraps. Only the playbook run itself requires sudo.
  # SYNCOPATED_ANSIBLE_PULL_FIRSTBOOT_MARKER / SYNCOPATED_ANSIBLE_PULL_FORCE
  # are deprecated aliases, still honored.
  local firstboot_marker="${SYNCOPATED_ANSIBLE_FIRSTBOOT_MARKER:-${SYNCOPATED_ANSIBLE_PULL_FIRSTBOOT_MARKER:-${HOME:-/home/$(id -un)}/.initial-firstboot}}"
  local force="${SYNCOPATED_ANSIBLE_FORCE:-${SYNCOPATED_ANSIBLE_PULL_FORCE:-}}"
  if [[ -z $force ]] || [[ $force != 1 && $force != yes && $force != true ]]; then
    if test -f "$firstboot_marker"; then
      info "firstboot convergence already completed; skipping ($firstboot_marker exists; set SYNCOPATED_ANSIBLE_FORCE=1 to re-converge)"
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

  # -K: single privileged playbook run (--ask-become-pass) for the whole convergence
  run_ansible_playbook "ansible" 1 "$extra_vars" "$tags_csv"
}

main "$@"
