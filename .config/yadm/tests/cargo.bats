#!/usr/bin/env bats

load helpers

setup() {
  make_env
  cp "$YADM_SRC/bootstrap.d/03-cargo_crate_installer.sh" "$T/yadm/bootstrap.d/"
  mkdir -p "$T/yadm/files"
  : >"$T/empty-crates.txt"
  unset SYNCOPATED_DISTRO SYNCOPATED_DISTRO_FAMILY SYNCOPATED_FORCE_INTERACTIVE SYNCOPATED_RUSTUP_URL
}

teardown() { cleanup_env; }

@test "header declares needs-sudo for orchestrator pre-authentication" {
  grep -q '^# bootstrap: needs-sudo' "$T/yadm/bootstrap.d/03-cargo_crate_installer.sh"
}

@test "missing cargo on Fedora 44 offers dnf install and installs cargo when accepted" {
  printf 'NAME="Fedora Linux"\nVERSION_ID=44\nID=fedora\n' >"$T/os-release"
  stub dnf 'echo "dnf $*" >>"$T/calls"; exit 0'
  stub sudo 'echo "sudo $*" >>"$T/calls"; if [[ "$1" == "dnf" && "$2" == "install" ]]; then printf "#!/bin/bash\necho \"cargo \$*\" >>\"%s\"\n" "'"$T/calls"'" >"'"$T/bin/cargo"'"; chmod +x "'"$T/bin/cargo"'"; fi; exit 0'
  export SYNCOPATED_OS_RELEASE=$T/os-release
  export SYNCOPATED_FORCE_INTERACTIVE=1
  run bash -c 'printf "Yes\n" | bash "$1" --no-binstall "$2"' _ "$T/yadm/bootstrap.d/03-cargo_crate_installer.sh" "$T/empty-crates.txt"
  [ "$status" -eq 0 ]
  grep -Fxq 'sudo dnf install -y cargo' "$T/calls"
  [[ $output == *"Cargo is not installed. Install Cargo via dnf (Fedora 44)?"* ]]
  [[ $output == *"Cargo installed successfully."* ]]
}

@test "missing cargo on Fedora 44 skips when declined" {
  printf 'NAME="Fedora Linux"\nVERSION_ID=44\nID=fedora\n' >"$T/os-release"
  stub dnf 'echo "dnf $*" >>"$T/calls"; exit 0'
  stub sudo 'echo "sudo $*" >>"$T/calls"; exit 0'
  export SYNCOPATED_OS_RELEASE=$T/os-release
  export SYNCOPATED_FORCE_INTERACTIVE=1
  run bash -c 'printf "No\n" | bash "$1" --no-binstall "$2"' _ "$T/yadm/bootstrap.d/03-cargo_crate_installer.sh" "$T/empty-crates.txt"
  [ "$status" -eq 2 ]
  [ ! -s "$T/calls" ]
  [[ $output == *"Skipping Cargo installation."* ]]
}

@test "missing cargo on Fedora 44 skips without prompting when non-interactive" {
  printf 'NAME="Fedora Linux"\nVERSION_ID=44\nID=fedora\n' >"$T/os-release"
  stub dnf 'echo "dnf $*" >>"$T/calls"; exit 0'
  stub sudo 'echo "sudo $*" >>"$T/calls"; exit 0'
  export SYNCOPATED_OS_RELEASE=$T/os-release
  run bash "$T/yadm/bootstrap.d/03-cargo_crate_installer.sh" --no-binstall "$T/empty-crates.txt" </dev/null
  [ "$status" -eq 2 ]
  [ ! -s "$T/calls" ]
  [[ $output == *"Non-interactive mode: skipping Cargo installation (dnf (Fedora 44))."* ]]
}

@test "missing cargo on AlmaLinux 10 offers rustup install and installs cargo when accepted" {
  printf 'NAME="AlmaLinux"\nVERSION_ID="10.0"\nID="almalinux"\nID_LIKE="rhel centos fedora"\n' >"$T/os-release"
  stub curl 'echo "curl $*" >>"$T/calls"; printf "#!/bin/bash\necho \"rustup-install \$*\" >>\"%s\"\nmkdir -p \"%s/.cargo/bin\"\nprintf \"#!/bin/bash\\necho cargo \\\$* >>\\\"%s\\\"\\n\" >\"%s/.cargo/bin/cargo\"\nchmod +x \"%s/.cargo/bin/cargo\"\n" "'"$T/calls"'" "'"$HOME"'" "'"$T/calls"'" "'"$HOME"'" "'"$HOME"'"'
  stub sh 'exec /bin/sh "$@"'
  export SYNCOPATED_OS_RELEASE=$T/os-release
  export SYNCOPATED_FORCE_INTERACTIVE=1
  export SYNCOPATED_RUSTUP_URL=https://example.invalid/rustup.sh
  run bash -c 'printf "Yes\n" | bash "$1" --no-binstall "$2"' _ "$T/yadm/bootstrap.d/03-cargo_crate_installer.sh" "$T/empty-crates.txt"
  [ "$status" -eq 0 ]
  grep -q 'curl --proto =https --tlsv1.2 -sSf https://example.invalid/rustup.sh' "$T/calls"
  grep -Fxq 'rustup-install -y' "$T/calls"
  [[ $output == *"Cargo is not installed. Install Cargo via rustup (AlmaLinux EL10)?"* ]]
  [[ $output == *"Cargo installed successfully."* ]]
}

@test "missing cargo on AlmaLinux 10 skips when declined" {
  printf 'NAME="AlmaLinux"\nVERSION_ID="10.0"\nID="almalinux"\nID_LIKE="rhel centos fedora"\n' >"$T/os-release"
  stub curl 'echo "curl $*" >>"$T/calls"; exit 0'
  export SYNCOPATED_OS_RELEASE=$T/os-release
  export SYNCOPATED_FORCE_INTERACTIVE=1
  run bash -c 'printf "No\n" | bash "$1" --no-binstall "$2"' _ "$T/yadm/bootstrap.d/03-cargo_crate_installer.sh" "$T/empty-crates.txt"
  [ "$status" -eq 2 ]
  [ ! -s "$T/calls" ]
  [[ $output == *"Skipping Cargo installation."* ]]
}

@test "missing cargo on Fedora 43 skips with rustup hint" {
  printf 'NAME="Fedora Linux"\nVERSION_ID=43\nID=fedora\n' >"$T/os-release"
  export SYNCOPATED_OS_RELEASE=$T/os-release
  export SYNCOPATED_FORCE_INTERACTIVE=1
  run bash "$T/yadm/bootstrap.d/03-cargo_crate_installer.sh" --no-binstall "$T/empty-crates.txt" </dev/null
  [ "$status" -eq 2 ]
  [[ $output == *"https://rustup.rs/"* ]]
}

@test "existing cargo skips offer and proceeds normally" {
  printf 'NAME="Fedora Linux"\nVERSION_ID=44\nID=fedora\n' >"$T/os-release"
  stub cargo 'echo "cargo $*" >>"$T/calls"; exit 0'
  export SYNCOPATED_OS_RELEASE=$T/os-release
  export SYNCOPATED_FORCE_INTERACTIVE=1
  run bash "$T/yadm/bootstrap.d/03-cargo_crate_installer.sh" --no-binstall "$T/empty-crates.txt"
  [ "$status" -eq 0 ]
  [[ $output != *"Install Cargo via"* ]]
}
