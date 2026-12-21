#!/usr/bin/env bats
# shellcheck disable=SC2016,SC2030,SC2031,SC2314

bats_require_minimum_version 1.5.0

load helpers

setup() {
  make_env
  export DISPLAY=:42 TERM=xterm XDG_SESSION_TYPE=x11
  cp "$YADM_SRC/ws-install.sh" "$T/ws-install.sh"
  chmod +x "$T/ws-install.sh"
}

teardown() {
  cleanup_env
}

# -----------------------------------------------------------------------------
# OS Compatibility Checks
# -----------------------------------------------------------------------------
@test "ws-install: fails fast when OS is not Fedora" {
  cat >"$T/os-release" <<'EOF'
NAME="Ubuntu"
ID=ubuntu
ID_LIKE=debian
VERSION_ID="24.04"
EOF
  export SYNCOPATED_OS_RELEASE="$T/os-release"

  run "$T/ws-install.sh"
  [ "$status" -ne 0 ]
  [[ "$output" =~ "intended for Fedora variants" ]]
}

@test "ws-install: succeeds OS check when ID is fedora" {
  cat >"$T/os-release" <<'EOF'
NAME="Fedora Linux"
ID=fedora
VERSION_ID="41"
EOF
  export SYNCOPATED_OS_RELEASE="$T/os-release"

  stub sudo 'echo "sudo $*" >> "$T/calls"; if [ "$1" = "-v" ]; then exit 0; fi; "$@"'
  stub dnf '
    echo "dnf $*" >> "$T/calls"
    if [ "$1" = "install" ]; then
      printf "#!/bin/bash\necho \"yadm \$*\" >> \"$T/calls\"\n" > "$T/bin/yadm"
      chmod +x "$T/bin/yadm"
    fi
    if [ "$1" = "check-update" ]; then exit 0; fi
    exit 0
  '

  # Non-interactive / pipe execution with ASSUME_YES
  export ASSUME_YES=1
  export DOTS_REPO="https://github.com/b08x/dots.git"

  run bash "$T/ws-install.sh"
  [ "$status" -eq 0 ]
  grep -q "sudo dnf copr enable -y b08x/syncopated" "$T/calls"
  grep -q "sudo dnf install -y yadm uv zsh kitty jq util-linux-script @c-development " "$T/calls"
  grep -q "yadm clone --no-bootstrap https://github.com/b08x/dots.git" "$T/calls"
  grep -q "yadm bootstrap" "$T/calls"
}

# -----------------------------------------------------------------------------
# DNF Flow & Update Handling
# -----------------------------------------------------------------------------
@test "ws-install: installs updates and offers reboot when check-update returns 100" {
  export SYNCOPATED_INSTALLER_UPDATES=1
  cat >"$T/os-release" <<'EOF'
ID=fedora
VERSION_ID="41"
EOF
  export SYNCOPATED_OS_RELEASE="$T/os-release"

  stub sudo 'echo "sudo $*" >> "$T/calls"; if [ "$1" = "-v" ]; then exit 0; fi; "$@"'
  stub dnf 'echo "dnf $*" >> "$T/calls"; if [ "$1" = "check-update" ]; then exit 100; fi; exit 0'
  stub yadm 'echo "yadm $*" >> "$T/calls"; exit 0'
  stub systemctl 'echo "systemctl $*" >> "$T/calls"; exit 0'

  export ASSUME_YES=1
  export DOTS_REPO="https://github.com/b08x/dots.git"

  run bash "$T/ws-install.sh"
  [ "$status" -eq 0 ]
  grep -q "sudo dnf update -y" "$T/calls"
  grep -q "systemctl reboot" "$T/calls"
}

# -----------------------------------------------------------------------------
# DOTS_REPO Override and Existing Repo Skip
# -----------------------------------------------------------------------------
@test "ws-install: honors custom DOTS_REPO environment variable" {
  cat >"$T/os-release" <<'EOF'
ID=fedora
VERSION_ID="41"
EOF
  export SYNCOPATED_OS_RELEASE="$T/os-release"

  stub sudo 'echo "sudo $*" >> "$T/calls"; if [ "$1" = "-v" ]; then exit 0; fi; "$@"'
  stub dnf 'echo "dnf $*" >> "$T/calls"; if [ "$1" = "check-update" ]; then exit 0; fi; exit 0'
  stub yadm 'echo "yadm $*" >> "$T/calls"; exit 0'

  export ASSUME_YES=1
  export DOTS_REPO="https://github.com/custom/my-dots.git"

  run bash "$T/ws-install.sh"
  [ "$status" -eq 0 ]
  grep -q "yadm clone --no-bootstrap https://github.com/custom/my-dots.git" "$T/calls"
}

@test "ws-install: skips clone when yadm repo already exists" {
  cat >"$T/os-release" <<'EOF'
ID=fedora
VERSION_ID="41"
EOF
  export SYNCOPATED_OS_RELEASE="$T/os-release"
  mkdir -p "$HOME/.local/share/yadm/repo.git"

  stub sudo 'echo "sudo $*" >> "$T/calls"; if [ "$1" = "-v" ]; then exit 0; fi; "$@"'
  stub dnf 'echo "dnf $*" >> "$T/calls"; if [ "$1" = "check-update" ]; then exit 0; fi; exit 0'
  stub yadm 'echo "yadm $*" >> "$T/calls"; exit 0'

  export ASSUME_YES=1
  export DOTS_REPO="https://github.com/b08x/dots.git"

  run bash "$T/ws-install.sh"
  [ "$status" -eq 0 ]
  [[ "$output" =~ "Yadm dotfiles repo already initialized" ]]
  run ! grep -q "yadm clone" "$T/calls"
}

# -----------------------------------------------------------------------------
# Pipe execution: curl ... | sh simulation
# -----------------------------------------------------------------------------
@test "ws-install: runs cleanly when piped into sh / bash from stdin" {
  cat >"$T/os-release" <<'EOF'
ID=fedora
VERSION_ID="41"
EOF
  export SYNCOPATED_OS_RELEASE="$T/os-release"

  stub sudo 'echo "sudo $*" >> "$T/calls"; if [ "$1" = "-v" ]; then exit 0; fi; "$@"'
  stub dnf 'echo "dnf $*" >> "$T/calls"; if [ "$1" = "check-update" ]; then exit 0; fi; exit 0'
  stub yadm 'echo "yadm $*" >> "$T/calls"; exit 0'

  export ASSUME_YES=1
  export DOTS_REPO="https://github.com/b08x/dots.git"

  run bash -c "cat '$T/ws-install.sh' | bash"
  [ "$status" -eq 0 ]
  grep -q "yadm clone --no-bootstrap" "$T/calls"
}

# -----------------------------------------------------------------------------
# Atomic / rpm-ostree Flow
# -----------------------------------------------------------------------------
@test "ws-install: configures copr repo file and rpm-ostree when running on Atomic variant" {
  cat >"$T/os-release" <<'EOF'
ID=fedora
VARIANT="Silverblue"
VERSION_ID="41"
EOF
  export SYNCOPATED_OS_RELEASE="$T/os-release"

  stub sudo 'echo "sudo $*" >> "$T/calls"; if [ "$1" = "-v" ]; then exit 0; fi; "$@"'
  stub zsh 'exit 0'
  stub rpm-ostree '
    echo "rpm-ostree $*" >> "$T/calls"
    if [ "$1" = "status" ]; then exit 0; fi
    if [ "$1" = "install" ]; then
      printf "#!/bin/bash\necho \"yadm \$*\" >> \"$T/calls\"\n" > "$T/bin/yadm"
      chmod +x "$T/bin/yadm"
      exit 0
    fi
    if [ "$1" = "upgrade" ] && [ "$2" = "--check" ]; then
      echo "No upgrade available"
      exit 0
    fi
    exit 0
  '
  stub curl 'echo "curl $*" >> "$T/calls"; exit 0'

  export ASSUME_YES=1
  export DOTS_REPO="https://github.com/b08x/dots.git"

  run bash "$T/ws-install.sh"
  [ "$status" -eq 0 ]
  grep -q "rpm-ostree status" "$T/calls"
  grep -q "curl.*coprs/b08x/syncopated/repo/fedora-41" "$T/calls"
  grep -q "rpm-ostree install --idempotent --apply-live yadm uv kitty jq util-linux-script @c-development " "$T/calls"
  grep -q "yadm clone --no-bootstrap" "$T/calls"
}

@test "AlmaLinux prepares CRB and EPEL and installs only missing prerequisites" {
  printf 'ID=almalinux\nVERSION_ID=9.6\n' >"$T/os-release"
  export SYNCOPATED_OS_RELEASE="$T/os-release" ASSUME_YES=1 DOTS_REPO=https://example.org/dots
  stub sudo '[[ "$1" == -v ]] || "$@"'
  stub dnf 'echo "dnf $*" >>"$T/calls"'
  stub yadm 'echo "yadm $*" >>"$T/calls"'
  stub zsh 'true'
  run bash "$T/ws-install.sh"
  [ "$status" -eq 0 ]
  grep -Fxq 'dnf install -y dnf-plugins-core epel-release' "$T/calls"
  grep -Fxq 'dnf config-manager --set-enabled crb' "$T/calls"
  grep -Fq 'dnf install -y uv kitty jq util-linux @c-development ' "$T/calls"
  grep -Fxq 'yadm bootstrap' "$T/calls"
  ! grep -q 'check-update' "$T/calls"
}

@test "existing Fedora with all commands avoids clone, repository changes and upgrades" {
  printf 'ID=fedora\n' >"$T/os-release"
  export SYNCOPATED_OS_RELEASE="$T/os-release" ASSUME_YES=1
  mkdir -p "$XDG_DATA_HOME/yadm/repo.git"
  stub sudo '[[ "$1" == -v ]] || "$@"'
  stub dnf5 'echo "dnf5 $*" >>"$T/calls"'
  stub uv true
  stub zsh true
  stub kitty true
  stub jq true
  stub script true
  stub yadm 'echo "yadm $*" >>"$T/calls"'
  run bash "$T/ws-install.sh"
  [ "$status" -eq 0 ]
  [ "$(cat "$T/calls")" = 'yadm bootstrap' ]
}

@test "text console with stale display variables installs without Kitty or script" {
  printf 'ID=fedora\n' >"$T/os-release"
  export SYNCOPATED_OS_RELEASE="$T/os-release" ASSUME_YES=1 TERM=linux XDG_SESSION_TYPE=tty
  mkdir -p "$XDG_DATA_HOME/yadm/repo.git"
  stub sudo '[[ "$1" == -v ]] || "$@"'
  stub dnf 'echo "dnf $*" >>"$T/calls"'
  stub yadm 'echo "yadm $*" >>"$T/calls"'
  run bash "$T/ws-install.sh"
  [ "$status" -eq 0 ]
  grep -Fq 'dnf install -y uv zsh jq @c-development' "$T/calls"
  ! grep -Eq 'kitty|util-linux-script' "$T/calls"
  grep -Fxq 'yadm bootstrap' "$T/calls"
}
