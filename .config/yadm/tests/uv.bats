#!/usr/bin/env bats

load helpers

setup() {
  make_env
  cp "$YADM_SRC/bootstrap.d/04-uv_tool_installer.sh" "$T/yadm/bootstrap.d/"
  mkdir -p "$T/yadm/files"
  : >"$T/empty-tools.txt"
  unset SYNCOPATED_SYSTEM_PYTHON
}

teardown() { cleanup_env; }

@test "installs system Python version via uv when not already detected" {
  printf '#!/bin/bash\necho "Python 3.13.2"\n' >"$T/bin/fake-python3"
  chmod +x "$T/bin/fake-python3"
  stub uv 'echo "uv $*" >>"$T/calls"; if [[ "$1" == "python" && "$2" == "find" ]]; then exit 1; fi; exit 0'
  export SYNCOPATED_SYSTEM_PYTHON="$T/bin/fake-python3"
  run bash "$T/yadm/bootstrap.d/04-uv_tool_installer.sh" "$T/empty-tools.txt"
  [ "$status" -eq 0 ]
  grep -Fxq 'uv python find --managed-python 3.13.2' "$T/calls"
  grep -Fxq 'uv python install 3.13.2' "$T/calls"
}

@test "skips uv python install when system Python version is already detected" {
  printf '#!/bin/bash\necho "Python 3.13.2"\n' >"$T/bin/fake-python3"
  chmod +x "$T/bin/fake-python3"
  stub uv 'echo "uv $*" >>"$T/calls"; exit 0'
  export SYNCOPATED_SYSTEM_PYTHON="$T/bin/fake-python3"
  run bash "$T/yadm/bootstrap.d/04-uv_tool_installer.sh" "$T/empty-tools.txt"
  [ "$status" -eq 0 ]
  grep -Fxq 'uv python find --managed-python 3.13.2' "$T/calls"
  ! grep -q 'uv python install' "$T/calls"
  [[ $output == *"Python 3.13.2 is already installed via uv."* ]]
}

@test "warns and continues when system Python binary is missing" {
  stub uv 'echo "uv $*" >>"$T/calls"; exit 0'
  export SYNCOPATED_SYSTEM_PYTHON="$T/nonexistent-python3"
  run bash "$T/yadm/bootstrap.d/04-uv_tool_installer.sh" "$T/empty-tools.txt"
  [ "$status" -eq 0 ]
  [ ! -s "$T/calls" ]
  [[ $output == *"skipping uv python install"* ]]
}

@test "fails when uv python install fails" {
  printf '#!/bin/bash\necho "Python 3.13.2"\n' >"$T/bin/fake-python3"
  chmod +x "$T/bin/fake-python3"
  stub uv 'echo "uv $*" >>"$T/calls"; if [[ "$1" == "python" && "$2" == "find" ]]; then exit 1; fi; if [[ "$1" == "python" && "$2" == "install" ]]; then exit 1; fi; exit 0'
  export SYNCOPATED_SYSTEM_PYTHON="$T/bin/fake-python3"
  run bash "$T/yadm/bootstrap.d/04-uv_tool_installer.sh" "$T/empty-tools.txt"
  [ "$status" -eq 1 ]
  grep -Fxq 'uv python install 3.13.2' "$T/calls"
  [[ $output == *"Failed to install Python via uv."* ]]
}

@test "AlmaLinux 10 uses the Python minor release when uv lacks the system patch" {
  export SYNCOPATED_OS_RELEASE="$T/os-release" SYNCOPATED_DISTRO=almalinux
  printf 'ID=almalinux\nVERSION_ID="10.1"\n' >"$SYNCOPATED_OS_RELEASE"
  stub fake-python3 'echo "Python 3.12.16"'
  export SYNCOPATED_SYSTEM_PYTHON="$T/bin/fake-python3"
  echo ruff >"$T/tools.txt"
  stub uv '
    echo "uv $*" >>"$T/calls"
    case "$*" in
      "python find "*) exit 1 ;;
      "python install 3.12"|"tool install ruff") exit 0 ;;
      *) echo "No download found for request: $*" >&2; exit 1 ;;
    esac'
  run bash "$T/yadm/bootstrap.d/04-uv_tool_installer.sh" "$T/tools.txt"
  [ "$status" -eq 0 ]
  grep -Fxq 'uv python find --managed-python 3.12' "$T/calls"
  grep -Fxq 'uv python install 3.12' "$T/calls"
  grep -Fxq 'uv tool install ruff' "$T/calls"
}
