#!/usr/bin/env bash
# bootstrap: needs-sudo
# 05-ruby.sh: configure Ruby environment and install default gems.
#
# Allows choosing between system Ruby and rbenv-installed Ruby for global.
# Defaults to system Ruby when Ruby >= 4.0.0 is available, setting rbenv global
# to system and installing gems with --user-install to ~/.local/bin.
# Ensures required system development dependencies and ruby-build packages
# are installed via dnf before configuring Ruby or installing gems.
# Choose global Ruby version interactively or configure via:
#   --global system|rbenv|VERSION
#   SYNCOPATED_RUBY_GLOBAL=system|rbenv|VERSION
#   SYNCOPATED_RUBY_VERSIONS=VERSION[,VERSION...] for additional installs
#   USE_RBENV=1 / --rbenv (compiles and selects rbenv Ruby)
#   --skip-deps / SYNCOPATED_RUBY_SKIP_DEPS=1
#
# Exits 0 when something was done, 2 when everything was already in place,
# 1 on any failure. Gem failures do not stop the remaining gems.

set -uo pipefail

YADM_CONFIG_DIR=$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/..
# shellcheck source=../scripts/syncopated-theme.sh
source "$YADM_CONFIG_DIR/scripts/syncopated-theme.sh"
# shellcheck source=scripts/bootstrap-defaults.sh
source "$YADM_CONFIG_DIR/scripts/bootstrap-defaults.sh" || exit 1

: "${SYNCOPATED_STEP:=ruby}"

# shellcheck source=../scripts/user-defaults.sh
source "$YADM_CONFIG_DIR/scripts/user-defaults.sh" || exit 1
PACKAGES_FILE=$YADM_CONFIG_DIR/files/default-gems.txt
SYSTEM_PACKAGES_FILE=$YADM_CONFIG_DIR/files/ruby-system-packages.txt
RBENV_ROOT=${RBENV_ROOT:-$HOME/.rbenv}
RUBY_TMPDIR=${RUBY_TMPDIR:-$RBENV_ROOT/tmp}
export RUBY_CONFIGURE_OPTS=${RUBY_CONFIGURE_OPTS:---with-openssl-dir=/usr}

DID_WORK=0
FAILED=0
RUBY_TMPDIR_CREATED=""
OPT_RBENV=0
OPT_GLOBAL=""
OPT_SKIP_DEPS=0

cleanup_tmpdir() {
  if [[ -n $RUBY_TMPDIR_CREATED && -d $RUBY_TMPDIR_CREATED ]]; then
    rmdir "$RUBY_TMPDIR_CREATED" 2>/dev/null || true
  fi
}
trap cleanup_tmpdir EXIT

# can_execute_in DIR : verify that binaries or scripts can be executed in DIR.
# Returns 0 if execution succeeds, 1 if blocked (e.g. noexec mount).
can_execute_in() {
  local dir=$1 testfile rc=1
  [[ -d $dir && -w $dir ]] || return 1
  testfile=$(mktemp -p "$dir" .can_exec.XXXXXX 2>/dev/null) || return 1
  chmod 700 "$testfile" 2>/dev/null || { rm -f "$testfile"; return 1; }
  printf '#!/bin/sh\nexit 0\n' >"$testfile" 2>/dev/null
  if [[ -x $testfile ]] && "$testfile" 2>/dev/null; then
    rc=0
  fi
  rm -f "$testfile"
  return "$rc"
}

# setup_tmpdir : detect whether /tmp (or current TMPDIR) is mounted with noexec.
# When execution is blocked, configure and export TMPDIR to point to an executable
# directory under RBENV_ROOT so ruby-build, configure scripts, and native gem extensions succeed.
setup_tmpdir() {
  local current_tmp="${TMPDIR:-/tmp}"
  if ! can_execute_in "$current_tmp"; then
    local fallback_tmp="${RUBY_TMPDIR:-$RBENV_ROOT/tmp}"
    if [[ ! -d $fallback_tmp ]]; then
      mkdir -p "$fallback_tmp" || {
        err "Could not create temporary directory: $fallback_tmp"
        return 1
      }
      chmod 700 "$fallback_tmp" 2>/dev/null || true
      RUBY_TMPDIR_CREATED="$fallback_tmp"
    fi

    if ! can_execute_in "$fallback_tmp"; then
      err "Temporary directory $fallback_tmp does not permit execution"
      return 1
    fi

    export TMPDIR="$fallback_tmp"
    info "Configured TMPDIR=$TMPDIR ($current_tmp does not permit execution)"
  fi

  if [[ -n ${RUBY_BUILD_BUILD_PATH:-} ]] && ! can_execute_in "$RUBY_BUILD_BUILD_PATH"; then
    warn "RUBY_BUILD_BUILD_PATH ($RUBY_BUILD_BUILD_PATH) is not executable; unsetting"
    unset RUBY_BUILD_BUILD_PATH
  fi

  return 0
}

parse_args() {
  while (($#)); do
    case "$1" in
      --rbenv) OPT_RBENV=1 ;;
      --global)
        shift
        OPT_GLOBAL="${1:-}"
        ;;
      --global=*)
        OPT_GLOBAL="${1#--global=}"
        ;;
      --skip-deps)
        OPT_SKIP_DEPS=1
        ;;
    esac
    shift
  done
}

ensure_system_deps() {
  if ((OPT_SKIP_DEPS)) || [[ "${SYNCOPATED_RUBY_SKIP_DEPS:-}" =~ ^(1|true|yes)$ ]]; then
    return 0
  fi

  if ! command -v "$DNF" >/dev/null 2>&1; then
    return 0
  fi

  local all_deps=()
  if [[ -r $SYSTEM_PACKAGES_FILE ]]; then
    mapfile -t all_deps < <(sed -e 's/#.*//' -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' "$SYSTEM_PACKAGES_FILE" | grep -v '^$')
  else
    err "Cannot read $SYSTEM_PACKAGES_FILE"
    return "$RC_FAILED"
  fi

  if ((${#all_deps[@]} == 0)); then
    return 0
  fi

  local missing=() pkg
  for pkg in "${all_deps[@]}"; do
    if command -v rpm >/dev/null 2>&1; then
      if ! rpm -q "$pkg" >/dev/null 2>&1; then
        missing+=("$pkg")
      fi
    elif ! "$DNF" list --installed "$pkg" >/dev/null 2>&1; then
      missing+=("$pkg")
    fi
  done

  if ((${#missing[@]} == 0)); then
    info "All system dependencies are already installed"
    return 0
  fi

  info "Installing missing system dependencies: ${missing[*]}"
  if run_item "Ruby system dependencies" sudo "$DNF" install -y "${missing[@]}"; then
    DID_WORK=1
    return 0
  else
    err "Failed to install system dependencies"
    return 1
  fi
}

want_rbenv() {
  ((OPT_RBENV)) && return 0
  case "${USE_RBENV:-}" in
    1|true|yes) return 0 ;;
  esac
  return 1
}

version_ge() {
  local -a v1 v2
  IFS=. read -r -a v1 <<< "${1%%[^0-9.]*}"
  IFS=. read -r -a v2 <<< "${2%%[^0-9.]*}"
  local i
  for ((i = 0; i < ${#v2[@]} || i < ${#v1[@]}; i++)); do
    local n1=${v1[i]:-0}
    local n2=${v2[i]:-0}
    if ((10#$n1 > 10#$n2)); then return 0; fi
    if ((10#$n1 < 10#$n2)); then return 1; fi
  done
  return 0
}

get_system_ruby_version() {
  if command -v ruby >/dev/null 2>&1; then
    ruby --version 2>/dev/null | awk '{print $2}'
  fi
}

installed() {
  grep -Fxq -- "$1" <<<"$INSTALLED"
}

select_installs() {
  local mode catalog version picked
  local -a options=()
  mode=$(choose "Ruby versions" "Latest stable MRI releases" "Browse all versions and implementations") || return "$RC_SKIPPED"
  if [[ $mode == Browse* ]]; then
    catalog=$(rbenv install --list-all) || return "$RC_FAILED"
  else
    catalog=$(rbenv install --list | awk '$1 ~ /^[0-9]+\.[0-9]+\.[0-9]+$/ {print $1}') || return "$RC_FAILED"
  fi
  local -A present=()
  while read -r version; do
    [[ -n $version ]] && present[$version]=1
  done <<<"$INSTALLED"
  while read -r version _; do
    [[ $version =~ ^[[:alnum:]][[:alnum:].+_-]*$ ]] || continue
    if [[ -n ${present[$version]:-} ]]; then
      options+=("$version (installed)")
    else
      options+=("$version")
    fi
  done <<<"$catalog"
  ((${#options[@]})) || { err "No Ruby versions found"; return "$RC_FAILED"; }
  if [[ $mode == Browse* ]] && have_gum; then
    picked=$(printf '%s\n' "${options[@]}" | gum filter --no-limit --placeholder "Find Ruby versions") || return "$RC_SKIPPED"
  else
    picked=$(choose_many_selected "Select Ruby versions to install" "" "${options[@]}") || return "$RC_SKIPPED"
  fi
  while read -r version _; do
    [[ -n $version ]] && requested+=("$version")
  done <<<"$picked"
  return "$RC_OK"
}

install_selected() {
  local version answer
  local -a pending=("$@") failed
  while ((${#pending[@]})); do
    failed=()
    for version in "${pending[@]}"; do
      if installed "$version"; then
        info "Ruby $version is already installed"
      elif run_item "Ruby $version" rbenv install "$version"; then
        DID_WORK=1
        INSTALLED+=$'\n'"$version"
      else
        failed+=("$version")
      fi
    done
    ((${#failed[@]})) || break
    warn "Failed Ruby installations: ${failed[*]}"
    if ((!menu)); then
      FAILED=1
      break
    fi
    answer=$(choose "Failed versions: ${failed[*]}" "Retry failed versions" "Skip failed versions") || return "$RC_FAILED"
    [[ $answer == Retry* ]] || break
    pending=("${failed[@]}")
  done
  return "$RC_OK"
}

configure_ruby() {
  local target=${OPT_GLOBAL:-${SYNCOPATED_RUBY_GLOBAL:-${RUBY_GLOBAL:-}}}
  local menu=0 action version current=system
  local -a requested=() choices=()
  INSTALLED=""
  if command -v rbenv >/dev/null 2>&1; then
    INSTALLED=$(rbenv versions --bare) || return "$RC_FAILED"
    current=$(rbenv global) || return "$RC_FAILED"
  elif [[ -z $SYSTEM_VERSION || -n ${SYNCOPATED_RUBY_VERSIONS:-} ]]; then
    err "rbenv is not available"
    return "$RC_FAILED"
  fi

  if [[ -z $target && -z ${SYNCOPATED_RUBY_VERSIONS:-} && ${SYNCOPATED_BOOTSTRAP_ALL:-0} != 1 ]] &&
      interactive && ! want_rbenv && command -v rbenv >/dev/null; then
    menu=1
    info "System Ruby: ${SYSTEM_VERSION:-unavailable}"
    info "Installed: ${INSTALLED//$'\n'/ }"
    info "Global: $current"
    target=$current
    action=$(choose "Ruby environment" "Keep current configuration" "Install additional Ruby versions" "Change global Ruby" "Configure both") || return "$RC_SKIPPED"
    if [[ $action == Install* || $action == Configure* ]]; then
      select_installs || return $?
    fi
  else
    if [[ -z $target ]]; then
      target=system
      if want_rbenv || [[ -z $SYSTEM_VERSION ]] || ! version_ge "$SYSTEM_VERSION" 4.0.0; then
        target=rbenv
      fi
    fi
    [[ $target == rbenv ]] && target=$RUBY_VERSION_WANTED
    IFS=, read -ra requested <<<"${SYNCOPATED_RUBY_VERSIONS:-}"
    if [[ $target != system && ,${SYNCOPATED_RUBY_VERSIONS:-}, != *",$target,"* ]]; then
      requested+=("$target")
    fi
  fi

  for version in "${requested[@]}"; do
    [[ $version =~ ^[[:alnum:]][[:alnum:].+_-]*$ && $version != system ]] ||
      { err "Invalid Ruby version: $version"; return "$RC_FAILED"; }
  done
  if ((${#requested[@]})); then
    command -v rbenv >/dev/null || { err "rbenv is not available"; return "$RC_FAILED"; }
    install_selected "${requested[@]}" || return "$RC_FAILED"
  fi
  if [[ ${action:-} == Change* || ${action:-} == Configure* ]]; then
    [[ -n $SYSTEM_VERSION ]] && choices+=(system)
    while read -r version; do
      [[ -n $version ]] && choices+=("$version")
    done <<<"$INSTALLED"
    ((${#choices[@]})) || { err "No Ruby available"; return "$RC_FAILED"; }
    target=$(choose "Select global Ruby" "${choices[@]}") || return "$RC_SKIPPED"
  fi
  if [[ $target == system ]]; then
    [[ -n $SYSTEM_VERSION ]] || { err "System Ruby is unavailable"; return "$RC_FAILED"; }
    set_global system || return "$RC_FAILED"
    info "Using system Ruby $SYSTEM_VERSION"
    install_gems_system || return "$RC_FAILED"
  else
    if [[ ! $target =~ ^[[:alnum:]][[:alnum:].+_-]*$ ]] || ! installed "$target"; then
      err "Global Ruby $target is unavailable"
      return "$RC_FAILED"
    fi
    RUBY_VERSION_WANTED=$target
    set_global "$target" || return "$RC_FAILED"
    write_gemrc || return "$RC_FAILED"
    install_gems_rbenv || return "$RC_FAILED"
  fi
}

set_global() {
  local target_ver=${1:-$RUBY_VERSION_WANTED}
  if ! command -v rbenv >/dev/null 2>&1; then
    return 0
  fi

  if [[ $(rbenv global 2>/dev/null) == "$target_ver" ]]; then
    info "Global Ruby is already $target_ver"
    return 0
  fi

  info "Setting global Ruby to $target_ver"
  if rbenv global "$target_ver" && rbenv rehash </dev/null; then
    DID_WORK=1
    ok "Global Ruby set to $target_ver"
  else
    err "Failed to set global Ruby to $target_ver"
    return 1
  fi
}

write_gemrc() {
  local gemrc_file="$RBENV_ROOT/versions/$RUBY_VERSION_WANTED/etc/gemrc"
  local expected=$'---\ninstall: --user-install --bindir ~/.local/bin --env-shebang\nupdate: --user-install --bindir ~/.local/bin --env-shebang\n'

  if [[ ! -f $gemrc_file ]]; then
    mkdir -p "$(dirname "$gemrc_file")"
    printf '%s' "$expected" >"$gemrc_file"
    DID_WORK=1
    ok "Created $gemrc_file"
  elif cmp -s <(printf '%s' "$expected") "$gemrc_file"; then
    info "gemrc for $RUBY_VERSION_WANTED is already configured"
  else
    warn "$gemrc_file exists with unexpected content; leaving it unchanged"
  fi
}

install_gems_rbenv() {
  if [[ ! -r $PACKAGES_FILE ]]; then
    err "Package list not found: $PACKAGES_FILE"
    return 1
  fi

  local wanted=() gem attempted=0
  mapfile -t wanted < <(sed -e 's/#.*//' -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' "$PACKAGES_FILE" | grep -v '^$')

  for gem in "${wanted[@]}"; do
    if RBENV_VERSION="$RUBY_VERSION_WANTED" rbenv exec gem list -i -e "$gem" >/dev/null 2>&1; then
      continue
    fi
    attempted=$((attempted + 1))
    if run_item "$(item_label "$gem")" env RBENV_VERSION="$RUBY_VERSION_WANTED" rbenv exec gem install --no-document "$gem"; then
      DID_WORK=1
    else
      FAILED=1
    fi
  done

  ((attempted == 0)) && info "All ${#wanted[@]} gems are already installed"
  if ((attempted > 0)); then
    rbenv rehash </dev/null || true
  fi
  return 0
}

install_gems_system() {
  if [[ ! -r $PACKAGES_FILE ]]; then
    err "Package list not found: $PACKAGES_FILE"
    return 1
  fi

  if ! command -v gem >/dev/null 2>&1; then
    err "gem is not available"
    return 1
  fi

  local wanted=() gem attempted=0
  mapfile -t wanted < <(sed -e 's/#.*//' -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' "$PACKAGES_FILE" | grep -v '^$')

  for gem in "${wanted[@]}"; do
    if RBENV_VERSION=system gem list -i -e "$gem" >/dev/null 2>&1; then
      continue
    fi
    attempted=$((attempted + 1))
    if run_item "$(item_label "$gem")" env RBENV_VERSION=system gem install --user-install --bindir "$HOME/.local/bin" --no-document "$gem"; then
      DID_WORK=1
    else
      FAILED=1
    fi
  done

  ((attempted == 0)) && info "All ${#wanted[@]} gems are already installed"
  return 0
}

main() {
  parse_args "$@"
  setup_tmpdir || return "$RC_FAILED"
  ensure_system_deps || return "$RC_FAILED"

  # Ignore inherited shell and project Ruby overrides when probing system tools.
  SYSTEM_VERSION=$(RBENV_VERSION=system get_system_ruby_version)
  configure_ruby || return $?

  ((FAILED)) && return "$RC_FAILED"
  ((DID_WORK)) && return "$RC_OK"
  return "$RC_SKIPPED"
}

main "$@"
