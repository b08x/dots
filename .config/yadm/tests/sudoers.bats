#!/usr/bin/env bats

load helpers

setup() {
  make_env
  cp "$YADM_SRC/bootstrap.d/03-sudoers.sh" "$T/yadm/bootstrap.d/"
  stub sudo 'echo "sudo $*" >>"$T/calls"; cat >/dev/null; if [[ "$1" == visudo ]]; then exit "${VISUDO_RC:-0}"; fi; exit "${SUDO_RC:-0}"'
  stub dnf 'echo "dnf $*" >>"$T/calls"; exit "${DNF_RC:-0}"'
  stub visudo 'echo "visudo $*" >>"$T/calls"; exit "${VISUDO_RC:-0}"'
  export SUDO_USER=tester
}

teardown() { cleanup_env; }

@test "sudoers step installs polkit, validates the user rule, and deploys the user's polkit rule" {
  run bash "$T/yadm/bootstrap.d/03-sudoers.sh"
  [ "$status" -eq 0 ]
  grep -q 'sudo dnf install -y polkit' "$T/calls"
  grep -q 'sudo visudo -cf ' "$T/calls"
  grep -q 'sudo install -o root -g root -m 0440 ' "$T/calls"
  grep -q 'sudo install -o root -g root -m 0644 /dev/stdin /etc/polkit-1/rules.d/49-nopasswd_global.rules' "$T/calls"
}

@test "sudoers step fails when visudo rejects the generated rule" {
  export VISUDO_RC=1
  run bash "$T/yadm/bootstrap.d/03-sudoers.sh"
  [ "$status" -eq 1 ]
  [[ $output == *"Failed to configure the sudoers drop-in"* ]]
  ! grep -q '99-user' "$T/calls"
}

@test "sudoers step fails without a workstation user identity" {
  unset SUDO_USER USER
  run bash "$T/yadm/bootstrap.d/03-sudoers.sh"
  [ "$status" -eq 1 ]
  [[ $output == *"Could not determine the workstation user"* ]]
  [ ! -s "$T/calls" ]
}
