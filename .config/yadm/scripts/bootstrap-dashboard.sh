#!/usr/bin/env bash
set -uo pipefail
# Hold the last frame when the terminal is left open.
while :; do
  frame=$(jq -rs '
    (reduce (.[] | select(.step!="")) as $s ({}; .[$s.step]=$s) | [.[]]) as $steps |
    ($steps|length) as $total |
    ($steps|map(select(.event=="completed"))|length) as $done |
    "  BOOTSTRAP   \($done)/\($total)   \(100*$done/([$total,1]|max)|floor)%",
    "",
    ($steps[] | (if .state=="running" then (now|floor)-.timestamp else .duration end) as $time |
      "  \(.state)  \(.step)  \($time)s" + (if .retries>0 then "  ↻\(.retries)" else "" end)),
    "", (if last.event=="finished" then "  Exit \(last.rc) · \(last.duration)s" else "  Running…" end)
  ' "$BOOT_HISTORY/events.jsonl") || { sleep .2; continue; }
  printf '\033[H\033[2J\033[38;2;169;139;240m%s\033[0m\n' "$frame"
  [[ $frame == *"  Exit "* ]] && break
  [[ -d $BOOT_RUN ]] || break
  sleep .5
done
