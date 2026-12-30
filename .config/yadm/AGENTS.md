# AGENTS.md — Syncopated yadm bootstrap

This repository is a **yadm dotfiles tree** whose payload is a Bash bootstrap orchestrator for a Fedora or AlmaLinux workstation. The tracked files *are* the config: `bootstrap` lives at `~/.config/yadm/bootstrap` on the host, so paths in code are relative to `~/.config/yadm/`, not a project root.

## Structure

- `ws-install.sh` runs standalone on fresh or existing Fedora and AlmaLinux installations. Pipe to Bash. Defaults live at the top because no checkout is available yet. It installs missing yadm, uv, zsh and jq commands plus Kitty and script for graphical sessions, sets up EPEL and CRB on AlmaLinux, and skips cloning an existing XDG yadm repository. Override the URL with `DOTS_REPO`. DNF upgrades belong to local.yml unless `SYNCOPATED_INSTALLER_UPDATES=1`. Atomic retains its separate staging and reboot flow.
- `bootstrap` runs preflight, shell, decrypt and alternates, then executable steps in filename order. The workstation graph in local.json describes local.yml, which handles system provisioning, desktop and system Flatpaks.
- `bootstrap.d/` runs 01 sudoers (explicit only), 02 zsh, 03 Cargo, 04 uv tools, 05 Ruby, 10 Ansible, 20 user Flatpaks, 21 optional Obsidian and 30 VS Code extensions. The passwordless sudo and polkit step requires explicit `--only sudoers`, including when other steps run automatically.
- `scripts/{bootstrap,ansible,user}-defaults.sh` hold package manager and package names, ansible clone/playbook settings and user tool defaults. Keep lists in `files/*.txt`.
- `scripts/` — shared libraries sourced by bootstrap and step scripts:
  - `syncopated-theme.sh` — output helpers (`info/ok/warn/err`), `interactive`, `detect_distro/detect_distro_family/detect_desktop`, gum prompts (`choose`, `choose_many`, `choose_many_selected`), `RC_OK=0 RC_FAILED=1 RC_SKIPPED=2`.
  - `ansible-runner.sh` — `run_ansible_playbook STEP [NEEDS_SUDO] [EXTRA_VARS] [TAGS_CSV]` and `run_ansible_tags`; clones the workstation playbook repo (branch `development`) into `~/.cache/syncopated/ansible` (existing checkouts are updated with `git pull --ff-only`), then runs `ansible-playbook -c local` against it. `-c local` is mandatory: the inventory names this host and SSH-to-self does not work on a fresh install.
  - `gum-helpers.sh` — gum styling/palette helpers for interactive scripts.
- `files/*.txt` — package lists consumed by steps and orchestrator (`bootstrap-system-packages.txt`, `ruby-system-packages.txt`, `default-gems.txt`, `user-flatpaks.txt`). Steps read these; add entries there rather than hardcoding packages in scripts.
- `10-ansible.sh` (formerly the four `NN-ansible-{system,desktop,tools,user}.sh` steps, later `10-ansible-pull.sh`) — one consolidated privileged convergence run: `git clone` (or `git pull --ff-only` on an existing checkout) as the invoking user, then `ansible-playbook -c local --ask-become-pass` (`-K`) against `local.yml`. Converges the full workstation configuration without tag filtering (hardware and subsystems are auto-detected natively by `local.yml`); optional tags override with `SYNCOPATED_ANSIBLE_TAGS`, force the desktop environment with `SYNCOPATED_DESKTOP_UI_ENVIRONMENT`. **Conditional on the machine convergence marker**: the step checks (a plain `test -f` — no sudo; the marker is world-readable) the firstboot marker `~/.initial-firstboot` (the primary workstation user's home; the phase-4 amendment moved it out of `/root`, which non-root users cannot stat — 0550 root:root on stock installs) at the top of `main()` — when it exists, the machine was already converged (ISO firstboot stage 1 or an earlier bootstrap) and the step logs `firstboot convergence already completed; skipping` and returns `RC_SKIPPED` (bootstrap continues its remaining steps). Seams: `SYNCOPATED_ANSIBLE_FIRSTBOOT_MARKER` (path override, used by the bats tests) and `SYNCOPATED_ANSIBLE_FORCE=1|yes|true` (run despite the marker, re-converging by name); the old `SYNCOPATED_ANSIBLE_PULL_FIRSTBOOT_MARKER` / `SYNCOPATED_ANSIBLE_PULL_FORCE` names are deprecated aliases, still honored. The step NEVER writes the marker itself — the marker is an external firstboot signal. The inspected local.yml does not invoke roles/user; only the playbook run needs sudo (`# bootstrap: needs-sudo`).
- `tests/` — bats test suite; `tests/helpers.bash` sets up a throwaway `$HOME`, copies the tree, and provides `make_env`, `stub NAME BODY`, `cleanup_env`.
- `goals/` — prior planning artifacts (facts/plan docs from earlier refactors); reference material, not code.

## Conventions & gotchas

- **Step exit contract**: return 0 = ok, 1 = failed, 2 = skipped. Return `RC_FAILED`/`RC_SKIPPED` from the theme, not literal numbers. A failed step continues to later scripts (bootstrap exits 1 at the end), unless interactive (then retry/skip/abort menu).
- **Sudo declaration**: a step script that needs sudo must contain the line `# bootstrap: needs-sudo` in its header — the orchestrator greps for it to pre-authenticate before gum spinners hide stdin.
- **Use `set -uo pipefail`** (not `set -e`; steps manage their own failure paths and return codes).
- **Sourcing shared libs**: step scripts resolve theme/runner files relative to `${BASH_SOURCE[0]}` first, then fall back to `~/.config/yadm/scripts/...`. Copy that pattern in new steps.
- **Feature detection is overridable**: steps check env vars like `SYNCOPATED_GPU_DETECTED`, `SYNCOPATED_KVM_DETECTED` before probing `/dev`; honors `SYNCOPATED_DESKTOP`, `SYNCOPATED_DISTRO(_FAMILY)`. Tests rely on these hooks.
- **Interactivity**: `interactive()` is true on a TTY or when `SYNCOPATED_FORCE_INTERACTIVE=1`. Non-interactive runs must pick sensible defaults and never block on prompts. All gum-based prompts fall back to plain output when gum is absent.
- **Test overrides**: `SYNCOPATED_OS_RELEASE` (path to an os-release file), `SYNCOPATED_NO_ANIM=1`, `SYNCOPATED_FORCE_INTERACTIVE=1`, plus `SYNCOPATED_ANSIBLE_TAGS` (tag override), `SYNCOPATED_ANSIBLE_*` (url/branch/playbook/checkout/inventory; the `SYNCOPATED_ANSIBLE_PULL_*` names are deprecated aliases) and `SYNCOPATED_GPU_DETECTED`/`SYNCOPATED_KVM_DETECTED`/`SYNCOPATED_DESKTOP`.
- **Logging**: orchestrator writes to `~/.bootstrap.log` and journald via `systemd-cat`; some helpers also log to `./logs/`. Log a step's lifecycle with `log_line`.
- Template engine for yadm alternates is **jinjanator** (`j2`), installed via `uv tool install` — the decrypt/alternates steps expect it.

## Kitty workspace

Interactive graphical runs, including --all and --only, open a dedicated
Kitty window. Help, --overview, --no-kitty, headless runs and automation
stay inline. At init 3 (multi-user.target), run the installer normally.
A Linux console (TERM=linux or XDG_SESSION_TYPE=tty) takes precedence over
stale display variables. The installer skips Kitty and script when on a console
or without a display. Ansible shares the console for password prompts.
The installer reconnects a confirmed piped handoff to /dev/tty.
Keep the per-user flock through execution only. A second run reports its owner.
A required Kitty launch or control failure stops the run.

- Edit files/kitty/bootstrap.kitty-session.in and bootstrap.conf for the
  layout and palette. The config applies only to this instance. Keep the
  initial split focus directives in order so the log spans both columns.
- scripts/kitty-session.sh creates a private directory beneath
  `$XDG_RUNTIME_DIR/syncopated/bootstrap` (fallback `~/.cache`), renders the
  session and connects kitten to its socket. The execution pane uses the
  util-linux script command to keep a TTY and copy terminal output only.
  The shell stays available after the result returns to the caller.
- scripts/bootstrap-events.sh is the sole JSON Lines writer. The disposable
  dashboard and log panes read the latest run in
  `${XDG_STATE_HOME:-$HOME/.local/state}/syncopated/bootstrap/latest`.
  New runs replace events.jsonl, summary.json, bootstrap.log and ansible.log.
  The compatibility ~/.bootstrap.log and journald remain independent.
  Treat logs as private. Visible output, including echoed input, may be
  recorded. Never print credentials or include command arguments in events.
- Ansible runs in a held tab. A private status file reports playbook exit
  independently of tab lifetime. Focus returns to Bootstrap, and retry
  replaces the tab. Premature closure is a failed attempt.
- See [Kitty sessions](https://github.com/kovidgoyal/kitty/blob/master/docs/sessions.rst)
  and [Fedora util-linux-script](https://packages.fedoraproject.org/pkgs/util-linux/util-linux-script/index.html).

## Commands

```sh
# Run the full bootstrap (interactive menu on a TTY)
./bootstrap
./bootstrap --no-kitty           # use the calling terminal
./bootstrap --overview            # read-only Fastfetch and workstation overview
./bootstrap --all                 # automatic steps, no menu
./bootstrap --only ruby,zsh       # named steps (names = filename minus NN- prefix)

# Tests (bats)
bats tests/
bats tests/ws-install.bats         # standalone installer test suite
bats tests/bootstrap.bats          # single file
bats tests/kitty-session.bats
bash tests/kitty-smoke.sh          # isolated Xvfb, real Kitty, simulated playbook
bats tests/zsh.bats tests/ruby.bats

# Lint (shellcheck config in .shellcheckrc sources SCRIPTDIR and SCRIPTDIR/..)
shellcheck bootstrap ws-install.sh scripts/*.sh bootstrap.d/*.sh
```

There is no Makefile/CI config; bats and shellcheck are run directly.

## Testing approach

Tests stub all external tools (`yadm`, `sudo`, `dnf`, `gum` is deliberately absent) on a minimal PATH of symlinked coreutils, run the real script under `bash`, and assert on a `$T/calls` call-log plus output text (`✓ step (ok)`, `- step (skipped)`, `✗ step (failed)`). When adding/changing a step script, extend or add a matching `tests/<step>.bats` using `make_env`/`stub`/`add_script`-style helpers; never run against the real `$HOME`.
