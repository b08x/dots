#!/usr/bin/env bash
# bootstrap: needs-sudo
# Configure passwordless sudo and the workstation polkit rule.

set -uo pipefail

YADM_CONFIG_DIR=$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/..
# shellcheck source=../scripts/syncopated-theme.sh
source "$YADM_CONFIG_DIR/scripts/syncopated-theme.sh"
# shellcheck source=scripts/bootstrap-defaults.sh
source "$YADM_CONFIG_DIR/scripts/bootstrap-defaults.sh" || exit 1

: "${SYNCOPATED_STEP:=sudoers}"

main() {
  local user_name="${SUDO_USER:-${USER:-}}"
  local user_group="${SYNCOPATED_USER_GROUP:-${SUDO_USER:-${USER:-}}}"
  local sudoers_tmp

  if [[ -z $user_name || $user_name == root ]]; then
    err "Could not determine the workstation user for sudoers configuration"
    return "${RC_FAILED:-1}"
  fi

  if ! sudo "$DNF" install -y "$POLKIT_PACKAGE"; then
    err "Failed to install polkit"
    return "${RC_FAILED:-1}"
  fi

  if ! sudo install -d -m 0750 /etc/sudoers.d; then
    err "Failed to create /etc/sudoers.d"
    return "${RC_FAILED:-1}"
  fi

  sudoers_tmp=$(mktemp) || return "${RC_FAILED:-1}"
  if ! printf '%s ALL=(ALL:ALL) NOPASSWD: ALL\n' "$user_name" >"$sudoers_tmp" ||
    ! sudo visudo -cf "$sudoers_tmp" ||
    ! sudo install -o root -g root -m 0440 "$sudoers_tmp" /etc/sudoers.d/99-user; then
    rm -f "$sudoers_tmp"
    err "Failed to configure the sudoers drop-in"
    return "${RC_FAILED:-1}"
  fi
  rm -f "$sudoers_tmp"

  if ! sudo install -d -m 0755 /etc/polkit-1/rules.d ||
    ! sudo install -o root -g root -m 0644 /dev/stdin /etc/polkit-1/rules.d/49-nopasswd_global.rules <<RULE
/* Allow members of the workstation user's group to execute actions */
polkit.addRule(function(action, subject) {
	if (subject.isInGroup("${user_group}")) {
		return polkit.Result.YES;
	}
});
RULE
  then
    err "Failed to install the polkit rule"
    return "${RC_FAILED:-1}"
  fi

  ok "Configured sudoers and polkit for $user_name"
  return "${RC_OK:-0}"
}

main "$@"
