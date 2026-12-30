#!/usr/bin/env bats

load helpers

setup() {
  make_env
  cp "$YADM_SRC/bootstrap" "$T/yadm/"
  mkdir -p "$T/yadm/files"
  cp "$YADM_SRC/files/bootstrap-system-packages-almalinux10.sed" "$T/yadm/files/"
  if [[ -f "$YADM_SRC/files/bootstrap-system-packages.txt" ]]; then
    cp "$YADM_SRC/files/bootstrap-system-packages.txt" "$T/yadm/files/"
  fi
  printf 'NAME="Fedora Linux"\nVERSION_ID=43\n' >"$T/os-release"
  export SYNCOPATED_OS_RELEASE=$T/os-release
  printf '/usr/bin/zsh' >"$T/shell"
  stub yadm 'echo "yadm $*" >>"$T/calls"; exit 0'
  stub sudo 'echo "sudo $*" >>"$T/calls"; exit 0'
  stub getent 'echo "tester:x:1000:1000::/home/tester:$(cat "$T/shell")"'
  stub zsh 'true'
  stub j2 'true'
  stub uv 'echo "uv $*" >>"$T/calls"'
  add_script 10-one.sh 0
}
teardown() { cleanup_env; }

# add_script NAME RC: a bootstrap.d script that records its run and returns RC.
add_script() {
  printf '#!/bin/bash\necho "script %s" >>"%s/calls"\nexit %s\n' "$1" "$T" "$2" >"$T/yadm/bootstrap.d/$1"
  chmod +x "$T/yadm/bootstrap.d/$1"
}

run_bootstrap() { run bash "$T/yadm/bootstrap" </dev/null; }

# line_of PATTERN: line number of the first output line matching PATTERN.
line_of() { grep -n -- "$1" <<<"$output" | head -1 | cut -d: -f1; }

@test "shows the logo caption, the OS banner and the step list" {
  run_bootstrap
  [ "$status" -eq 0 ]
  [[ $output == *"user configuration · yadm bootstrap"* ]]
  [[ $output == *"Fedora Linux 43"* ]]
  for step in preflight shell decrypt alternates one; do
    [[ $output == *"$step ("* ]]
  done
}

@test "runs preflight, decrypt and alt in order" {
  run_bootstrap
  [ "$status" -eq 0 ]
  d=$(grep -n '^yadm decrypt' "$T/calls" | cut -d: -f1)
  a=$(grep -n '^yadm alt' "$T/calls" | cut -d: -f1)
  s=$(grep -n '^yadm status' "$T/calls" | cut -d: -f1)
  [ "$s" -lt "$d" ]
  [ "$d" -lt "$a" ]
}

@test "bootstrap.d scripts run after the built-in steps, in name order" {
  add_script 20-two.sh 0
  run_bootstrap
  a=$(grep -n '^yadm alt' "$T/calls" | cut -d: -f1)
  one=$(grep -n '^script 10-one' "$T/calls" | cut -d: -f1)
  two=$(grep -n '^script 20-two' "$T/calls" | cut -d: -f1)
  [ "$a" -lt "$one" ]
  [ "$one" -lt "$two" ]
}

@test "skips the shell step when the login shell is zsh" {
  run_bootstrap
  ! grep -q '^sudo usermod' "$T/calls"
  [[ $output == *"- shell (skipped)"* ]]
}

@test "runs usermod -s when the login shell is not zsh" {
  printf '/bin/bash' >"$T/shell"
  run_bootstrap
  grep -q '^sudo usermod -s .*zsh tester' "$T/calls"
  [[ $output == *"✓ shell (ok)"* ]]
}

@test "a failing script is marked failed, exits 1 and later scripts still run" {
  add_script 20-bad.sh 1
  add_script 30-after.sh 0
  run_bootstrap
  [ "$status" -eq 1 ]
  grep -q '^script 30-after' "$T/calls"
  [[ $output == *"✗ bad (failed)"* ]]
  [[ $output == *"✓ after (ok)"* ]]
}

@test "a script returning 2 is skipped and does not fail bootstrap" {
  add_script 20-skip.sh 2
  run_bootstrap
  [ "$status" -eq 0 ]
  [[ $output == *"- skip (skipped)"* ]]
}

@test "the final report lists every step and a summary" {
  add_script 20-bad.sh 1
  run_bootstrap
  for step in preflight shell decrypt alternates one bad; do
    [[ $output == *"$step ("* ]]
  done
  [[ $output == *"Bootstrap finished with failures: "* ]]
  [[ $output == *"1 failed"* ]]
}

@test "the mid-run completion line and removed features are gone" {
  run_bootstrap
  [[ $output != *"Bootstrap complete"* ]]
  [[ $output != *"fastfetch"* ]]
  [[ $output != *"End."* ]]
  ! grep -qE 'get_environment_variables' "$YADM_SRC/bootstrap"
}

@test "a failed decrypt is marked failed and the later steps still run" {
  stub yadm 'echo "yadm $*" >>"$T/calls"; [ "$1" = decrypt ] && exit 1; exit 0'
  run_bootstrap
  [ "$status" -eq 1 ]
  grep -q '^yadm alt' "$T/calls"
  [[ $output == *"✗ decrypt (failed)"* ]]
}

@test "step states are logged to ~/.bootstrap.log" {
  add_script 20-bad.sh 1
  run_bootstrap
  grep -q ' bad failed$' "$HOME/.bootstrap.log"
  grep -q ' one ok$' "$HOME/.bootstrap.log"
}

@test "drift without a terminal backs up and proceeds without prompting" {
  printf 'x\n' >"$HOME/.zshrc"
  stub yadm 'echo "yadm $*" >>"$T/calls"; [ "$1" = status ] && echo " M .zshrc"; exit 0'
  run_bootstrap
  [ "$status" -eq 0 ]
  [[ $output == *"Backup completed"* ]]
}

# --- interactive failure prompt, driven through a pty ------------------------

# run_pty ANSWERS: run bootstrap on a pty, feeding ANSWERS to the prompt.
run_pty() {
  local script_bin
  script_bin=$(PATH=$ORIG_PATH type -P script) || skip "script(1) not available"
  ln -sf "$script_bin" "$T/bin/script"
  run bash -c 'printf "%b" "$1" | script -qec "bash $2 --all" /dev/null' _ "$1" "$T/yadm/bootstrap"
}

@test "retry reruns a failed step" {
  printf '#!/bin/bash\necho "script flaky" >>"%s/calls"\n[ "$(grep -c "script flaky" "%s/calls")" -ge 2 ]\n' "$T" "$T" >"$T/yadm/bootstrap.d/20-flaky.sh"
  chmod +x "$T/yadm/bootstrap.d/20-flaky.sh"
  run_pty '1\n'
  [ "$(grep -c 'script flaky' "$T/calls")" -eq 2 ]
  [ "$status" -eq 0 ]
  [[ $output == *"flaky (ok)"* ]]
}

@test "skip marks the step failed and continues" {
  add_script 20-bad.sh 1
  add_script 30-after.sh 0
  run_pty '2\n'
  [ "$status" -eq 1 ]
  grep -q '^script 30-after' "$T/calls"
  [[ $output == *"bad (failed)"* ]]
}

@test "abort stops with the report and skips the remaining steps" {
  add_script 20-bad.sh 1
  add_script 30-after.sh 0
  run_pty '3\n'
  [ "$status" -eq 1 ]
  ! grep -q '^script 30-after' "$T/calls"
  [[ $output == *"Bootstrap finished with failures"* ]]
  [[ $output == *"after (pending)"* ]]
}

@test "the final step list is drawn once, not repeated by the report" {
  run_bootstrap
  [ "$status" -eq 0 ]
  [ "$(grep -c 'one (ok)' <<<"$output")" -eq 1 ]
}

@test "bootstrap scripts follow the expected execution order" {
  names=$(find "$YADM_SRC/bootstrap.d" -maxdepth 1 -type f -executable -printf '%f\n' | sort)
  [ "$names" = "01-sudoers.sh
02-zsh.sh
03-cargo_crate_installer.sh
04-uv_tool_installer.sh
05-ruby.sh
10-ansible.sh
20-install-user-flatpaks.sh
21-obsidian-flatpak-setup.sh
30-vs_vode_extension_installer.sh" ]
}

@test "needs-sudo correctly detects the consolidated ansible step" {
  grep -q '^# bootstrap: needs-sudo' "$YADM_SRC/bootstrap.d/10-ansible.sh"
}

# --- step selection ----------------------------------------------------------

# run_menu ANSWER: run bootstrap as on a terminal, answering the plain menu.
run_menu() { run bash -c 'printf "%b" "$1" | SYNCOPATED_FORCE_INTERACTIVE=1 bash "$2"' _ "$1" "$T/yadm/bootstrap"; }

@test "--only runs just the named step and reports the rest as not run" {
  run bash "$T/yadm/bootstrap" --only one </dev/null
  [ "$status" -eq 0 ]
  grep -q '^script 10-one' "$T/calls"
  ! grep -q '^yadm decrypt' "$T/calls"
  [[ $output == *"shell (pending)"* ]]
  [[ $output == *"not run"* ]]
}

@test "--only with an unknown step exits 2 and lists the valid steps" {
  run bash "$T/yadm/bootstrap" --only nope </dev/null
  [ "$status" -eq 2 ]
  [[ $output == *"Unknown step(s): nope"* ]]
  [[ $output == *"preflight shell decrypt alternates one"* ]]
  ! grep -q '^script' "$T/calls"
}

@test "--all runs every step on a terminal without the menu" {
  run bash -c 'SYNCOPATED_FORCE_INTERACTIVE=1 bash "$1" --all </dev/null' _ "$T/yadm/bootstrap"
  [ "$status" -eq 0 ]
  [[ $output != *"Select the steps to run"* ]]
  grep -q '^yadm decrypt' "$T/calls"
  grep -q '^script 10-one' "$T/calls"
}

@test "without a terminal there is no menu and every step runs" {
  run_bootstrap
  [[ $output != *"Select the steps to run"* ]]
  grep -q '^yadm decrypt' "$T/calls"
}

@test "the menu lists every step by its readable name" {
  run_menu '\n'
  for label in Preflight Shell Decrypt Alternates One; do
    [[ $output == *") $label"* ]]
  done
}

@test "an empty menu answer keeps every step selected" {
  run_menu '\n'
  [ "$status" -eq 0 ]
  grep -q '^yadm decrypt' "$T/calls"
  grep -q '^script 10-one' "$T/calls"
}

@test "menu numbers pick steps, which run in their normal order" {
  run_menu '5 3\n'
  [ "$status" -eq 0 ]
  d=$(grep -n '^yadm decrypt' "$T/calls" | cut -d: -f1)
  one=$(grep -n '^script 10-one' "$T/calls" | cut -d: -f1)
  [ "$d" -lt "$one" ]
  ! grep -q '^yadm alt' "$T/calls"
  [[ $output == *"alternates (pending)"* ]]
}

@test "selecting nothing prints a message and exits 0" {
  run bash -c 'SYNCOPATED_FORCE_INTERACTIVE=1 bash "$1" </dev/null' _ "$T/yadm/bootstrap"
  [ "$status" -eq 0 ]
  [[ $output == *"nothing selected"* ]]
  ! grep -q '^script' "$T/calls"
}

@test "sudo -v runs once before the steps when a selected step needs sudo" {
  run_menu '2 5\n'
  [ "$(grep -c '^sudo -v' "$T/calls")" -eq 1 ]
}

@test "sudo -v is skipped when no selected step needs it" {
  run_menu '5\n'
  ! grep -q '^sudo -v' "$T/calls"
}

@test "a script marked needs-sudo triggers sudo -v" {
  printf '#!/bin/bash\n# bootstrap: needs-sudo\nexit 0\n' >"$T/yadm/bootstrap.d/20-priv.sh"
  chmod +x "$T/yadm/bootstrap.d/20-priv.sh"
  run_menu '6\n'
  [ "$(grep -c '^sudo -v' "$T/calls")" -eq 1 ]
}

@test "sudo -v is not run without a terminal" {
  run_bootstrap
  ! grep -q '^sudo -v' "$T/calls"
}

@test "bootstrap orchestrator logs lifecycle events and step states to systemd-cat" {
  stub systemd-cat 'echo "systemd-cat $*" >>"$T/calls"; cat >>"$T/systemd_cat_in"; exit 0'
  run_bootstrap
  [ "$status" -eq 0 ]
  grep -q 'systemd-cat -t yadm-bootstrap -p notice' "$T/calls"
  grep -q 'Bootstrap script started' "$T/systemd_cat_in"
  grep -q 'Detected distribution: fedora (family: redhat)' "$T/systemd_cat_in"
  grep -q 'Detected desktop environment:' "$T/systemd_cat_in"
  grep -q 'Bootstrap finished' "$T/systemd_cat_in"
  grep -q 'one ok' "$T/systemd_cat_in"
}

@test "bootstrap-system-packages.txt holds the bootstrap prerequisites" {
  for p in ansible-core ansible-collection-community-general ansible-collection-ansible-posix \
           ansible-collection-ansible-utils python3-rich python3-pyyaml; do
    grep -qx "$p" "$YADM_SRC/files/bootstrap-system-packages.txt"
  done
}

@test "AlmaLinux 10 passes Development Tools as one argument and skips unavailable packages" {
  printf 'ID="almalinux"\nVERSION_ID="10.1"\n' >"$T/os-release"
  stub dnf 'exit 0'
  stub rpm 'exit 1'
  stub sudo 'printf "%s\n" "$@" >>"$T/args"'

  run_bootstrap
  [ "$status" -eq 0 ]
  grep -Fxq '@Development Tools' "$T/args"
  grep -Fxq ansible-core "$T/args"
  ! grep -Exq '@c-development|@development-tools|eza|zoxide' "$T/args"
}

@test "ensure_system_packages installs missing packages via sudo dnf -y install when missing" {
  stub dnf 'echo "dnf $*" >>"$T/calls"; exit 0'
  stub rpm 'echo "rpm $*" >>"$T/calls"; exit 1'

  run_bootstrap
  [ "$status" -eq 0 ]
  mapfile -t packages < <(grep -v "^#" "$T/yadm/files/bootstrap-system-packages.txt")
  grep -Fxq "sudo dnf -y install ${packages[*]}" "$T/calls"
  [[ $output == *"System packages installed"* ]]
}

@test "ensure_system_packages skips dnf install when all packages are already installed" {
  stub dnf 'echo "dnf $*" >>"$T/calls"; exit 0'
  stub rpm 'echo "rpm $*" >>"$T/calls"; exit 0'

  run_bootstrap
  [ "$status" -eq 0 ]
  ! grep -q 'dnf -y install' "$T/calls"
}

@test "ensure_system_packages installs only the missing subset of packages" {
  stub dnf 'echo "dnf $*" >>"$T/calls"; exit 0'
  stub rpm '
    echo "rpm $*" >>"$T/calls"
    if [ "$2" = "python3-rich" ] || [ "$2" = "python3-pyyaml" ]; then
      exit 0
    fi
    exit 1
  '

  run_bootstrap
  [ "$status" -eq 0 ]
  grep -q "sudo dnf -y install .*ansible-core" "$T/calls"
  ! grep -E '^sudo dnf -y install.*(^|[[:space:]])python3-rich([[:space:]]|$)' "$T/calls"
  ! grep -E '^sudo dnf -y install.*(^|[[:space:]])python3-pyyaml([[:space:]]|$)' "$T/calls"
}

@test "ensure_system_packages stops when dnf install fails" {
  stub sudo 'echo "sudo $*" >>"$T/calls"; exit 1'
  stub dnf 'echo "dnf $*" >>"$T/calls"; exit 1'
  stub rpm 'echo "rpm $*" >>"$T/calls"; exit 1'

  run_bootstrap
  [ "$status" -eq 1 ]
  [[ $output == *"Failed to install system packages"* ]]
}

@test "--skip-packages skips system package check" {
  stub dnf 'echo "dnf $*" >>"$T/calls"; exit 0'
  stub rpm 'echo "rpm $*" >>"$T/calls"; exit 1'

  run bash "$T/yadm/bootstrap" --skip-packages </dev/null
  [ "$status" -eq 0 ]
  ! grep -q 'dnf -y install' "$T/calls"
}

@test "SYNCOPATED_SKIP_PACKAGES=1 skips system package check" {
  stub dnf 'echo "dnf $*" >>"$T/calls"; exit 0'
  stub rpm 'echo "rpm $*" >>"$T/calls"; exit 1'

  SYNCOPATED_SKIP_PACKAGES=1 run_bootstrap
  [ "$status" -eq 0 ]
  ! grep -q 'dnf -y install' "$T/calls"
}

@test "sudoers requires explicit selection even with --all" {
  add_script 01-sudoers.sh 0
  run bash "$T/yadm/bootstrap" --all </dev/null
  [ "$status" -eq 0 ]
  ! grep -q sudoers "$T/calls"
  run bash "$T/yadm/bootstrap" --only sudoers </dev/null
  [ "$status" -eq 0 ]
  grep -q sudoers "$T/calls"
}

@test "tool steps read manifests, skip missing cargo and run uv before Ansible" {
  cp "$YADM_SRC"/bootstrap.d/*installer.sh "$T/yadm/bootstrap.d/"
  cp "$YADM_SRC"/files/{uv-tools,cargo-crates,default-vscode-extensions}.txt "$T/yadm/files/"
  add_script 10-ansible.sh 0
  add_script 20-install-user-flatpaks.sh 0
  stub code 'echo "code $*" >>"$T/calls"'
  run bash "$T/yadm/bootstrap" --all </dev/null
  [ "$status" -eq 0 ]
  grep -Fq 'uv tool install marker-pdf[full]' "$T/calls"
  grep -Fq 'code --install-extension ms-python.python' "$T/calls"
  [[ $(cat "$T/calls") == *'uv tool install'*10-ansible.sh*install-user-flatpaks*'code --install-extension'* ]]
}

@test "--overview does not provision, log, or prompt with an unknown desktop" {
  export SYNCOPATED_FORCE_INTERACTIVE=1 XDG_CURRENT_DESKTOP=unknown DESKTOP_SESSION=unknown
  unset SYNCOPATED_DESKTOP
  run bash "$T/yadm/bootstrap" --overview </dev/null
  [ "$status" -eq 0 ]
  [[ $output == *'Desktop: shell'*Hermes-Agent* ]]
  [[ $output != *'Select desktop'* ]]
  [ ! -s "$T/calls" ]
  [ ! -e "$HOME/.bootstrap.log" ]
}

@test "overview gives Fastfetch the Syncopated mark and a dedicated config" {
  cp "$YADM_SRC/files/fastfetch.jsonc" "$T/yadm/files/"
  stub fastfetch 'printf "%s\n" "$@" > "$T/fetch"; echo "System snapshot"'
  COLUMNS=80 run bash "$T/yadm/bootstrap" --overview
  [ "$status" -eq 0 ]
  grep -Fxq "$T/yadm/files/fastfetch.jsonc" "$T/fetch"
  grep -Fxq -- '--data-raw' "$T/fetch"
  grep -Fq 'Il' "$T/fetch"
  [[ $output == *"System snapshot"*Hermes-Agent* ]]
  [[ $output != *$'\e'* ]]
}

@test "overview stays usable when Fastfetch fails or space is limited" {
  cp "$YADM_SRC/files/fastfetch.jsonc" "$T/yadm/files/"
  stub fastfetch 'echo attempted >>"$T/calls"; echo broken; exit 1'
  COLUMNS=80 run bash "$T/yadm/bootstrap" --overview
  [ "$status" -eq 0 ]
  [[ $output == *Hermes-Agent* && $output != *broken* ]]
  COLUMNS=42 run bash "$T/yadm/bootstrap" --overview
  [ "$status" -eq 0 ]
  [[ $output == *Hermes-Agent* ]]
  [ "$(grep -c attempted "$T/calls")" -eq 1 ]
}

@test "interactive bootstrap shows the dots placeholder and preserves origin on Enter" {
  unset DOTS_REPO
  run_menu '5\n\n'
  [ "$status" -eq 0 ]
  [[ $output == *"Yadm repository URL"*"https://github.com/b08x/dots.git"* ]]
  ! grep -q '^yadm remote set-url' "$T/calls"
}

@test "interactive bootstrap applies an entered yadm origin" {
  unset DOTS_REPO
  run_menu '5\nhttps://example.org/custom.git\n'
  [ "$status" -eq 0 ]
  grep -Fxq 'yadm remote set-url -- origin https://example.org/custom.git' "$T/calls"
}

@test "terminal wizard checks packages asynchronously and runs just the selected step" {
  local recorder
  recorder=$(PATH="$ORIG_PATH" type -P script) || skip "requires util-linux script"
  unset NO_COLOR DOTS_REPO
  export TERM=xterm-256color LC_ALL=C.UTF-8 SYNCOPATED_DESKTOP=sway
  stub dnf 'exit 0'
  stub hostname 'echo tester'
  printf 'alpha\nbeta\n' >"$T/yadm/files/bootstrap-system-packages.txt"
  # Accept theme, choose custom, deselect the four built-ins, keep origin.
  run "$recorder" -qec 'stty rows 24 cols 80; bash "$T/yadm/bootstrap"' /dev/null <<< $'\n\nj\n j j j \n\n'
  [ "$status" -eq 0 ]
  [[ $output == *'2 / 2 checked · beta'* ]]
  [[ $output == *'1 / 1 · One'* ]]
  [[ $output == *'1 ok · 0 skipped · 0 failed · 4 not run'* ]]
  grep -q '^script 10-one' "$T/calls"
  ! grep -q '^yadm ' "$T/calls"
}

@test "ui_progress with UI_OPEN=0 never emits cursor save/restore or 48;5; background sequences" {
  make_env
  run bash -c "
    source '$T/yadm/scripts/syncopated-theme.sh'
    source '$T/yadm/scripts/bootstrap-ui.sh'
    UI_ACTIVE=1
    UI_OPEN=0
    ui_progress 1 'Running step'
  "
  [ "$status" -eq 0 ]
  [[ $output != *$'\033[s'* ]]
  [[ $output != *$'\033[u'* ]]
  [[ $output != *'48;5;'* ]]
}

@test "bootstrap.d scripts use syncopated-theme helpers instead of raw [INFO] or [OK] prints" {
  run grep -En '\[(INFO| OK |OK)\]' bootstrap.d/*.sh
  [ "$status" -ne 0 ]
}

@test "both VS Code selectors run the renamed installer" {
  add_script 30-vs_vode_extension_installer.sh 0
  for selector in vs_code_extension_installer vs_vode_extension_installer; do
    : >"$T/calls"
    run bash "$T/yadm/bootstrap" --only "$selector" </dev/null
    [ "$status" -eq 0 ]
    grep -q 'script 30-vs_vode_extension_installer.sh' "$T/calls"
    ! grep -q 'script 10-one.sh' "$T/calls"
  done
}

@test "only --all passes automatic mode to the Ruby step" {
  printf '%s\n' '#!/bin/bash' 'echo "$SYNCOPATED_BOOTSTRAP_ALL" >>"$T/modes"' >"$T/yadm/bootstrap.d/05-ruby.sh"
  chmod +x "$T/yadm/bootstrap.d/05-ruby.sh"
  run bash "$T/yadm/bootstrap" --all </dev/null
  [ "$status" -eq 0 ]
  run bash "$T/yadm/bootstrap" --only ruby </dev/null
  [ "$status" -eq 0 ]
  [ "$(cat "$T/modes")" = $'1\n0' ]
}
