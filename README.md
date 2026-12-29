# dots 📁

Not just for licking anymore.

[![yadm](https://img.shields.io/badge/managed%20by-yadm-2f2f2f?logo=git&logoColor=white)][yadm-overview]
[![shell](https://img.shields.io/badge/shell-Bash%20%2F%20Zsh-4EAA25?logo=gnu-bash&logoColor=white)][zsh]
[![tests](https://img.shields.io/badge/tests-bats-9B59B6)][bats]
[![license](https://img.shields.io/badge/license-MIT-blue)](#-license)

Personal dotfiles and a Fedora / AlmaLinux workstation control plane managed with [yadm][yadm-overview]. This README is an operational runbook and reference for bringing up a fresh host, re-converging an existing one, and maintaining day-2 tools without guessing what lives where.

---

## 🔗 How `ws-install.sh`, `yadm bootstrap`, and `ansible-playbook` Work Together

Provisioning is split across three layers: a standalone installer (`ws-install.sh`) for fresh machines, the `yadm` bootstrap orchestrator (`.config/yadm/bootstrap`) for user state and sequencing, and the [`workstation`][workstation-repo] Ansible playbook (`local.yml`) for system-wide convergence.

```mermaid
flowchart TD
    Fresh["Fresh host: curl ws-install.sh | bash"] --> WsInstall["ws-install.sh: detect Fedora DNF / AlmaLinux EPEL+CRB / Atomic rpm-ostree"]
    WsInstall --> WsCopr["Enable b08x/syncopated COPR + install yadm, uv, zsh, dev packages"]
    WsCopr --> WsClone["yadm clone --no-bootstrap + touch ~/.syncopated-ws-install-complete"]
    WsClone --> WsUpdate{"Optional updates or Atomic staged reboot?"}
    WsUpdate -- "Reboot needed" --> Reboot["Reboot host, then re-run ws-install.sh or yadm bootstrap"]
    WsUpdate -- "Ready" --> Bootstrap

    Existing["Existing host: yadm clone + yadm bootstrap"] --> Bootstrap

    Bootstrap["yadm bootstrap: acquire flock + Kitty workspace or inline"] --> MarkerCheck{"~/.syncopated-ws-install-complete exists?"}
    MarkerCheck -- "Yes" --> Builtins["Built-ins: preflight -> shell -> decrypt -> alternates"]
    MarkerCheck -- "No" --> BootPkgs["Install gum + files/bootstrap-system-packages.txt"] --> Builtins

    Builtins --> AnsibleCheck{"02-ansible.sh: ~/.initial-firstboot exists?"}
    AnsibleCheck -- "Yes (and FORCE unset)" --> SkipAnsible["Skip Ansible (RC_SKIPPED)"]
    AnsibleCheck -- "No (or SYNCOPATED_ANSIBLE_FORCE=1)" --> RunAnsible["git clone/pull workstation (development) -> ansible-playbook -c local -K local.yml"]

    SkipAnsible --> UserSteps
    RunAnsible --> UserSteps
    UserSteps["User steps: 10-zsh -> 20-ruby -> 30-uv -> 40-cargo -> 80-flatpaks -> 85-vscode -> 90-obsidian"]
```

### Responsibility Matrix

| Layer | Purpose | Runs When | Scope / Privilege | Repo / Source of Truth | Handoff Signal |
| --- | --- | --- | --- | --- | --- |
| [`ws-install.sh`](.config/yadm/ws-install.sh) | Standalone pre-clone installer: OS detection, COPR, prerequisites (`yadm`, `uv`, `zsh`), dev packages, `yadm clone --no-bootstrap` | Fresh host (or re-run after Atomic reboot) | Mixed (`sudo` for packages/COPR, user for `yadm clone`) | `dots` (`.config/yadm/ws-install.sh`, published at `b08x.github.io/ws-install.sh`) | Touches `~/.syncopated-ws-install-complete`, hands off to `yadm bootstrap` |
| [`yadm bootstrap`](.config/yadm/bootstrap) | Orchestrates preflight, login shell, decryption, Jinja2 templates, Ansible handoff, and user-space toolchains | After `ws-install.sh`, on `yadm clone`, or day-2 via `--only` | User by default; pre-auths `sudo` only for steps tagged `# bootstrap: needs-sudo` | `dots` (`.config/yadm/bootstrap`, `bootstrap.d/`, `files/*.txt`) | Reads `~/.syncopated-ws-install-complete`; passes control to `02-ansible.sh` |
| `ansible-playbook` (`local.yml`) | Full system convergence: OS packages, desktop environments (`sway`, `gnome`, `cosmic`), hardware/subsystems, system Flatpaks | Invoked by `02-ansible.sh` when `~/.initial-firstboot` is absent (or forced) | Privileged (`ansible-playbook -c local -K` elevates inside playbook) | [`workstation`][workstation-repo] (cloned to `~/.cache/syncopated/ansible`, branch `development`) | Checks external `~/.initial-firstboot` marker (never writes it) |

### Handoff & Marker Mechanics

- **`~/.syncopated-ws-install-complete`**: Written by [`ws-install.sh`](.config/yadm/ws-install.sh) after cloning `dots`. When [`bootstrap`](.config/yadm/bootstrap) sees this marker, it skips redundant `gum` and [`files/bootstrap-system-packages.txt`](.config/yadm/files/bootstrap-system-packages.txt) DNF installs.
- **`~/.initial-firstboot`**: An external convergence marker (created by ISO firstboot stage 1 or prior provisioning) checked by [`02-ansible.sh`](.config/yadm/bootstrap.d/02-ansible.sh) with a plain `test -f` (no `sudo`). If present, Ansible logs a skip and returns `RC_SKIPPED` while the rest of `bootstrap` continues. `02-ansible.sh` **never** writes this marker. Override with `SYNCOPATED_ANSIBLE_FORCE=1`.
- **Distro & variant handling**:
  - **Fedora**: Uses `dnf5`/`dnf` and enables the `b08x/syncopated` COPR.
  - **AlmaLinux**: Installs `epel-release` and `dnf-plugins-core`, enables `crb`, and configures the COPR repo.
  - **Fedora Atomic (Silverblue / Kinoite)**: Uses `rpm-ostree install --idempotent --apply-live`; if live-apply fails, it falls back to staged `rpm-ostree install --idempotent` and prompts for a reboot.
- **Why `ansible-playbook -c local -K` instead of `ansible-pull`**: `02-ansible.sh` clones (or fast-forwards with `git pull --ff-only`) [`workstation`][workstation-repo] as the invoking user, then runs `ansible-playbook -c local -K local.yml`. Local connection (`-c local`) is mandatory because the inventory names the host and SSH-to-self does not work on a fresh install; `-K` prompts once for become elevation inside the playbook without running `git` as root.

---

## 📖 Future-Self Runbook Recipes

### Fresh Fedora, AlmaLinux, or Fedora Atomic

```bash
# Front door (remote standalone installer)
curl -fsSL https://b08x.github.io/ws-install.sh | bash

# Or run the local copy from a checked-out tree
~/.config/yadm/ws-install.sh
```

Common overrides for fresh installs:

```bash
# Use an alternate dotfiles repo or enable DNF upgrades during ws-install.sh
curl -fsSL https://b08x.github.io/ws-install.sh | \
  DOTS_REPO="git@github.com:b08x/dots.git" \
  SYNCOPATED_INSTALLER_UPDATES=1 \
  bash
```

> **Fedora Atomic note:** If `rpm-ostree install --apply-live` falls back to staging or `rpm-ostree upgrade` stages updates, reboot first and then re-run `ws-install.sh` (or `yadm bootstrap` once the dotfiles repo is cloned).

### Side-Door, Headless, & Linux Console (`init 3`)

On an existing machine where prerequisites are already present:

```bash
yadm clone git@github.com:b08x/dots.git
yadm bootstrap
```

To stay in the calling terminal (skipping the dedicated Kitty workspace):

```bash
~/.config/yadm/bootstrap --no-kitty
```

Headless runs, SSH sessions without `DISPLAY`/`WAYLAND_DISPLAY`, and Linux consoles (`TERM=linux` or `XDG_SESSION_TYPE=tty`, even when stale display variables exist) automatically stay inline and run Ansible in the same terminal so password prompts work cleanly.

### Day-2 Maintenance (Adding Tools & Opt-In `sudoers`)

Package and tool manifests live under [`.config/yadm/files/`](.config/yadm/files/). Edit a manifest and re-run just that step:

```bash
$EDITOR ~/.config/yadm/files/default-gems.txt
~/.config/yadm/bootstrap --only ruby
```

Other day-2 `--only` targets: `uv_tool_installer`, `cargo_crate_installer`, `install-user-flatpaks`, `vs_code_extension_installer`, `obsidian-flatpak-setup`, or `ansible` (with `SYNCOPATED_ANSIBLE_FORCE=1` if `~/.initial-firstboot` exists).

**Passwordless sudo & polkit (explicit opt-in only):**

```bash
~/.config/yadm/bootstrap --only sudoers
```

`03-sudoers.sh` is intentionally excluded from `--all` and the interactive menu so privilege policy changes never happen by accident.

---

## ⚙️ Bootstrap Lifecycle & Reference

### Execution Order

[`bootstrap`](.config/yadm/bootstrap) runs four built-in stages first, then executes [`.config/yadm/bootstrap.d/`](.config/yadm/bootstrap.d/) in filename order:

**Built-in stages**
1. **`preflight`** — Checks `yadm status` for local drift/collisions and offers interactive review/backup options.
2. **`shell`** — Switches the login shell to `zsh` when needed.
3. **`decrypt`** — Runs `yadm decrypt` for encrypted files listed in `.config/yadm/encrypt`.
4. **`alternates`** — Ensures `jinjanator` (`j2`) is available via `uv` and runs `yadm alt` to render host-specific templates.

**`bootstrap.d/` scripts**

| Script | `--only` Name | Purpose | Notes |
| --- | --- | --- | --- |
| [`02-ansible.sh`](.config/yadm/bootstrap.d/02-ansible.sh) | `ansible` | Clones/pulls [`workstation`][workstation-repo] and runs `ansible-playbook -c local -K local.yml` | Needs sudo; skips if `~/.initial-firstboot` exists unless `SYNCOPATED_ANSIBLE_FORCE=1` |
| [`03-sudoers.sh`](.config/yadm/bootstrap.d/03-sudoers.sh) | `sudoers` | Configures passwordless sudo & workstation polkit rule | Needs sudo; **opt-in only** (`--only sudoers`) |
| [`10-zsh.sh`](.config/yadm/bootstrap.d/10-zsh.sh) | `zsh` | Installs oh-my-zsh (`KEEP_ZSHRC=yes`) and `zoxide` | — |
| [`20-ruby.sh`](.config/yadm/bootstrap.d/20-ruby.sh) | `ruby` | Configures system Ruby (`>= 4.0.0`) or `rbenv` Ruby (`4.0.4`), installs dev deps (`ruby-system-packages.txt`) and gems (`default-gems.txt`) | Needs sudo (for DNF deps) |
| [`30-uv_tool_installer.sh`](.config/yadm/bootstrap.d/30-uv_tool_installer.sh) | `uv_tool_installer` | Installs Python CLI tools from `uv-tools.txt` | — |
| [`40-cargo_crate_installer.sh`](.config/yadm/bootstrap.d/40-cargo_crate_installer.sh) | `cargo_crate_installer` | Installs Rust CLI tools from `cargo-crates.txt` | — |
| [`80-install-user-flatpaks.sh`](.config/yadm/bootstrap.d/80-install-user-flatpaks.sh) | `install-user-flatpaks` | Installs user Flatpaks from `user-flatpaks.txt` | — |
| [`85-vs_code_extension_installer.sh`](.config/yadm/bootstrap.d/85-vs_code_extension_installer.sh) | `vs_code_extension_installer` | Installs VS Code extensions from `default-vscode-extensions.txt` (or an alternate manifest passed manually) | — |
| [`90-obsidian-flatpak-setup.sh`](.config/yadm/bootstrap.d/90-obsidian-flatpak-setup.sh) | `obsidian-flatpak-setup` | Interactive opt-in Obsidian vault & plugin setup (`obsidian-plugins.txt`) | Override with `SYNCOPATED_OBSIDIAN=yes\|no` |

**Exit contract:** Every step returns `0` (`ok`), `1` (`failed`), or `2` (`skipped`). On failure, interactive runs offer a **retry / skip / abort** menu; non-interactive runs continue through remaining steps and exit `1` at the end. When `gum` is missing, prompts fall back to plain numbered menus.

### CLI Flags

| Flag | Behavior |
| --- | --- |
| `--all` | Run all automatic steps without the interactive menu (excludes `sudoers`). |
| `--only STEP[,STEP...]` | Run only the named steps (built-in name or filename without `NN-` prefix and `.sh`). |
| `--no-kitty` | Stay in the calling terminal, including Ansible. |
| `--overview` | Print a read-only Fastfetch and workstation overview and exit. |
| `--skip-packages` | Skip `bootstrap`'s DNF install of `bootstrap-system-packages.txt`. |
| `-h`, `--help` | Print usage and exit. |

### Key Environment Overrides

| Variable | Effect |
| --- | --- |
| `DOTS_REPO` | Override dotfiles repository URL in `ws-install.sh`. |
| `SYNCOPATED_INSTALLER_UPDATES` | Set to `1` to run DNF upgrades inside `ws-install.sh` (otherwise deferred to `local.yml`). |
| `ASSUME_YES` | Non-interactive confirmation in `ws-install.sh`. |
| `SYNCOPATED_COPR` | Override COPR repo slug (default `b08x/syncopated`). |
| `SYNCOPATED_SKIP_PACKAGES` | Set to `1`/`true`/`yes` to skip `bootstrap` DNF package installs. |
| `SYNCOPATED_ANSIBLE_FORCE` | Set to `1`/`yes`/`true` to run `02-ansible.sh` even when `~/.initial-firstboot` exists. |
| `SYNCOPATED_ANSIBLE_TAGS` | Comma-separated Ansible tags to filter `local.yml`. |
| `SYNCOPATED_DESKTOP_UI_ENVIRONMENT` | Force the desktop environment variable passed to `local.yml`. |
| `SYNCOPATED_ANSIBLE_BRANCH` / `URL` / `PLAYBOOK` / `CHECKOUT` | Override the Ansible repo branch (`development`), URL, playbook (`local.yml`), or checkout dir (`~/.cache/syncopated/ansible`). |
| `SYNCOPATED_ANSIBLE_CHECK` | Run `ansible-playbook` in check (`--check`) mode. |
| `SYNCOPATED_RUBY_GLOBAL` | Force `system` or `rbenv` global Ruby in `20-ruby.sh`. |
| `USE_RBENV` | Set to `1` to compile and select `rbenv` Ruby in `20-ruby.sh`. |
| `SYNCOPATED_OBSIDIAN` | Set to `yes` or `no` to answer the Obsidian setup opt-in prompt non-interactively. |

### Kitty Workspace & Logs

Interactive graphical runs open a dedicated Kitty window guarded by a per-user `flock` at `${XDG_RUNTIME_DIR:-$HOME/.cache}/syncopated/bootstrap/lock`:

- **Main tab (`Bootstrap`)**: Three panes — `Bootstrap` (interactive execution via `script`), `Log` (live log tail), and `Status` (dashboard).
- **Held `Ansible` tab**: Runs `ansible-playbook` in its own held tab, reports exit status via a private status file, returns focus to `Bootstrap`, and replaces the tab on retry.
- **Run state & logs**: Written per run to `${XDG_STATE_HOME:-$HOME/.local/state}/syncopated/bootstrap/latest/` (`events.jsonl`, `summary.json`, `bootstrap.log`, `ansible.log`), alongside independent `~/.bootstrap.log` and `systemd-cat` journald (`yadm-bootstrap`).

### Manifests & Source of Truth

Package lists are not duplicated in this README; edit the source-of-truth files directly:

| Category | Source of Truth |
| --- | --- |
| Pre-clone installer packages (groups, CLI tools, `yadm`, `uv`, `zsh`) | [`.config/yadm/ws-install.sh`](.config/yadm/ws-install.sh) |
| Bootstrap system packages | [`.config/yadm/files/bootstrap-system-packages.txt`](.config/yadm/files/bootstrap-system-packages.txt) |
| Ruby build deps & default gems | [`.config/yadm/files/ruby-system-packages.txt`](.config/yadm/files/ruby-system-packages.txt), [`.config/yadm/files/default-gems.txt`](.config/yadm/files/default-gems.txt) |
| Python (`uv`) CLI tools | [`.config/yadm/files/uv-tools.txt`](.config/yadm/files/uv-tools.txt) |
| Rust (`cargo`) CLI tools | [`.config/yadm/files/cargo-crates.txt`](.config/yadm/files/cargo-crates.txt) |
| User Flatpaks | [`.config/yadm/files/user-flatpaks.txt`](.config/yadm/files/user-flatpaks.txt) |
| VS Code extensions | [`.config/yadm/files/default-vscode-extensions.txt`](.config/yadm/files/default-vscode-extensions.txt) (default), [`.config/yadm/files/vscode-extensions.txt`](.config/yadm/files/vscode-extensions.txt) (optional manual list) |
| Obsidian community plugins | [`.config/yadm/files/obsidian-plugins.txt`](.config/yadm/files/obsidian-plugins.txt) |

---

## 📦 What's Tracked in `dots`

Desktop/WM baseline provisioning (`sway`, `gnome`, `cosmic`, and system Flatpaks) lives in the [`workstation`][workstation-repo] Ansible repo. This `dots` repo tracks user-level configuration and the bootstrap control plane:

- **Control Plane**: `.config/yadm/` ([`bootstrap`](.config/yadm/bootstrap), [`ws-install.sh`](.config/yadm/ws-install.sh), [`bootstrap.d/`](.config/yadm/bootstrap.d/), [`scripts/`](.config/yadm/scripts/), [`files/`](.config/yadm/files/), [`tests/`](.config/yadm/tests/), `encrypt`).
- **Shell & Zsh**: `.zshrc##template.j2`, `.aliases##template.j2`, `.zshenv`, `.zprofile`, `.zlogin`, `.local/share/zsh/` (functions, completions, prompt theme).
- **Terminal, File Managers & Media**: `kitty`, `superfile`, `yazi`, `ranger`, `mpv`, `Thunar`, `kando`, `gowall`.
- **Desktop, Input & User Services**: `input-remapper` / `input-remapper-2`, `systemd/user/rclone-gdrive.service`, `environment.d`, `xdg-terminals.list`, `user-dirs.dirs`.
- **Dev & CLI Tooling**: `.gitconfig`, `.gemrc`, `.cargo`, `gh`, `glab-cli`, `micro`, `glow`, `crush`, `terrascope`, `weathr`, `pip`, `htop`, `noisetorch`, `omega13`, `Tools/`, `bin/`, `.local/bin/`.
- **AI Agent Configurations**: `.vibe/` (agents, prompts, skills), `.config/opencode/`, `.gemini/`.
- **Obsidian & Notes**: `Notebook/`, `.config/obsidian/`.

---

## 🗺️ Roadmap: Separating Stock Sway Configs from User Customizations

### Current State

Ansible (`roles/sway` in [`workstation`][workstation-repo]) currently manages both `~/.config/sway/config` (which includes `/etc/sway/config.d/*.conf` and `~/.config/sway/config.d/*.conf`) and the drop-ins under `~/.config/sway/config.d/{00..90}-*.conf`. Because personal tweaks live inside those same Ansible-owned files (for example `07-keys.conf`), re-running Ansible overwrites and backs them up as `.conf.<pid>.<ts>~`, and user edits are not tracked in `yadm`.

### Target 3-Layer Separation

1. **Distro stock (Fedora packages)** — `/usr/share/sway/config.d/*.conf` and `/etc/sway/config.d/*.conf`.
2. **Workstation baseline (Ansible `roles/sway`)** — `~/.config/sway/config` and `~/.config/sway/config.d/00-*.conf`..`90-bar.conf` (idempotent, safe to overwrite on every re-convergence).
3. **User customizations (`yadm` / `dots`)** — `~/.config/sway/user.d/*.conf` (plus per-host `~/.config/sway/outputs/*.conf` via `yadm` alternates/templates), included **last** so user bindings, window rules, and outputs cleanly override the baseline with zero file-ownership conflicts.

### Phased Checklist

- [ ] **Phase 1 — Audit & Contract**: Define the layer contract and diff local edits against `roles/sway` (starting with `07-keys.conf` and any `.conf.*~` backups).
- [ ] **Phase 2 — Ansible Include Hook**: Add `include ~/.config/sway/user.d/*.conf` (and `outputs/*.conf`) at the end of `~/.config/sway/config` in `roles/sway`, and keep `roles/sway` strictly hands-off `user.d/`.
- [ ] **Phase 3 — Migrate & Track**: Move personal keybinds, window rules, autostart entries, and host-specific outputs into `~/.config/sway/user.d/` and track them in `yadm`.
- [ ] **Phase 4 — Verify**: Validate syntax with `sway -C` and run an idempotent Ansible re-convergence in an isolated container/VM confirming zero `.conf.*~` collisions.

---

## 🧪 Testing, Host Templates, Further Reading, & License

### Testing & Linting

Run from `~/.config/yadm`:

```bash
# Unit & integration suite (stubs external tools in a throwaway $HOME)
bats tests/

# Isolated Xvfb + real Kitty workspace smoke test
bash tests/kitty-smoke.sh

# Static analysis
shellcheck bootstrap ws-install.sh scripts/*.sh bootstrap.d/*.sh
```

### Host-Specific Templates

`yadm` alternates render Jinja2 templates (`.zshrc##template.j2`, `.aliases##template.j2`) using [`jinjanator`][jinjanator] (`j2`), installed automatically via `uv` during the `alternates` stage.

### Further Reading

- [yadm overview][yadm-overview] / [alternates][yadm-alt] / [templates][yadm-tpl]
- [jinjanator][jinjanator]
- [Charm Gum][gum]
- [bats-core][bats]
- [syncopatedX/workstation][workstation-repo]

### ⚖️ License

[MIT](LICENSE)

---

[yadm-overview]: https://yadm.io/docs/overview
[yadm-alt]: https://yadm.io/docs/alternates
[yadm-tpl]: https://yadm.io/docs/templates
[zsh]: https://www.zsh.org
[jinjanator]: https://github.com/kpfleming/jinjanator
[gum]: https://github.com/charmbracelet/gum
[bats]: https://github.com/bats-core/bats-core
[workstation-repo]: https://gitlab.com/syncopatedX/workstation
