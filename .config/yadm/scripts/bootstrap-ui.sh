#!/usr/bin/env bash
# Interactive bootstrap only. Leave the alternate screen before running any
# commands that need the terminal, including password and recovery prompts.
# shellcheck disable=SC2034,SC2154
UI_ACTIVE=0
UI_OPEN=0
UI_THEME=0
UI_KEEP_ORIGIN=0
UI_NAMES=(syncopated textual-dark solarized-dark gruvbox nord)
UI_RULE=──────────────────────────────────────────────────────────

ui_size() {
  read -r UI_ROWS UI_COLS < <(stty size </dev/tty) || return 1
  (( UI_ROWS >= 24 && UI_COLS >= 64 )) || return 1
  UI_LEFT=$(( (UI_COLS - 60) / 2 + 1 ))
  UI_TOP=$(( (UI_ROWS - 23) / 2 + 1 ))
}

ui_available() {
  [[ -t 0 && -t 1 && -z ${NO_COLOR:-} && ${TERM:-dumb} != dumb &&
     ${LC_ALL:-${LC_CTYPE:-${LANG:-}}} =~ [Uu][Tt][Ff]-?8 ]] &&
    (( !OPT_ALL && !${#OPT_ONLY[@]} )) && ui_size
}

ui_palette() {
  local bg fg muted accent warm
  case $UI_THEME in
    0) bg=234 fg=255 muted=246 accent=147 warm=215 ;;
    1) bg=235 fg=255 muted=248 accent=81  warm=207 ;;
    2) bg=23  fg=230 muted=152 accent=116 warm=221 ;;
    3) bg=236 fg=223 muted=246 accent=214 warm=150 ;;
    4) bg=237 fg=255 muted=249 accent=110 warm=180 ;;
  esac
  printf -v BASE '\033[0;48;5;%d;38;5;%dm' "$bg" "$fg"
  printf -v DIM '\033[38;5;%dm' "$muted"
  printf -v ACC '\033[38;5;%dm' "$accent"
  printf -v HOT '\033[38;5;%dm' "$warm"
}

ui_at() {
  local bg=$BASE
  (( UI_OPEN )) || bg=$'\033[0m'
  if (( !UI_OPEN )); then
    printf '\033[u\033[%dG' "$((UI_LEFT+$2))"
    (( $1 > 0 )) && printf '\033[%dB' "$1"
    printf '%s%s' "$bg" "$3"
    return
  fi
  printf '\033[%d;%dH%s%s' "$((UI_TOP+$1))" "$((UI_LEFT+$2))" "$bg" "$3"
}

ui_enter() {
  UI_OPEN=1
  printf '\033[?1049h\033[?25l'
}

ui_leave() {
  (( UI_OPEN )) || return 0
  printf '\033[0m\033[?25h\033[?1049l'
  UI_OPEN=0
}

ui_key() {
  local seq
  IFS= read -rsN1 UI_KEY || return 1
  case $UI_KEY in
    $'\n'|$'\r') UI_KEY=enter ;;
    $'\e')
      UI_KEY=back
      if IFS= read -rsN2 -t .08 seq; then
        case $seq in
          '[A'|OA) UI_KEY=k ;;
          '[B'|OB) UI_KEY=j ;;
          *) UI_KEY=ignore ;;
        esac
      fi ;;
  esac
  return 0
}

ui_footer() {
  printf '\033[%d;%dH%s%s%s' "$((UI_ROWS-1))" "$UI_LEFT" "$BASE" "$DIM" "$1"
}

ui_splash() {
  local msg='Hello. Commencing Sequence of Stuff!' i
  ui_at 8 0 "${ACC}┌${UI_RULE}┐"
  ui_at 9 0 "${ACC}│"
  ui_at 9 59 "${ACC}│"
  ui_at 10 0 "${ACC}└${UI_RULE}┘"
  ui_at 12 17 "${DIM}Preparing your workstation…"
  ui_at 9 12 "$BASE"
  for ((i=0; i<${#msg}; i++)); do
    (( i == 7 )) && printf '%s' "$ACC"
    printf '%s' "${msg:i:1}"
    [[ -n ${SYNCOPATED_NO_ANIM:-} ]] || sleep .025
  done
  ui_at 12 17 "     ${HOT}Enter${BASE} continue          "
  ui_footer 'Enter continue      Esc exit'
}

ui_preview() {
  local n idx name color
  ui_at 0 0 "${ACC}01  /  Appearance"
  for ((n=-2; n<=2; n++)); do
    idx=$(( (UI_THEME+n+${#UI_NAMES[@]})%${#UI_NAMES[@]} ))
    printf -v name '%-16s' "${UI_NAMES[idx]}"
    color=$DIM
    (( n == -2 || n == 2 )) && color+=$'\033[2m'
    if (( n == 0 )); then
      ui_at 3 19 "${ACC}┌──────────────────┐"
      ui_at 4 0 "${DIM}↑↓/jk navigate     ${ACC}│ ${BASE}$name ${ACC}│   ${HOT}Enter${BASE} select"
      ui_at 5 19 "${ACC}└──────────────────┘"
    elif (( n < 0 )); then
      ui_at "$((3+n))" 21 "$color$name"
    else
      ui_at "$((5+n))" 21 "$color$name"
    fi
  done
  ui_at 9 0 "${ACC}┌─ Preview ${UI_RULE:10}┐"
  local r
  for ((r=10;r<21;r++)); do
    ui_at "$r" 0 "${ACC}│"
    ui_at "$r" 59 "${ACC}│"
  done
  ui_at 10 3 "${ACC}"$'\033[1m# Syncopated'
  ui_at 11 3 $'\033[1mWorkstation '"${BASE}"$'\033[3msetup  '"${HOT}"$'\033[23m`playbooks/workstation.yml`'
  ui_at 13 3 "${HOT}•${BASE} User tools"
  ui_at 14 3 "${HOT}1.${BASE} Check prerequisites"
  ui_at 15 3 "${HOT}2.${BASE} Apply configuration"
  ui_at 12 33 "${DIM}┌───────────┬──────────┐"
  ui_at 13 33 "${DIM}│${BASE} Step      ${DIM}│${BASE} Status   ${DIM}│"
  ui_at 14 33 "${DIM}├───────────┼──────────┤"
  ui_at 15 33 "${DIM}│${BASE} Shell     ${DIM}│${HOT} Ready    ${DIM}│"
  ui_at 16 33 "${DIM}└───────────┴──────────┘"
  ui_at 17 3 "${ACC}def ${HOT}configure${BASE}(host):"
  ui_at 18 7 "${ACC}return ${HOT}f\"Hello, {host}!\""
  ui_at 20 3 "${ACC}▎ ${DIM}This palette applies to this bootstrap session."
  ui_at 21 0 "${ACC}└${UI_RULE}┘"
  ui_footer '↑↓/jk navigate      Enter select      Esc back'
}

ui_card() {
  local row=$1 focus=$2 label=$3 detail=$4 badge=${5:-} edge=$DIM mark=' '
  local fg_reset=$BASE
  (( UI_OPEN )) || fg_reset=$'\033[0m'
  if ((focus)); then edge=$ACC; mark='>'; fi
  printf -v label '%-53.53s' "$label"
  printf -v detail '%-53.53s' "$detail"
  ui_at "$row" 0 "$edge$mark ┌${UI_RULE:2}┐"
  [[ -z $badge ]] || ui_at "$row" 44 "${HOT} $badge "
  ui_at "$((row+1))" 2 "$edge│ ${fg_reset}$label"
  ui_at "$((row+2))" 2 "$edge│ ${DIM}$detail"
  ui_at "$((row+1))" 59 "$edge│"
  ui_at "$((row+2))" 59 "$edge│"
  ui_at "$((row+3))" 2 "$edge└${UI_RULE:2}┘"
}

ui_options() {
  ui_at 1 2 "${ACC} ▄█▀▀█▄"
  ui_at 2 2 "${ACC} █ ${HOT}▪ ▪${ACC}█"
  ui_at 3 2 "${ACC} ▀█▄▄█▀"
  ui_at 5 2 "${ACC}02  /  Syncopated workstation"
  ui_at 6 2 'How would you like to set up this machine?'
  ui_card 8 "$((1-focus))" 'Run all steps' "Use all ${#STEPS[@]} automatic steps in order." Recommended
  ui_at 12 29 "${DIM}or"
  ui_card 13 "$focus" 'Choose steps' 'Select individual tasks for this run.'
  ui_footer '↑↓/jk navigate      Enter select      Esc back'
}

ui_checklist() {
  local i start=0 mark color
  ui_at 0 0 "${ACC}03  /  Choose steps"
  (( cursor >= 17 )) && start=$((cursor-16))
  for ((i=start;i<start+17 && i<${#STEPS[@]};i++)); do
    mark='[ ]'; color=$DIM
    (( enabled[i] )) && mark='[✓]'
    if (( i == cursor )); then color="$ACC> "; else color+='  '; fi
    ui_at "$((2+i-start))" 0 "$color$mark  ${STEP_LABEL[${STEPS[i]}]}"
  done
  ui_at 20 0 "${HOT}$notice"
  ui_footer '↑↓/jk navigate    Space toggle    Enter accept    Esc back'
}

ui_repository() {
  ui_at 4 2 "${ACC}Yadm repository URL"
  ui_at 6 2 "Run ${#SELECTED[@]} steps using the current checkout."
  ui_card 8 1 'Keep current origin' 'Enter a URL manually to change the Git remote.'
  ui_at 13 4 "${DIM}Example  https://github.com/b08x/dots.git"
  ui_footer 'Enter keep origin    M enter URL manually    Esc back'
}

ui_select() {
  local page=splash focus=0 cursor=0 i notice='' enabled=()
  for i in "${STEPS[@]}"; do enabled+=(1); done
  ui_enter
  while :; do
    if [[ $page == repository && -n ${DOTS_REPO:-} ]]; then break; fi
    ui_size || { ui_leave; select_steps; return; }
    ui_palette
    printf '%s\033[2J' "$BASE"
    case $page in
      splash) ui_splash ;;
      theme) ui_preview ;;
      options) ui_options ;;
      steps) ui_checklist ;;
      repository) ui_repository ;;
    esac
    ui_key || { SELECTED=(); break; }
    notice=''
    case "$page:$UI_KEY" in
      splash:back) break ;;
      splash:enter|options:back) page=theme ;;
      theme:back) page=splash ;;
      theme:j) UI_THEME=$(((UI_THEME+1)%${#UI_NAMES[@]})) ;;
      theme:k) UI_THEME=$(((UI_THEME+${#UI_NAMES[@]}-1)%${#UI_NAMES[@]})) ;;
      theme:enter|steps:back) page=options ;;
      options:j|options:k) focus=$((1-focus)) ;;
      options:enter)
        if ((focus)); then page=steps
        else SELECTED=("${STEPS[@]}"); page=repository; fi ;;
      steps:j) cursor=$(((cursor+1)%${#STEPS[@]})) ;;
      steps:k) cursor=$(((cursor+${#STEPS[@]}-1)%${#STEPS[@]})) ;;
      'steps: ') enabled[cursor]=$((1-enabled[cursor])) ;;
      steps:enter)
        SELECTED=()
        for i in "${!STEPS[@]}"; do
          (( enabled[i] )) && SELECTED+=("${STEPS[i]}")
        done
        if ((${#SELECTED[@]})); then page=repository; continue; fi
        notice='Select at least one step.' ;;
      repository:back)
        SELECTED=()
        if (( focus )); then page=steps; else page=options; fi ;;
      repository:enter) UI_KEEP_ORIGIN=1; break ;;
      repository:m|repository:M) break ;;
    esac
  done
  ui_leave
  ((${#SELECTED[@]})) && UI_ACTIVE=1
  return 0
}

# Render full cards in the alternate screen during read-only probes.
# For inline execution (UI_OPEN=0), print a compact left-aligned header
# so scrollback stays clean and survives tiling window splits.
ui_progress() {
  local phase=$1 detail=$2
  (( UI_ACTIVE )) && ui_size || return 0

  if (( !UI_OPEN )); then
    local tag
    case $phase in
      0) tag='01 Prepare' ;;
      1) tag='02 Configure' ;;
      2) tag='03 Results' ;;
    esac
    printf '\n%s▶ %s%s · %s\033[0m\n' "$ACC" "$tag" "$DIM" "$detail"
    return 0
  fi

  local first='Prerequisites checked' second='Waiting for setup' third='Waiting for results'
  local UI_TOP=$(( (UI_ROWS-14)/2+1 ))
  case $phase in
    0) first=$detail ;;
    1) second=$detail ;;
    2) second='Finished processing steps'; third=$detail ;;
  esac
  if [[ ${3:-} != update ]]; then printf '%s\033[2J' "$BASE"; fi
  ui_card 0 "$((phase==0))" '01  Prepare' "$first"
  ui_card 5 "$((phase==1))" '02  Configure' "${second:0:53}"
  ui_card 10 "$((phase==2))" '03  Results' "$third"
  printf '\033[0m'
}
