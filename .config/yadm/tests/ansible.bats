#!/usr/bin/env bats

load helpers

setup() {
  make_env
  cp "$YADM_SRC/scripts/ansible-runner.sh" "$T/yadm/scripts/"
  cp "$YADM_SRC/bootstrap.d/10-ansible.sh" "$T/yadm/bootstrap.d/"

  stub gum 'echo "gum $*" >>"$T/calls"
if [[ "$1" == "choose" ]]; then
  if [[ $3 == "Select Ansible branch" && -n ${TEST_BRANCH:-} ]]; then
    echo "$TEST_BRANCH"
    exit 0
  fi
  while [[ $# -gt 0 ]]; do
    if [[ "$1" == "--selected" ]]; then
      shift
      tr "," "\n" <<<"$1"
      break
    fi
    shift
  done
fi
exit 0'
  # git stub: logs the call; a successful `clone` creates the target checkout
  # (.git marker) so a second run takes the pull --ff-only path.
  stub git 'echo "git $*" >>"$T/calls"
if [[ "$*" == *ls-remote* ]]; then printf "aaa refs/heads/topic/test\nbbb refs/heads/development\n"; fi
if [[ "$*" == *--show-current* ]]; then echo development; fi
if [[ "$*" == *" switch "* ]]; then exit "${SWITCH_RC:-0}"; fi
last=""; for a in "$@"; do last=$a; done
for a in "$@"; do [[ $a == clone ]] && mkdir -p "$last/.git"; done
exit "${GIT_RC:-0}"'
  stub ansible-playbook 'echo "${ANSIBLE_STDOUT_CALLBACK:-unset}" >>"$T/cb"; echo "${ANSIBLE_INVENTORY_ENABLED:-unset}" >>"$T/inv_enabled"; echo "${ANSIBLE_LOG_PATH:-unset}" >>"$T/log_path"; echo "ansible-playbook $*" >>"$T/calls"; echo "ansible-playbook finished"; exit "${ANSIBLE_PLAYBOOK_RC:-0}"'
  stub sudo 'echo "sudo $*" >>"$T/calls"; if [[ "$*" == *"-n true"* ]]; then exit "${SUDO_N_RC:-0}"; fi; exit 0'

  # Sandbox the firstboot marker: the step checks it with a plain `test -f`
  # (the marker lives in the primary user's home, world readable, so the
  # check needs no sudo). The env override keeps the check inside make_env's
  # $T sandbox and away from the real $HOME.
  export SYNCOPATED_ANSIBLE_FIRSTBOOT_MARKER="$T/firstboot-marker"
  unset SYNCOPATED_ANSIBLE_TAGS
  unset SYNCOPATED_ANSIBLE_URL SYNCOPATED_ANSIBLE_PLAYBOOK SYNCOPATED_ANSIBLE_CHECKOUT SYNCOPATED_ANSIBLE_BRANCH SYNCOPATED_ANSIBLE_INVENTORY
  unset SYNCOPATED_ANSIBLE_PULL_URL SYNCOPATED_ANSIBLE_PULL_PLAYBOOK SYNCOPATED_ANSIBLE_PULL_CHECKOUT SYNCOPATED_ANSIBLE_PULL_BRANCH SYNCOPATED_ANSIBLE_PULL_INVENTORY
  unset SYNCOPATED_ANSIBLE_ASK_BECOME_PASS SYNCOPATED_GPU_DETECTED SYNCOPATED_KVM_DETECTED SYNCOPATED_DESKTOP
  unset SYNCOPATED_DESKTOP_UI_ENVIRONMENT SYNCOPATED_ANSIBLE_EXTRA_VARS SYNCOPATED_ANSIBLE_DESKTOP_EXTRA_VARS
  unset SYNCOPATED_ANSIBLE_FORCE SYNCOPATED_ANSIBLE_PULL_FORCE SYNCOPATED_ANSIBLE_PULL_FIRSTBOOT_MARKER
}

teardown() { cleanup_env; }

run_pull() { run bash "$T/yadm/bootstrap.d/10-ansible.sh" </dev/null; }

# default cache checkout inside the make_env sandbox
co() { printf '%s/syncopated/ansible' "${XDG_CACHE_HOME:-$HOME/.cache}"; }
host() { printf '%s' "${HOSTNAME:-$(hostname 2>/dev/null || uname -n)}"; }

# --- Shared ansible-runner tests ---

@test "ansible-runner clones the repo and runs ansible-playbook -c local with default arguments" {
  run bash -c 'source "$1"; run_ansible_tags "test" "common,tools" 0' _ "$T/yadm/scripts/ansible-runner.sh"
  [ "$status" -eq 0 ]
  grep -Fq "git clone --branch development -- https://gitlab.com/syncopatedX/workstation.git $(co)" "$T/calls"
  grep -Fq "ansible-playbook -c local -i $(host), --tags common,tools playbooks/workstation.yml" "$T/calls"
}

@test "ansible-runner exports callback, inventory enabled, and step-specific log path" {
  run bash -c 'source "$1"; run_ansible_tags "mystep" "common" 0' _ "$T/yadm/scripts/ansible-runner.sh"
  [ "$status" -eq 0 ]
  [ "$(cat "$T/cb")" = "default" ]
  grep -q "host_list" "$T/inv_enabled"
  grep -q "ansible-mystep.log" "$T/log_path"
}

@test "ansible-runner supports URL, branch, playbook, and inventory overrides" {
  export SYNCOPATED_ANSIBLE_URL="https://example.com/custom.git"
  export SYNCOPATED_ANSIBLE_BRANCH="feature-x"
  export SYNCOPATED_ANSIBLE_PLAYBOOK="site.yml"
  export SYNCOPATED_ANSIBLE_INVENTORY="customhost"
  run bash -c 'source "$1"; run_ansible_tags "custom" "all" 0' _ "$T/yadm/scripts/ansible-runner.sh"
  [ "$status" -eq 0 ]
  grep -Fq "git clone --branch feature-x -- https://example.com/custom.git $(co)" "$T/calls"
  grep -Fq "ansible-playbook -c local -i customhost, --tags all site.yml" "$T/calls"
}

@test "ansible-runner honors deprecated SYNCOPATED_ANSIBLE_PULL_* aliases" {
  export SYNCOPATED_ANSIBLE_PULL_URL="https://example.com/legacy.git"
  export SYNCOPATED_ANSIBLE_PULL_BRANCH="legacy-branch"
  export SYNCOPATED_ANSIBLE_PULL_PLAYBOOK="legacy.yml"
  export SYNCOPATED_ANSIBLE_PULL_INVENTORY="legacyhost"
  run bash -c 'source "$1"; run_ansible_tags "legacy" "all" 0' _ "$T/yadm/scripts/ansible-runner.sh"
  [ "$status" -eq 0 ]
  grep -Fq "git clone --branch legacy-branch -- https://example.com/legacy.git $(co)" "$T/calls"
  grep -Fq "ansible-playbook -c local -i legacyhost, --tags all legacy.yml" "$T/calls"
}

@test "ansible-runner new-name overrides win over deprecated aliases" {
  export SYNCOPATED_ANSIBLE_PULL_URL="https://example.com/legacy.git"
  export SYNCOPATED_ANSIBLE_URL="https://example.com/new.git"
  run bash -c 'source "$1"; run_ansible_tags "test" "common" 0' _ "$T/yadm/scripts/ansible-runner.sh"
  [ "$status" -eq 0 ]
  grep -Fq "git clone --branch development -- https://example.com/new.git $(co)" "$T/calls"
  ! grep -Fq "legacy.git" "$T/calls"
}

@test "ansible-runner updates an existing checkout with git pull --ff-only instead of cloning" {
  run bash -c 'source "$1"; run_ansible_tags "t" "common" 0; run_ansible_tags "t" "common" 0' _ "$T/yadm/scripts/ansible-runner.sh"
  [ "$status" -eq 0 ]
  [ "$(grep -c '^git clone ' "$T/calls")" -eq 1 ]
  grep -Fq "git -C $(co) pull --ff-only" "$T/calls"
  [ "$(grep -c '^ansible-playbook ' "$T/calls")" -eq 2 ]
}

@test "ansible-runner fails when git pull --ff-only fails on an existing checkout" {
  mkdir -p "$(co)/.git"
  export GIT_RC=1
  run bash -c 'source "$1"; run_ansible_tags "t" "common" 0' _ "$T/yadm/scripts/ansible-runner.sh"
  [ "$status" -eq 1 ]
  [[ $output == *"git pull --ff-only failed"* ]]
  ! grep -q '^ansible-playbook ' "$T/calls"
}

@test "ansible-runner fails when git clone fails" {
  export GIT_RC=1
  run bash -c 'source "$1"; run_ansible_tags "t" "common" 0' _ "$T/yadm/scripts/ansible-runner.sh"
  [ "$status" -eq 1 ]
  [[ $output == *"git clone failed"* ]]
  ! grep -q '^ansible-playbook ' "$T/calls"
}

@test "ansible-runner fails when the checkout path exists but is not a git checkout" {
  mkdir -p "$(co)"
  run bash -c 'source "$1"; run_ansible_tags "t" "common" 0' _ "$T/yadm/scripts/ansible-runner.sh"
  [ "$status" -eq 1 ]
  [[ $output == *"not a git checkout"* ]]
  ! grep -q '^git ' "$T/calls"
  ! grep -q '^ansible-playbook ' "$T/calls"
}

@test "ansible-runner skips execution when tags_csv is empty" {
  run bash -c 'source "$1"; run_ansible_tags "empty" "" 0' _ "$T/yadm/scripts/ansible-runner.sh"
  [ "$status" -eq 0 ]
  [[ $output == *"no tags selected; skipping execution"* ]]
  ! grep -q "ansible-playbook" "$T/calls"
}

@test "ansible-runner skips when playbook URL is empty" {
  export SYNCOPATED_ANSIBLE_URL=""
  run bash -c 'source "$1"; run_ansible_tags "test" "common" 0' _ "$T/yadm/scripts/ansible-runner.sh"
  [ "$status" -eq 2 ]
  [[ $output == *"no playbook URL configured"* ]]
  ! grep -q "^git " "$T/calls"
  ! grep -q "ansible-playbook" "$T/calls"
}

@test "ansible-runner skips when the deprecated URL alias is empty" {
  export SYNCOPATED_ANSIBLE_PULL_URL=""
  run bash -c 'source "$1"; run_ansible_tags "test" "common" 0' _ "$T/yadm/scripts/ansible-runner.sh"
  [ "$status" -eq 2 ]
  [[ $output == *"no playbook URL configured"* ]]
}

@test "ansible-runner skips when ansible-playbook is missing" {
  rm "$T/bin/ansible-playbook"
  run bash -c 'source "$1"; run_ansible_tags "test" "common" 0' _ "$T/yadm/scripts/ansible-runner.sh"
  [ "$status" -eq 2 ]
  [[ $output == *"ansible-playbook is not installed"* ]]
}

@test "ansible-runner skips when git is missing" {
  rm "$T/bin/git"
  run bash -c 'source "$1"; run_ansible_tags "test" "common" 0' _ "$T/yadm/scripts/ansible-runner.sh"
  [ "$status" -eq 2 ]
  [[ $output == *"git is not installed"* ]]
}

@test "ansible-runner fails when ansible-playbook exits non-zero" {
  export ANSIBLE_PLAYBOOK_RC=1
  run bash -c 'source "$1"; run_ansible_tags "test" "common" 0' _ "$T/yadm/scripts/ansible-runner.sh"
  [ "$status" -eq 1 ]
  [[ $output == *"ansible-playbook failed for test"* ]]
}

@test "ansible-runner passes --ask-become-pass when needs_sudo=1" {
  export SUDO_N_RC=1
  run bash -c 'source "$1"; run_ansible_tags "priv" "system" 1' _ "$T/yadm/scripts/ansible-runner.sh"
  [ "$status" -eq 0 ]
  grep -Fq "ansible-playbook -c local -i $(host), --ask-become-pass --tags system playbooks/workstation.yml" "$T/calls"
}

@test "ansible-runner passes --ask-become-pass when needs_sudo=1 even if sudo -n true succeeds" {
  export SUDO_N_RC=0
  run bash -c 'source "$1"; run_ansible_tags "priv" "system" 1' _ "$T/yadm/scripts/ansible-runner.sh"
  [ "$status" -eq 0 ]
  grep -q -- "--ask-become-pass" "$T/calls"
}

@test "ansible-runner respects SYNCOPATED_ANSIBLE_ASK_BECOME_PASS=no override" {
  export SYNCOPATED_ANSIBLE_ASK_BECOME_PASS=no
  run bash -c 'source "$1"; run_ansible_tags "priv" "system" 1' _ "$T/yadm/scripts/ansible-runner.sh"
  [ "$status" -eq 0 ]
  ! grep -q -- "--ask-become-pass" "$T/calls"
}

@test "ansible-runner does NOT pass --ask-become-pass when needs_sudo=0" {
  export SUDO_N_RC=1 SYNCOPATED_FORCE_INTERACTIVE=1
  run bash -c 'source "$1"; run_ansible_tags "user" "user" 0' _ "$T/yadm/scripts/ansible-runner.sh"
  [ "$status" -eq 0 ]
  ! grep -q -- "--ask-become-pass" "$T/calls"
}

@test "detect_terminal_emulator prioritizes ptyxis over kitty and foot" {
  stub ptyxis 'true'
  stub kitty 'true'
  stub foot 'true'
  run bash -c 'source "$1"; detect_terminal_emulator' _ "$T/yadm/scripts/ansible-runner.sh"
  [ "$status" -eq 0 ]
  [ "$output" = "ptyxis" ]
}

@test "detect_terminal_emulator falls back down priority list" {
  stub foot 'true'
  run bash -c 'source "$1"; detect_terminal_emulator' _ "$T/yadm/scripts/ansible-runner.sh"
  [ "$status" -eq 0 ]
  [ "$output" = "foot" ]
}

@test "detect_terminal_emulator respects SYNCOPATED_TERMINAL override" {
  stub myterm 'true'
  SYNCOPATED_TERMINAL="myterm" run bash -c 'source "$1"; detect_terminal_emulator' _ "$T/yadm/scripts/ansible-runner.sh"
  [ "$status" -eq 0 ]
  [ "$output" = "myterm" ]
}

@test "ansible-runner runs in separate terminal window when display and emulator present" {
  stub ptyxis 'echo "ptyxis $*" >>"$T/calls"; shift 4; "$@"'
  WAYLAND_DISPLAY="wayland-0" run bash -c 'source "$1"; run_ansible_tags "termtest" "common" 0' _ "$T/yadm/scripts/ansible-runner.sh"
  [ "$status" -eq 0 ]
  grep -Fq "ptyxis -s --title Ansible Playbook - termtest -- bash " "$T/calls"
  grep -Fq "ansible-playbook -c local -i $(host), --tags common playbooks/workstation.yml" "$T/calls"
}

@test "ansible-runner creates session log and forwards to systemd-cat inside terminal" {
  stub ptyxis 'echo "ptyxis $*" >>"$T/calls"; shift 4; "$@"'
  stub systemd-cat 'echo "systemd-cat $*" >>"$T/calls"; cat >>"$T/systemd_cat_in"; exit 0'
  WAYLAND_DISPLAY="wayland-0" run bash -c 'source "$1"; run_ansible_tags "logtest" "common" 0' _ "$T/yadm/scripts/ansible-runner.sh"
  [ "$status" -eq 0 ]
  [ -f "$HOME/.cache/syncopated/ansible-logtest-session.log" ]
  grep -q "ansible-playbook finished" "$HOME/.cache/syncopated/ansible-logtest-session.log"
  grep -q "systemd-cat -t yadm-bootstrap -p info" "$T/calls"
}

@test "ansible-runner falls back inline when headless" {
  stub ptyxis 'echo "ptyxis $*" >>"$T/calls"'
  unset WAYLAND_DISPLAY DISPLAY
  run bash -c 'source "$1"; run_ansible_tags "inlinetest" "common" 0' _ "$T/yadm/scripts/ansible-runner.sh"
  [ "$status" -eq 0 ]
  ! grep -q "ptyxis" "$T/calls"
  grep -Fq "git clone --branch development -- https://gitlab.com/syncopatedX/workstation.git $(co)" "$T/calls"
  grep -Fq "ansible-playbook -c local -i $(host), --tags common playbooks/workstation.yml" "$T/calls"
}

@test "ansible-runner passes --extra-vars when extra_vars is provided" {
  run bash -c 'source "$1"; run_ansible_tags "test" "common" 0 "desktop_environment=gnome"' _ "$T/yadm/scripts/ansible-runner.sh"
  [ "$status" -eq 0 ]
  grep -Fq -- "--extra-vars desktop_environment=gnome --tags common playbooks/workstation.yml" "$T/calls"
}

@test "ansible-runner respects SYNCOPATED_ANSIBLE_EXTRA_VARS override" {
  export SYNCOPATED_ANSIBLE_EXTRA_VARS="custom_var=1"
  run bash -c 'source "$1"; run_ansible_tags "test" "common" 0' _ "$T/yadm/scripts/ansible-runner.sh"
  [ "$status" -eq 0 ]
  grep -Fq -- "--extra-vars custom_var=1 --tags common playbooks/workstation.yml" "$T/calls"
}

@test "ansible-runner run_ansible_playbook executes full playbook without tags by default" {
  run bash -c 'source "$1"; run_ansible_playbook "test" 0' _ "$T/yadm/scripts/ansible-runner.sh"
  [ "$status" -eq 0 ]
  grep -Fq "ansible-playbook -c local -i $(host), playbooks/workstation.yml" "$T/calls"
  ! grep -q -- "--tags" "$T/calls"
}

@test "ansible-runner run_ansible_playbook includes tags when specified" {
  run bash -c 'source "$1"; run_ansible_playbook "test" 0 "" "common,tools"' _ "$T/yadm/scripts/ansible-runner.sh"
  [ "$status" -eq 0 ]
  grep -Fq -- "--tags common,tools playbooks/workstation.yml" "$T/calls"
}

# --- 10-ansible consolidated step tests ---

@test "10-ansible clones once and runs the full workstation convergence as a single -K playbook without tags" {
  export SYNCOPATED_GPU_DETECTED=1 SYNCOPATED_KVM_DETECTED=1 SYNCOPATED_DESKTOP=gnome
  run_pull
  [ "$status" -eq 0 ]
  grep -q -- "--ask-become-pass" "$T/calls"
  grep -Fq -- "--extra-vars desktop_environment=gnome playbooks/workstation.yml" "$T/calls"
  grep -q "playbooks/workstation.yml" "$T/calls"
  ! grep -q -- "--tags" "$T/calls"
  [ "$(grep -c '^ansible-playbook ' "$T/calls")" -eq 1 ]
  [ "$(grep -c '^git clone ' "$T/calls")" -eq 1 ]
  grep -Fq "ansible-playbook -c local -i $(host), --ask-become-pass --extra-vars desktop_environment=gnome playbooks/workstation.yml" "$T/calls"
}

@test "10-ansible runs full playbook without tag selection regardless of hardware flags" {
  export SYNCOPATED_GPU_DETECTED=0 SYNCOPATED_KVM_DETECTED=0 SYNCOPATED_DESKTOP=gnome
  run_pull
  [ "$status" -eq 0 ]
  grep -q "playbooks/workstation.yml" "$T/calls"
  ! grep -q -- "--tags" "$T/calls"
}

@test "10-ansible omits extra vars on a headless host" {
  export SYNCOPATED_GPU_DETECTED=1 SYNCOPATED_KVM_DETECTED=1 SYNCOPATED_DESKTOP=shell
  run_pull
  [ "$status" -eq 0 ]
  grep -q "playbooks/workstation.yml" "$T/calls"
  ! grep -q -- "--extra-vars" "$T/calls"
  ! grep -q -- "--tags" "$T/calls"
  [[ $output == *"headless"* ]]
}

@test "10-ansible respects SYNCOPATED_ANSIBLE_TAGS override" {
  export SYNCOPATED_ANSIBLE_TAGS="common,networking"
  run_pull
  [ "$status" -eq 0 ]
  grep -Fq -- "--tags common,networking playbooks/workstation.yml" "$T/calls"
}

@test "10-ansible passes desktop_environment from SYNCOPATED_DESKTOP_UI_ENVIRONMENT" {
  export SYNCOPATED_GPU_DETECTED=1 SYNCOPATED_KVM_DETECTED=1 SYNCOPATED_DESKTOP=gnome
  export SYNCOPATED_DESKTOP_UI_ENVIRONMENT=cosmic
  run_pull
  [ "$status" -eq 0 ]
  grep -Fq -- "--extra-vars desktop_environment=cosmic" "$T/calls"
  grep -q "playbooks/workstation.yml" "$T/calls"
  ! grep -q -- "--tags" "$T/calls"
}

@test "10-ansible prompts for desktop environment but not tags when interactive" {
  export SYNCOPATED_FORCE_INTERACTIVE=1 SYNCOPATED_GPU_DETECTED=1 SYNCOPATED_KVM_DETECTED=1 SYNCOPATED_DESKTOP=gnome
  run_pull
  [ "$status" -eq 0 ]
  grep -q "gum choose --header Select desktop environment to configure --selected gnome -- cosmic gnome sway none" "$T/calls"
  ! grep -q "Select Ansible tags" "$T/calls"
  ! grep -q -- "--tags" "$T/calls"
  grep -q -- "--ask-become-pass" "$T/calls"
}

@test "10-ansible respects SYNCOPATED_ANSIBLE_ASK_BECOME_PASS=no override" {
  export SYNCOPATED_ANSIBLE_ASK_BECOME_PASS=no
  export SYNCOPATED_GPU_DETECTED=1 SYNCOPATED_KVM_DETECTED=1 SYNCOPATED_DESKTOP=gnome
  run_pull
  [ "$status" -eq 0 ]
  ! grep -q -- "--ask-become-pass" "$T/calls"
  ! grep -q -- "--tags" "$T/calls"
  grep -q "playbooks/workstation.yml" "$T/calls"
}

@test "10-ansible fails when the playbook exits non-zero" {
  export ANSIBLE_PLAYBOOK_RC=1 SYNCOPATED_GPU_DETECTED=1 SYNCOPATED_KVM_DETECTED=1 SYNCOPATED_DESKTOP=gnome
  run_pull
  [ "$status" -eq 1 ]
  [[ $output == *"ansible-playbook failed for ansible"* ]]
}

@test "10-ansible defaults to kitty terminal with session logging when display is present" {
  stub kitty 'echo "kitty $*" >>"$T/calls"; shift 2; "$@"'
  WAYLAND_DISPLAY="wayland-0" SYNCOPATED_GPU_DETECTED=1 SYNCOPATED_KVM_DETECTED=1 SYNCOPATED_DESKTOP=gnome run_pull
  [ "$status" -eq 0 ]
  grep -Fq "kitty --title Ansible Playbook - ansible bash " "$T/calls"
  grep -Fq "ansible-playbook -c local -i $(host), --ask-become-pass --extra-vars desktop_environment=gnome playbooks/workstation.yml" "$T/calls"
  [ -f "$HOME/.cache/syncopated/ansible-ansible-session.log" ]
  grep -q "ansible-playbook finished" "$HOME/.cache/syncopated/ansible-ansible-session.log"
}

@test "10-ansible respects SYNCOPATED_TERMINAL override" {
  stub foot 'echo "foot $*" >>"$T/calls"; shift 2; "$@"'
  stub kitty 'echo "kitty $*" >>"$T/calls"; shift 2; "$@"'
  SYNCOPATED_TERMINAL=foot WAYLAND_DISPLAY="wayland-0" SYNCOPATED_GPU_DETECTED=1 SYNCOPATED_KVM_DETECTED=1 SYNCOPATED_DESKTOP=gnome run_pull
  [ "$status" -eq 0 ]
  grep -Fq "foot -T Ansible Playbook - ansible bash " "$T/calls"
  ! grep -q "^kitty" "$T/calls"
}

# --- firstboot marker: conditional convergence (parity hinge) ---

@test "10-ansible checks the firstboot marker before desktop and tag computation, with no sudo" {
  # With the marker present, an INTERACTIVE run must skip before any gum
  # prompt (desktop/tag menus) fires and before any git/ansible-playbook
  # call, so the calls log holds no gum line and no sudo line at all.
  touch "$SYNCOPATED_ANSIBLE_FIRSTBOOT_MARKER"
  export SYNCOPATED_FORCE_INTERACTIVE=1
  export SYNCOPATED_GPU_DETECTED=1 SYNCOPATED_KVM_DETECTED=1 SYNCOPATED_DESKTOP=gnome
  run_pull
  [ "$status" -eq 2 ]
  [[ $output == *"already completed; skipping"* ]]
  ! grep -q "^gum " "$T/calls"
  ! grep -q "^sudo " "$T/calls"
  ! grep -q "^ansible-playbook " "$T/calls"
  ! grep -q "^git " "$T/calls"
}

@test "10-ansible skips with RC_SKIPPED when the firstboot marker exists" {
  touch "$SYNCOPATED_ANSIBLE_FIRSTBOOT_MARKER"
  export SYNCOPATED_GPU_DETECTED=1 SYNCOPATED_KVM_DETECTED=1 SYNCOPATED_DESKTOP=gnome
  run_pull
  [ "$status" -eq 2 ]
  [[ $output == *"already completed; skipping"* ]]
  [[ $output == *"$SYNCOPATED_ANSIBLE_FIRSTBOOT_MARKER exists"* ]]
  ! grep -q "^ansible-playbook " "$T/calls"
}

@test "10-ansible honors the deprecated SYNCOPATED_ANSIBLE_PULL_FIRSTBOOT_MARKER alias" {
  unset SYNCOPATED_ANSIBLE_FIRSTBOOT_MARKER
  export SYNCOPATED_ANSIBLE_PULL_FIRSTBOOT_MARKER="$T/legacy-firstboot-marker"
  touch "$T/legacy-firstboot-marker"
  export SYNCOPATED_GPU_DETECTED=1 SYNCOPATED_KVM_DETECTED=1 SYNCOPATED_DESKTOP=gnome
  run_pull
  [ "$status" -eq 2 ]
  [[ $output == *"$T/legacy-firstboot-marker exists"* ]]
  ! grep -q "^ansible-playbook " "$T/calls"
}

@test "10-ansible runs the playbook when the firstboot marker is absent" {
  export SYNCOPATED_GPU_DETECTED=1 SYNCOPATED_KVM_DETECTED=1 SYNCOPATED_DESKTOP=gnome
  run_pull
  [ "$status" -eq 0 ]
  grep -Fq "ansible-playbook -c local -i $(host), --ask-become-pass" "$T/calls"
  # The check itself was plain (no sudo call for the marker) and the step
  # still never wrote the marker.
  ! grep -q "sudo test" "$T/calls"
  [ ! -e "$SYNCOPATED_ANSIBLE_FIRSTBOOT_MARKER" ]
}

@test "SYNCOPATED_ANSIBLE_FORCE=1 re-converges despite the marker" {
  touch "$SYNCOPATED_ANSIBLE_FIRSTBOOT_MARKER"
  export SYNCOPATED_ANSIBLE_FORCE=1
  export SYNCOPATED_GPU_DETECTED=1 SYNCOPATED_KVM_DETECTED=1 SYNCOPATED_DESKTOP=gnome
  run_pull
  [ "$status" -eq 0 ]
  grep -q -- "--ask-become-pass" "$T/calls"
  [[ $output != *"already completed; skipping"* ]]
}

@test "deprecated SYNCOPATED_ANSIBLE_PULL_FORCE=1 re-converges despite the marker" {
  touch "$SYNCOPATED_ANSIBLE_FIRSTBOOT_MARKER"
  export SYNCOPATED_ANSIBLE_PULL_FORCE=1
  export SYNCOPATED_GPU_DETECTED=1 SYNCOPATED_KVM_DETECTED=1 SYNCOPATED_DESKTOP=gnome
  run_pull
  [ "$status" -eq 0 ]
  grep -q -- "--ask-become-pass" "$T/calls"
  [[ $output != *"already completed; skipping"* ]]
}

@test "10-ansible honors a custom SYNCOPATED_ANSIBLE_FIRSTBOOT_MARKER path" {
  export SYNCOPATED_ANSIBLE_FIRSTBOOT_MARKER="$T/other-firstboot-marker"
  touch "$T/other-firstboot-marker"
  export SYNCOPATED_GPU_DETECTED=1 SYNCOPATED_KVM_DETECTED=1 SYNCOPATED_DESKTOP=gnome
  run_pull
  [ "$status" -eq 2 ]
  [[ $output == *"$T/other-firstboot-marker exists"* ]]
  ! grep -q "^ansible-playbook " "$T/calls"
}

@test "10-ansible never writes the firstboot marker itself" {
  export SYNCOPATED_GPU_DETECTED=1 SYNCOPATED_KVM_DETECTED=1 SYNCOPATED_DESKTOP=gnome
  run_pull
  [ "$status" -eq 0 ]
  [ ! -e "$SYNCOPATED_ANSIBLE_FIRSTBOOT_MARKER" ]
}

@test "rejects invalid desktop overrides before starting the playbook" {
  export SYNCOPATED_DESKTOP_UI_ENVIRONMENT='sway other=value'
  run_pull
  [ "$status" -eq 1 ]
  [[ $output == *"Unsupported desktop"* ]]
  ! grep -q '^ansible-playbook ' "$T/calls"
  ! grep -q '^git ' "$T/calls"
}

@test "interactive branch selection applies to clone and cached checkout" {
  export SYNCOPATED_FORCE_INTERACTIVE=1 TEST_BRANCH=topic/test
  run_pull
  [ "$status" -eq 0 ]
  grep -Fq 'Select Ansible branch --selected development -- development topic/test' "$T/calls"
  grep -Fq 'git clone --branch topic/test ' "$T/calls"
  run_pull
  [ "$status" -eq 0 ]
  grep -Fq "git -C $(co) switch -- topic/test" "$T/calls"
  grep -Fq "git -C $(co) pull --ff-only origin topic/test" "$T/calls"
}

@test "explicit branch bypasses prompt and failed switch prevents convergence" {
  mkdir -p "$(co)/.git"
  export SYNCOPATED_FORCE_INTERACTIVE=1 SYNCOPATED_ANSIBLE_BRANCH=topic/test SWITCH_RC=1
  run_pull
  [ "$status" -eq 1 ]
  ! grep -q 'Select Ansible branch' "$T/calls"
  grep -Fq 'switch -- topic/test' "$T/calls"
  ! grep -q '^ansible-playbook ' "$T/calls"
}
