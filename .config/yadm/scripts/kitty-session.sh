#!/usr/bin/env bash
# Sourced by bootstrap and the Ansible runner. The session also invokes main.
workspace_control() {
  kitten @ --to "unix:$BOOT_RUN/control" "$@"
}

workspace_lock() {
  local base=${XDG_RUNTIME_DIR:-$HOME/.cache}/syncopated/bootstrap
  (umask 077; mkdir -p "$base") || return 1
  exec 9>>"$base/lock" || return 1
  if ! flock -n 9; then
    printf 'Bootstrap already active (%s)\n' "$(cat "$base/owner" 2>/dev/null)" >&2
    return 1
  fi
  printf 'PID %s started %s\n' "$$" "$(date -Iseconds)" >"$base/owner"
  BOOT_BASE=$base
}

workspace_prepare() {
  local root=$1 line
  shift
  BOOT_RUN=$(mktemp -d "$BOOT_BASE/run.XXXXXXXX") || return 1
  BOOT_HISTORY=${XDG_STATE_HOME:-$HOME/.local/state}/syncopated/bootstrap/latest
  export BOOT_RUN BOOT_HISTORY
  mkdir -p "$BOOT_HISTORY" || return 1
  # Replace files by inode so a retained log pane cannot follow the next run.
  rm -f "$BOOT_HISTORY"/{events.jsonl,bootstrap.log,ansible.log,summary.json} || return 1
  touch "$BOOT_HISTORY"/{events.jsonl,bootstrap.log,ansible.log} || return 1
  printf 'exec bash %q' "$root/bootstrap" >"$BOOT_RUN/start" || return 1
  if (( $# )); then printf ' %q' "$@" >>"$BOOT_RUN/start" || return 1; fi
  while IFS= read -r line; do
    printf '%s\n' "${line//@ROOT@/"$root"}"
  done <"$root/files/kitty/bootstrap.kitty-session.in" >"$BOOT_RUN/session.kitty-session"
}

workspace_launch() {
  local root=$1 tool pid rc start=$SECONDS
  for tool in kitty kitten jq script; do
    command -v "$tool" >/dev/null || { echo "Missing workspace command: $tool" >&2; return 1; }
  done
  local mask
  mask=$(umask)
  umask 077
  BOOT_RUN=
  trap 'if [[ -n $BOOT_RUN ]]; then rm -rf -- "$BOOT_RUN"; fi' EXIT
  workspace_prepare "$@" || { echo 'Cannot prepare Kitty workspace' >&2; return 1; }
  umask "$mask"
  kitty --config "$root/files/kitty/bootstrap.conf" --listen-on "unix:$BOOT_RUN/control" \
    --session "$BOOT_RUN/session.kitty-session" 9>&- &
  pid=$!
  trap 'kill "$pid" 2>/dev/null || :; exit 1' INT TERM HUP
  while [[ ! -s $BOOT_RUN/result ]]; do
    if ! kill -0 "$pid" 2>/dev/null || { [[ ! -s $BOOT_RUN/main ]] && (( SECONDS-start > 20 )); }; then
      kill "$pid" 2>/dev/null || :
      echo 'Kitty workspace failed to start or closed before completion' >&2
      return 1
    fi
    if [[ -s $BOOT_RUN/main ]] && ! kill -0 "$(<"$BOOT_RUN/main")" 2>/dev/null; then
      kill "$pid" 2>/dev/null || :
      echo 'Kitty execution pane closed before completion' >&2
      return 1
    fi
    sleep .2
  done
  trap - INT TERM HUP
  rc=$(<"$BOOT_RUN/result")
  if [[ -e $BOOT_RUN/fatal ]]; then
    echo 'Kitty remote control failed. Stopping the workspace.' >&2
    kill "$pid" 2>/dev/null || :
    return 1
  fi
  return "$rc"
}

workspace_output() {
  local line step
  while IFS= read -r line; do
    step=bootstrap
    if [[ -s $BOOT_RUN/step ]]; then step=$(<"$BOOT_RUN/step"); fi
    printf '[%(%T)T] [%s] %s\n' -1 "$step" "$line"
  done
}

workspace_main() {
  local rc
  echo "$$" >"$BOOT_RUN/main"
  if workspace_control ls >/dev/null; then
    # Keep a real tty for gum, sudo and step scripts. Record only terminal output.
    local command
    printf -v command 'exec bash %q' "$BOOT_RUN/start"
    BOOT_INNER=1 SHELL=/bin/bash script -qefc "$command" /dev/null |
      tee >(workspace_output >>"$BOOT_HISTORY/bootstrap.log")
    rc=${PIPESTATUS[0]}
  else
    workspace_fatal 'initial connection'
    rc=1
  fi
  echo "$rc" >"$BOOT_RUN/result"
  unset BOOT_RUN BOOT_HISTORY KITTY_LISTEN_ON
  exec "${SHELL:-/bin/bash}" -i
}

workspace_fatal() {
  echo "Kitty control failed: $*" >&2
  touch "$BOOT_RUN/fatal"
  return 1
}

workspace_ansible() {
  local wrapper=$1 status=$2 id windows rc=1
  if [[ -s $BOOT_RUN/ansible-id ]]; then
    id=$(<"$BOOT_RUN/ansible-id")
    windows=$(workspace_control ls) || { workspace_fatal 'query previous tab'; return 1; }
    if jq -e --argjson id "$id" 'any(.[].tabs[].windows[]; .id==$id)' <<<"$windows" >/dev/null; then
      workspace_control close-window --match "id:$id" || { workspace_fatal 'replace tab'; return 1; }
    fi
  fi
  id=$(workspace_control launch --type=tab --tab-title=Ansible --hold bash "$wrapper") ||
    { workspace_fatal 'launch Ansible'; return 1; }
  [[ $id =~ ^[0-9]+$ ]] || { workspace_fatal 'invalid window ID'; return 1; }
  echo "$id" >"$BOOT_RUN/ansible-id"
  while [[ ! -s $status ]]; do
    windows=$(workspace_control ls) || { workspace_fatal 'query Ansible'; return 1; }
    if ! jq -e --argjson id "$id" 'any(.[].tabs[].windows[]; .id==$id)' <<<"$windows" >/dev/null; then
      rm -f "$BOOT_RUN/ansible-id"
      break
    fi
    sleep .4
  done
  [[ ! -s $status ]] || rc=$(<"$status")
  workspace_control focus-window --match "id:$KITTY_WINDOW_ID" || { workspace_fatal 'restore focus'; return 1; }
  return "$rc"
}

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
  set -uo pipefail
  workspace_main
fi
