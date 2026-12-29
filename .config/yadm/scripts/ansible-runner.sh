#!/usr/bin/env bash
# shellcheck disable=SC2034  # Environment variables and return codes used across sub-steps
# =============================================================================
# ansible-runner.sh: Shared Ansible execution library for Syncopated bootstrap.
# Source this script; it provides run_ansible_playbook / run_ansible_tags for
# the bootstrap steps.
#
# Convergence model (replaces ansible-pull): the playbook repo is cloned into
# the cache checkout with git, an existing checkout is updated with
# `git pull --ff-only`, and the playbook is then executed with
# `ansible-playbook -c local` (the -c local is mandatory: the inventory names
# this host, and SSH-to-self does not work on a fresh install). The clone
# runs as the invoking user; privilege elevation happens inside the playbook
# via --ask-become-pass (-K).
#
# SYNCOPATED_ANSIBLE_PULL_* variable names are deprecated aliases of the
# SYNCOPATED_ANSIBLE_* names and are still honored.
# =============================================================================

[[ -n ${SYNCOPATED_ANSIBLE_RUNNER_LOADED:-} ]] && return 0
SYNCOPATED_ANSIBLE_RUNNER_LOADED=1

SCRIPT_DIR="$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")"
if [[ -z ${SYNCOPATED_THEME_LOADED:-} ]]; then
  if [[ -f "$SCRIPT_DIR/syncopated-theme.sh" ]]; then
    # shellcheck source=/dev/null
    source "$SCRIPT_DIR/syncopated-theme.sh"
  elif [[ -f "${HOME}/.config/yadm/scripts/syncopated-theme.sh" ]]; then
    # shellcheck source=/dev/null
    source "${HOME}/.config/yadm/scripts/syncopated-theme.sh"
  else
    info() { echo "➜ $*"; }
    ok() { echo "✓ $*"; }
    warn() { echo "! $*" >&2; }
    err() { echo "✗ $*" >&2; }
    have_gum() { command -v gum >/dev/null 2>&1; }
    have_systemd_cat() { command -v systemd-cat >/dev/null 2>&1; }
    interactive() { [[ -n ${SYNCOPATED_FORCE_INTERACTIVE:-} ]] || [[ -t 0 && -t 1 ]]; }
    RC_OK=0
    RC_FAILED=1
    RC_SKIPPED=2
  fi
fi

# Default configuration parameters (can be overridden via environment variables)
# shellcheck source=ansible-defaults.sh
source "$SCRIPT_DIR/ansible-defaults.sh" || return 1
LOCAL_HOSTNAME=${HOSTNAME:-$(hostname 2>/dev/null || uname -n)}
INVENTORY=${SYNCOPATED_ANSIBLE_INVENTORY:-${SYNCOPATED_ANSIBLE_PULL_INVENTORY:-"${LOCAL_HOSTNAME},"}}

# detect_terminal_emulator : identify installed graphical terminal emulator in priority order.
detect_terminal_emulator() {
  if [[ -n ${SYNCOPATED_TERMINAL:-} ]] && command -v "$SYNCOPATED_TERMINAL" >/dev/null 2>&1; then
    printf '%s\n' "$SYNCOPATED_TERMINAL"
    return 0
  fi

  local term
  for term in ptyxis kitty foot gnome-terminal xterm; do
    if command -v "$term" >/dev/null 2>&1; then
      printf '%s\n' "$term"
      return 0
    fi
  done
  return 1
}

# launch_terminal TERM TITLE SCRIPT_PATH : execute script inside specified emulator.
launch_terminal() {
  local term=$1
  local title=$2
  local script_path=$3

  case "$term" in
    ptyxis)
      ptyxis -s --title "$title" -- bash "$script_path"
      ;;
    kitty)
      kitty --title "$title" bash "$script_path"
      ;;
    foot)
      foot -T "$title" bash "$script_path"
      ;;
    gnome-terminal)
      gnome-terminal --wait --title="$title" -- bash "$script_path"
      ;;
    xterm)
      xterm -title "$title" -e bash "$script_path"
      ;;
    *)
      "$term" bash "$script_path"
      ;;
  esac
}

# run_in_terminal TERM STEP_NAME CMD_ARGS... : wrapper running ansible-playbook in new window.
# The wrapper cd's into the playbook checkout (SYNCOPATED_ANSIBLE_RUN_CHECKOUT)
# so relative roles/collections/ansible.cfg in the repo resolve.
run_in_terminal() {
  local term=$1
  local step_name=$2
  shift 2
  local -a cmd_args=("$@")

  local wrapper_script status_file
  local TMPDIR=${BOOT_RUN:-${TMPDIR:-/tmp}}
  export TMPDIR
  wrapper_script=$(mktemp -t "ansible-${step_name}-run-XXXXXX.sh")
  status_file=$(mktemp -t "ansible-${step_name}-status-XXXXXX.txt")

  local log_dir="${XDG_CACHE_HOME:-$HOME/.cache}/syncopated"
  local session_log="${SYNCOPATED_ANSIBLE_SESSION_LOG:-${log_dir}/ansible-${step_name}-session.log}"
  local log_identifier="${SYNCOPATED_LOG_IDENTIFIER:-${BOOTSTRAP_LOG_IDENTIFIER:-yadm-ansible}}"

  # shellcheck disable=SC2016
  {
    echo "#!/usr/bin/env bash"
    printf 'status_file=%q\n' "$status_file"
    echo 'rc=1'
    printf "trap 'echo \"\$rc\" >\"\$status_file\"' EXIT\n"
    echo "trap 'exit 1' HUP INT TERM"
    echo "export ANSIBLE_STDOUT_CALLBACK=${ANSIBLE_STDOUT_CALLBACK@Q}"
    echo "export ANSIBLE_INVENTORY_ENABLED=${ANSIBLE_INVENTORY_ENABLED@Q}"
    echo "export ANSIBLE_LOG_PATH=${ANSIBLE_LOG_PATH@Q}"
    echo "export ANSIBLE_FORCE_COLOR=true"
    echo "export PYTHONUNBUFFERED=1"
    echo "export SESSION_LOG=${session_log@Q}"
    echo "export LOG_IDENTIFIER=${log_identifier@Q}"
    printf 'cd %q || exit 1\n' "${SYNCOPATED_ANSIBLE_RUN_CHECKOUT:-$PWD}"
    if [[ -n ${BOOT_RUN:-} ]]; then
      printf 'source %q\n' "$SCRIPT_DIR/kitty-session.sh"
      printf 'exec > >(tee >(workspace_output >>%q)) 2>&1\n' "$BOOT_HISTORY/bootstrap.log"
    fi
    echo 'if command -v systemd-cat >/dev/null 2>&1; then'
    printf '  ansible-playbook %s 2>&1 | tee -a "$SESSION_LOG" >(systemd-cat -t "$LOG_IDENTIFIER" -p info 2>/dev/null || true)\n' "$(printf '%q ' "${cmd_args[@]}")"
    echo '  rc=${PIPESTATUS[0]}'
    echo 'else'
    printf '  ansible-playbook %s 2>&1 | tee -a "$SESSION_LOG"\n' "$(printf '%q ' "${cmd_args[@]}")"
    echo '  rc=${PIPESTATUS[0]}'
    echo 'fi'
    echo 'if ((rc != 0)) && [[ -z ${BOOT_RUN:-} ]]; then'
    echo '  echo ""'
    echo '  echo "✗ ansible-playbook failed with exit code $rc"'
    echo '  echo "Log file: $ANSIBLE_LOG_PATH"'
    echo '  echo "Session log: $SESSION_LOG"'
    echo '  echo ""'
    echo '  read -r -p "Press [Enter] to close this window..." _ || true'
    echo 'fi'
    echo 'exit "$rc"'
  } > "$wrapper_script"
  chmod +x "$wrapper_script"

  local term_rc
  if [[ -n ${BOOT_RUN:-} ]]; then
    # shellcheck source=kitty-session.sh
    source "$(dirname "${BASH_SOURCE[0]}")/kitty-session.sh" || return "${RC_FAILED:-1}"
    workspace_ansible "$wrapper_script" "$status_file"
    term_rc=$?
  else
    launch_terminal "$term" "Ansible Playbook - $step_name" "$wrapper_script"
    term_rc=$?
  fi

  local playbook_rc=1
  if [[ -s "$status_file" ]]; then
    playbook_rc=$(<"$status_file")
  elif ((term_rc != 0)); then
    playbook_rc=$term_rc
  fi

  rm -f "$wrapper_script" "$status_file"
  return "$playbook_rc"
}

choose_ansible_branch() {
  local checkout=$1 repo_url=$2 preferred=$3 refs hash ref
  local -a branches=()
  if [[ -d $checkout/.git ]]; then
    refs=$(git -C "$checkout" ls-remote --heads origin) || return "$RC_FAILED"
  else
    refs=$(git ls-remote --heads -- "$repo_url") || return "$RC_FAILED"
  fi
  while read -r hash ref; do
    [[ $ref == refs/heads/* ]] || continue
    ref=${ref#refs/heads/}
    if [[ $ref == "$preferred" ]]; then
      branches=("$ref" "${branches[@]}")
    else
      branches+=("$ref")
    fi
  done <<<"$refs"
  ((${#branches[@]})) || return "$RC_FAILED"
  choose_selected "Select Ansible branch" "${branches[0]}" "${branches[@]}"
}

choose_ansible_playbook() {
  local checkout=$1 preferred=$2 f name
  local -a playbooks=()
  for f in "$checkout"/*.yml "$checkout"/*.yaml "$checkout"/playbooks/*.yml "$checkout"/playbooks/*.yaml; do
    [[ -f $f ]] || continue
    name=${f#"$checkout"/}
    if [[ $name == "$preferred" ]]; then
      playbooks=("$name" "${playbooks[@]}")
    else
      playbooks+=("$name")
    fi
  done
  ((${#playbooks[@]})) || { printf '%s\n' "$preferred"; return 0; }
  if ((${#playbooks[@]} == 1)); then
    printf '%s\n' "${playbooks[0]}"
    return 0
  fi
  choose_selected "Select Ansible playbook" "${playbooks[0]}" "${playbooks[@]}"
}

# ensure_checkout CHECKOUT REPO_URL BRANCH [SESSION_LOG]
# Clone the playbook repo into CHECKOUT, or update an existing checkout with
# `git pull --ff-only`. Returns RC_OK / RC_FAILED.
ensure_checkout() {
  local checkout=$1 repo_url=$2 branch=$3 session_log=${4:-}
  local rc=0

  if [[ -e $checkout && ! -d $checkout/.git ]]; then
    err "$checkout exists and is not a git checkout; remove it or point SYNCOPATED_ANSIBLE_CHECKOUT elsewhere"
    return "${RC_FAILED:-1}"
  fi

  if interactive && [[ ! -v SYNCOPATED_ANSIBLE_BRANCH && ! -v SYNCOPATED_ANSIBLE_PULL_BRANCH ]]; then
    if ! branch=$(choose_ansible_branch "$checkout" "$repo_url" "$branch") || [[ -z $branch ]]; then
      err "No Ansible branch selected"
      return "$RC_FAILED"
    fi
  fi

  if [[ -d $checkout/.git ]]; then
    if [[ -n $branch && $(git -C "$checkout" branch --show-current) != "$branch" ]]; then
      if ! git -C "$checkout" fetch origin ||
         ! git -C "$checkout" switch -- "$branch"; then
        err "Cannot switch Ansible checkout to $branch"
        return "$RC_FAILED"
      fi
    fi
    local -a pull_args=(pull --ff-only)
    [[ -n $branch ]] && pull_args+=(origin "$branch")
    info "Updating playbook checkout at $checkout (git pull --ff-only)"
    if [[ -n $session_log ]]; then
      git -C "$checkout" "${pull_args[@]}" 2>&1 | tee -a "$session_log"
      rc=${PIPESTATUS[0]}
    else
      git -C "$checkout" "${pull_args[@]}"
      rc=$?
    fi
    if ((rc != 0)); then
      err "git pull --ff-only failed in $checkout (offline or diverged checkout?); fix or remove the checkout, then re-run"
      return "${RC_FAILED:-1}"
    fi
    return "${RC_OK:-0}"
  fi

  info "Cloning $repo_url (branch ${branch:-default}) into $checkout"
  mkdir -p "$(dirname "$checkout")"
  local -a clone_args=(clone)
  if [[ -n $branch ]]; then
    clone_args+=(--branch "$branch")
  fi
  clone_args+=(-- "$repo_url" "$checkout")
  if [[ -n $session_log ]]; then
    git "${clone_args[@]}" 2>&1 | tee -a "$session_log"
    rc=${PIPESTATUS[0]}
  else
    git "${clone_args[@]}"
    rc=$?
  fi
  if ((rc != 0)); then
    err "git clone failed for $repo_url"
    return "${RC_FAILED:-1}"
  fi
  return "${RC_OK:-0}"
}

# run_ansible_playbook STEP_NAME [NEEDS_SUDO] [EXTRA_VARS] [TAGS_CSV]
# Clones (or ff-only updates) the playbook repo into the cache checkout, then
# runs ansible-playbook -c local against the playbook (PLAYBOOK, default
# playbooks/workstation.yml). When TAGS_CSV is omitted or empty, runs the full playbook
# (no --tags). When TAGS_CSV is provided, passes --tags TAGS_CSV.
run_ansible_playbook() {
  local step_name=${1:-ansible}
  local needs_sudo=${2:-0}
  local extra_vars=${3:-}
  local tags_csv=${4:-}

  if ! command -v ansible-playbook >/dev/null 2>&1; then
    warn "ansible-playbook is not installed; $step_name playbook skipped"
    return "${RC_SKIPPED:-2}"
  fi
  if ! command -v git >/dev/null 2>&1; then
    warn "git is not installed; $step_name playbook skipped"
    return "${RC_SKIPPED:-2}"
  fi

  local repo_url=$PLAYBOOK_URL
  if [[ -z $repo_url ]]; then
    info "$step_name: no playbook URL configured; skipping"
    return "${RC_SKIPPED:-2}"
  fi

  local playbook=$PLAYBOOK
  local checkout=$CHECKOUT
  local branch=$BRANCH
  local local_host=${HOSTNAME:-$(hostname 2>/dev/null || uname -n)}
  local inventory=${SYNCOPATED_ANSIBLE_INVENTORY:-${SYNCOPATED_ANSIBLE_PULL_INVENTORY:-$INVENTORY}}
  if [[ -n $inventory && ! -e $inventory && $inventory != *,* ]]; then
    inventory="${inventory},"
  fi

  local -a become_args=()
  if [[ $needs_sudo == "1" || $needs_sudo == "true" || $needs_sudo == "yes" ]]; then
    if [[ ${SYNCOPATED_ANSIBLE_ASK_BECOME_PASS:-} != "no" && ${SYNCOPATED_ANSIBLE_ASK_BECOME_PASS:-} != "0" ]]; then
      become_args+=(--ask-become-pass)
    fi
  elif [[ ${SYNCOPATED_ANSIBLE_ASK_BECOME_PASS:-} == "yes" || ${SYNCOPATED_ANSIBLE_ASK_BECOME_PASS:-} == "1" ]]; then
    become_args+=(--ask-become-pass)
  fi

  local log_dir="${XDG_CACHE_HOME:-$HOME/.cache}/syncopated"
  mkdir -p "$log_dir"
  export ANSIBLE_STDOUT_CALLBACK=default
  export ANSIBLE_INVENTORY_ENABLED="host_list,script,auto,yaml,toml,ini"
  export ANSIBLE_LOG_PATH="${log_dir}/ansible-${step_name}.log"
  local session_log="${log_dir}/ansible-${step_name}-session.log"
  if [[ -n ${BOOT_RUN:-} ]]; then
    session_log=$BOOT_HISTORY/ansible.log
    export ANSIBLE_LOG_PATH=/dev/null
  fi
  export SYNCOPATED_ANSIBLE_SESSION_LOG="$session_log"

  # Clone / ff-only update runs inline, as the invoking user, before the
  # playbook itself (possibly in a terminal window).
  ensure_checkout "$checkout" "$repo_url" "$branch" "$session_log" || return "${RC_FAILED:-1}"
  export SYNCOPATED_ANSIBLE_RUN_CHECKOUT="$checkout"

  if interactive && [[ ! -v SYNCOPATED_ANSIBLE_PLAYBOOK && ! -v SYNCOPATED_ANSIBLE_PULL_PLAYBOOK ]]; then
    if ! playbook=$(choose_ansible_playbook "$checkout" "$playbook") || [[ -z $playbook ]]; then
      err "No Ansible playbook selected"
      return "$RC_FAILED"
    fi
  fi

  local -a playbook_args=(-c local)
  if [[ -n $inventory ]]; then
    playbook_args+=(-i "$inventory")
  fi
  ((${#become_args[@]} > 0)) && playbook_args+=("${become_args[@]}")
  if [[ -n ${SYNCOPATED_ANSIBLE_EXTRA_VARS:-} ]]; then
    if [[ -n $extra_vars ]]; then
      extra_vars="$extra_vars ${SYNCOPATED_ANSIBLE_EXTRA_VARS}"
    else
      extra_vars="${SYNCOPATED_ANSIBLE_EXTRA_VARS}"
    fi
  fi
  if [[ -n $extra_vars ]]; then
    playbook_args+=(--extra-vars "$extra_vars")
  fi
  if [[ -n $tags_csv ]]; then
    playbook_args+=(--tags "$tags_csv")
  fi

  local check_mode="${SYNCOPATED_ANSIBLE_CHECK:-}"
  if [[ -z $check_mode ]] && interactive; then
    check_mode=$(choose_selected "Run Ansible in check mode (dry run)?" "no" "no" "yes") || check_mode="no"
  fi
  if [[ $check_mode == 1 || $check_mode == yes || $check_mode == true ]]; then
    playbook_args+=(--check)
  fi
  playbook_args+=("$playbook")

  local term=""
  if [[ -n ${BOOT_RUN:-} ]]; then
    term=kitty
  elif [[ -n ${WAYLAND_DISPLAY:-} || -n ${DISPLAY:-} ]] && [[ ${SYNCOPATED_ANSIBLE_TERMINAL:-1} != "0" && ${SYNCOPATED_ANSIBLE_TERMINAL:-} != "inline" ]]; then
    term=$(detect_terminal_emulator) || term=""
  fi

  local run_rc=0
  local log_msg
  if [[ -n $tags_csv ]]; then
    log_msg="Applying $playbook (tags: $tags_csv)"
  else
    log_msg="Applying $playbook"
  fi

  if [[ -n $term ]]; then
    info "$log_msg in terminal ($term)"
    run_in_terminal "$term" "$step_name" "${playbook_args[@]}"
    run_rc=$?
  else
    info "$log_msg from $repo_url"
    if have_systemd_cat; then
      (cd "$checkout" && ansible-playbook "${playbook_args[@]}") 2>&1 | tee -a "$session_log" >(systemd_cat_log info)
      run_rc=${PIPESTATUS[0]}
    else
      (cd "$checkout" && ansible-playbook "${playbook_args[@]}") 2>&1 | tee -a "$session_log"
      run_rc=${PIPESTATUS[0]}
    fi
  fi

  if ((run_rc != 0)); then
    err "ansible-playbook failed for $step_name"
    return "${RC_FAILED:-1}"
  fi

  ok "Playbook applied successfully for $step_name"
  return "${RC_OK:-0}"
}

# run_ansible_pull: deprecated alias kept for external callers; use run_ansible_playbook.
run_ansible_pull() {
  run_ansible_playbook "$@"
}

# run_ansible_tags STEP_NAME TAGS_CSV [NEEDS_SUDO] [EXTRA_VARS]
# Runs the playbook with the specified tags against the playbook repo.
run_ansible_tags() {
  local step_name=$1
  local tags_csv=$2
  local needs_sudo=${3:-0}
  local extra_vars=${4:-}

  if [[ -z $tags_csv ]]; then
    info "$step_name: no tags selected; skipping execution"
    return "${RC_OK:-0}"
  fi

  run_ansible_playbook "$step_name" "$needs_sudo" "$extra_vars" "$tags_csv"
}
