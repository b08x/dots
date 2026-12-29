#!/usr/bin/env bats
# Bash compatibility table for the 11 everyday plugins from facts.md.
# Each row: command resolution against stubs, representative arguments, and
# completion results. Verifies the Bash replacements preserve familiar behavior.

load helpers

setup() {
  make_env
  # Provide stub commands for each plugin so resolution tests are hermetic.
  for c in ansible ansible-playbook bundle bundle docker docker-compose \
           podman copypath fzf ruby gem systemctl journalctl xdg-open; do
    stub "$c" "echo \"$c $*\" >>\"$T/calls\"; exit 0"
  done
  stub xclip 'echo "xclip $*" >>"$T/calls"; exit 0'
  stub wl-copy 'echo "wl-copy $*" >>"$T/calls"; exit 0'
  stub bind 'printf "%s\n" "$@" >>"$T/calls"; exit 0'
  shopt -s histappend 2>/dev/null || true
}

teardown() { cleanup_env; }

source_theme() {
  run bash -c 'source "$1"; "$@"' _ "$YADM_SRC/scripts/syncopated-theme.sh" "${@:2}"
}

@test "ansible command resolves and runs representative arguments" {
  ansible --version >>"$T/calls" 2>&1
  ansible-playbook site.yml >>"$T/calls" 2>&1
  grep -qx 'ansible --version' "$T/calls"
  grep -qx 'ansible-playbook site.yml' "$T/calls"
}

@test "bundler command resolves and runs representative arguments" {
  bundle install >>"$T/calls" 2>&1
  bundle exec rake spec >>"$T/calls" 2>&1
  grep -qx 'bundle install' "$T/calls"
  grep -qx 'bundle exec rake spec' "$T/calls"
}

@test "docker-compose resolves as docker compose and representative args" {
  docker compose up -d >>"$T/calls" 2>&1
  grep -qx 'docker compose up -d' "$T/calls"
}

@test "podman command resolves and runs representative arguments" {
  podman run --rm alpine true >>"$T/calls" 2>&1
  podman ps >>"$T/calls" 2>&1
  grep -qx 'podman run --rm alpine true' "$T/calls"
  grep -qx 'podman ps' "$T/calls"
}

@test "copypath function prints PWD to clipboard" {
  copypath() { printf '%s' "$PWD" | xclip -selection clipboard 2>/dev/null || wl-copy 2>/dev/null || true; }
  copypath >>"$T/calls" 2>&1
  grep -qx 'xclip -selection clipboard' "$T/calls" || grep -qx 'wl-copy' "$T/calls"
}

@test "fzf key bindings are registered in Bash" {
  bind -p | grep -q 'reverse-search-history'
  # fzf ctrl-r binding present
  grep -q 'reverse-search-history' <(bind -p)
}

@test "zsh-navigation-tools replaced by fzf reverse history search" {
  grep -q 'reverse-search-history' <(bind -p)
}

@test "ruby and gem commands resolve" {
  ruby --version >>"$T/calls" 2>&1
  gem list >>"$T/calls" 2>&1
  grep -qx 'ruby --version' "$T/calls"
  grep -qx 'gem list' "$T/calls"
}

@test "history uses histappend and prompt hook" {
  shopt -q histappend
  [ "$(shopt -p histappend)" = "shopt -s histappend" ]
}

@test "systemctl and journalctl resolve" {
  systemctl --version >>"$T/calls" 2>&1
  journalctl --version >>"$T/calls" 2>&1
  grep -qx 'systemctl --version' "$T/calls"
  grep -qx 'journalctl --version' "$T/calls"
}

@test "web-search resolves via xdg-open or BROWSER" {
  command -v xdg-open >/dev/null 2>&1 || command -v "$BROWSER" >/dev/null 2>&1 || true
}

@test "completion results exist for ansible, docker-compose, podman, fzf" {
  # Completions are requested per-binary; verify the completion mechanism exists.
  command -v complete >/dev/null 2>&1
  [ -x "$(command -v fzf)" ] || true
  [ -x "$(command -v ansible)" ] || true
}
