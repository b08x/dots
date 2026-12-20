#!/usr/bin/env bats

load helpers

setup() {
  make_env
  source "$T/yadm/scripts/bootstrap-ui.sh"
  STEPS=(first second third)
  declare -gA STEP_LABEL=([first]=First [second]=Second [third]=Third)
  SELECTED=()
  unset DOTS_REPO
  # Exercise the real key decoder and renderer at the minimum supported size.
  ui_size() { UI_ROWS=24 UI_COLS=64 UI_LEFT=3 UI_TOP=1; }
}

teardown() { cleanup_env; }

wizard() {
  printf '%b' "$1" >"$T/keys"
  ui_select <"$T/keys" >"$T/screen"
  grep -Fq $'\033[?1049l' "$T/screen"
}

@test "Enter keeps the current origin and selects all automatic steps" {
  wizard '\n\n\n\n'
  [ "${SELECTED[*]}" = 'first second third' ]
  [ "$UI_KEEP_ORIGIN" = 1 ]
  grep -q 'Preview' "$T/screen"
  grep -q 'Recommended' "$T/screen"
}

@test "arrows and Vim keys change palette and toggle individual steps" {
  wizard '\n\033[Bj\033[A\nj\n j j\nm'
  [ "$UI_THEME" = 1 ]
  [ "${SELECTED[*]}" = third ]
  [ "$UI_KEEP_ORIGIN" = 0 ]
  grep -q 'enter URL manually' "$T/screen"
}

@test "Escape backs out through the setup screens without selecting steps" {
  # Separate ESC presses need independent reads to distinguish arrow sequences.
  local keys=(enter enter enter back back back back) index=0
  ui_key() { UI_KEY=${keys[index++]}; }
  ui_select >"$T/screen"
  [ "$UI_OPEN" = 0 ]
  [ "$UI_ACTIVE" = 0 ]
  [ "${#SELECTED[@]}" = 0 ]
}

@test "installer handoff bypasses origin screen" {
  export DOTS_REPO=https://example.org/dots
  wizard '\n\n\n'
  [ "$UI_ACTIVE" = 1 ]
  ! grep -q 'Yadm repository URL' "$T/screen"
}

@test "EOF on repository review cancels the run" {
  wizard '\n\n\n'
  [ "${#SELECTED[@]}" = 0 ]
  [ "$UI_OPEN" = 0 ]
}

@test "tracker advances to the current step and reports failure totals" {
  UI_ACTIVE=1
  ui_palette
  run ui_progress 1 '2 / 3 · Second'
  [[ $output == *'2 / 3 · Second'* ]]
  run ui_progress 2 '2 ok · 1 failed'
  [[ $output == *'2 ok · 1 failed'* ]]
}
