#!/usr/bin/env bash
# The orchestrator is the only writer. No command arguments or input in events.
bootstrap_event() {
  [[ -n ${BOOT_RUN:-} ]] || return 0
  if [[ $1 == running ]]; then echo "$2" >"$BOOT_RUN/step"; fi
  if [[ $1 == completed ]]; then echo bootstrap >"$BOOT_RUN/step"; fi
  jq -cn --arg event "$1" --arg step "${2:-}" --arg state "${3:-}" \
    --argjson timestamp "$EPOCHSECONDS" --argjson retries "${4:-0}" \
    --argjson duration "${5:-0}" --argjson rc "${6:-null}" \
    '{event:$event,step:$step,state:$state,timestamp:$timestamp,retries:$retries,duration:$duration,rc:$rc}' \
    >>"$BOOT_HISTORY/events.jsonl"
}

bootstrap_exit() {
  local rc=$?
  restore_terminal
  [[ -n ${BOOT_RUN:-} ]] || return "$rc"
  bootstrap_event finished '' 'done' 0 "$SECONDS" "$rc"
  jq -s '{rc:last.rc,duration:last.duration,steps:
    (reduce (.[] | select(.step!="")) as $s ({}; .[$s.step]=$s))}' \
    "$BOOT_HISTORY/events.jsonl" >"$BOOT_HISTORY/summary.json"
  return "$rc"
}
