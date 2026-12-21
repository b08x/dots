# Shared bats helpers: a throwaway HOME and yadm tree, and stubs on a minimal PATH.

YADM_SRC=$(cd "$BATS_TEST_DIRNAME/.." && pwd)

# make_env: create $T (tree), $HOME, $T/bin (core tools + stubs) and a copy of
# the yadm config under $T/yadm. gum is deliberately not on PATH.
make_env() {
  ORIG_PATH=$PATH
  T=$(mktemp -d)
  export XDG_DATA_HOME=$T/home/.local/share
  export T HOME=$T/home USER=tester XDG_CACHE_HOME=$T/home/.cache
  mkdir -p "$HOME" "$T/bin" "$T/yadm/scripts" "$T/yadm/bootstrap.d"
  local tool path
  for tool in flock bash env sed awk grep cat mktemp date dirname readlink find sort rm mkdir cp id cut basename sleep tput chmod mv touch head tr wc tee stty md5sum ln uname cmp install; do
    path=$(type -P "$tool") && ln -sf "$path" "$T/bin/$tool"
  done
  export PATH=$T/bin
  export SYNCOPATED_NO_ANIM=1
  : >"$T/calls"
  cp "$YADM_SRC/scripts/bootstrap-ui.sh" "$YADM_SRC/scripts/syncopated-theme.sh" "$YADM_SRC/scripts/gum-helpers.sh" "$T/yadm/scripts/"
  cp "$YADM_SRC/scripts/"{kitty-session,bootstrap-events}.sh "$T/yadm/scripts/"
  export XDG_RUNTIME_DIR=$T/run XDG_STATE_HOME=$HOME/.local/state
  unset DISPLAY WAYLAND_DISPLAY
  cp "$YADM_SRC/scripts/"*defaults.sh "$T/yadm/scripts/"
  if [[ -f "$YADM_SRC/scripts/ansible-runner.sh" ]]; then
    cp "$YADM_SRC/scripts/ansible-runner.sh" "$T/yadm/scripts/"
  fi
  return 0
}

# stub NAME BODY: create an executable stub in $T/bin.
stub() {
  printf '#!/bin/bash\n%s\n' "$2" >"$T/bin/$1"
  chmod +x "$T/bin/$1"
}

cleanup_env() {
  PATH=$ORIG_PATH
  rm -rf "$T"
}
