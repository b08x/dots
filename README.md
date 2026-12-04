# dots 📁

*Not just for licking anymore. (Though tbh, that was its primary use case for years.)*

[![yadm](https://img.shields.io/badge/managed%20by-yadm-2f2f2f?logo=git&logoColor=white)][yadm-overview]
[![shell](https://img.shields.io/badge/shell-Bash%20%2F%20Zsh-4EAA25?logo=gnu-bash&logoColor=white)](https://www.zsh.org)
[![tests](https://img.shields.io/badge/tests-bats-9B59B6)][bats]
[![license](https://img.shields.io/badge/license-MIT-blue)](#-license)

---

## 📦 What's in this repo?

Oh, you know... just **524 files** 🎉 that document my personal dotfiles setup across multiple machines. This is mostly for my own reference—consider it a time capsule of my configuration chaos rather than a turnkey solution.

### 🏠 The Control Plane (28 files)
*Because someone has to do the actual work:*
- `bootstrap` - The über-orchestrator that runs everything (and occasionally itself)
- `ws-install.sh` - The "front door" installer that downloads itself before installing yadm
- 6 scripts in `bootstrap.d/` that run in exact order (yes, the numbering is intentional)
- 5 manifests that declare what packages/gems/flatpaks should exist
- A test suite written in `bats` because of course it is
- `encrypt` - For when you want to hide your secrets (or just make them slightly less obvious)

### 🛠️ The Bootstrap Process
*"Just run this one-liner" they said. "It'll be fun" they said.*

**Front Door (Recommended):**
```bash
# From this repo:
./WorkspaceV3/b08x.github.io/ws-install.sh

# Or from anywhere:
curl -fsSL https://b08x.github.io/ws-install.sh | sh
```
*This will:*
1. Detect you're on Fedora (or "something Fedora-adjacent")
2. Enable the `b08x/syncopated` Copr repo (because why not)
3. Install `yadm`, `uv`, `zsh`
4. Clone this repo
5. Offer you a reboot (because changes were made)
6. Run the bootstrap

**Side Door (For masochists):**
```bash
yadm clone git@github.com:b08x/dots.git
yadm bootstrap
```
*Warning: May require manual intervention if you don't have uv installed. Surprise!*

**Bootstrap Steps (In Order):**
1. **preflight** - Checks for drift, offers dramatic choices: "Backup, Diff & Proceed" / "Overwrite & Proceed" / "Abort" (Abort returns 3, which is neither ok nor failed, just "existential crisis")
2. **shell** - Changes your login shell to zsh (if it isn't already)
3. **decrypt** - Decrypts your files (if they're encrypted)
4. **alternates** - Renders Jinja2 templates based on your hostname (because one size never fits all)
5. **00-zsh.sh** - Installs oh-my-zsh and zoxide (idempotently, because we all love idempotency)
6. **01-ruby.sh** - Installs Ruby gems (system or rbenv, your choice)
7. **02-ansible-pull.sh** - Runs ansible against a remote playbook at [https://gitlab.com/syncopatedX/workstation](https://gitlab.com/syncopatedX/workstation) (the one step that reaches outside this repo)
8. **80-install-user-flatpaks.sh** - Installs Obsidian, Typora, fre:ac, Helvum, Pwall, OBS Studio
9. **85-rubymine.sh** - Installs RubyMine as a system RPM (if you're into that sort of thing)
10. **90-obsidian-flatpak-setup.sh** - Sets up your Obsidian vault with plugins (optional, because not everyone is obsessed)

*Missing gum? You'll get numbered prompts instead. No gum? Enjoy the numbered prompts.*

### 🎛️ What This Actually Installs

#### Wayland Session (51 files)
- **sway** (22 files) - A tiling window manager that will make you question your life choices
- **eww** (26 files) - Widgets for everything: bottom bar, sidebar, calendar, powermenu, audio mixer, workspace indicators
- **rofi** (3 files) - App launcher theme (because even window managers need themes)

#### Terminal & Media (39 files)
- **kitty** (3 files) - A fast, feature-rich terminal emulator
- **mpv** (24 files) - Video player with lua scripts for everything: autoload, playlist management, web downloads
- **ranger** (12 files) - File manager with devicons and zoxide integration

#### Desktop (25 files)
- Keyboard remaps for various devices (Dell KB216, PowerMicII, SayoDevice 2x4F)
- Input remapper configs (two versions fossilized in one repo, because why not)
- GTK settings, Thunar custom actions, kando pie menus

#### Shell (46 files)
- Zsh configs and 41 function files
- Custom completions for gh, rspec, yadm, fd, ripgrep, crush
- A homegrown theme called `minimal-terminal-prompt`

#### Dev Tooling (18 files)
- Configs for crush, glow, micro, noisetorch, pip, qmd, terrascope, weathr, gh, glab-cli
- **omega13** - A global `<ctrl>+<alt>+<space>` hotkey that records audio and transcribes it via Whisper 🤯

#### AI Agent Configs (244 files)
- **Vibe CLI** (199 files) - 60 agents, 59 prompts, 79 skill files, covering rpm builds, Ansible, Ruby, documentation, and more
- **Gemini plugin** (42 files) - Python dev tools and agents
- Plus various other agent configs and scripts

#### Obsidian Vault (53 files)
- Vault configuration (7 files)
- Templates (17 files)
- TextGenerator templates (28 files)
- Tagger config (1 file)
- *Notes stay untracked because obviously*

#### Scripts (9 files)
- Real workflow automation
- NotebookLM batch transcription
- ASS-to-JSONL conversion
- Podman volume backup/restore

### 📋 Adding Tools

Manifests are your friends! Edit a file, run a command:

```bash
$EDITOR ~/.config/yadm/files/default-gems.txt
~/.config/yadm/bootstrap --only ruby
```

*No lockfiles. No dependency hell. Just edit and pray.*

### 🧪 Testing

The control plane has its own test suite! Run it with:

```bash
bats tests/
```

*Because if it's not tested, it's broken. And we can't have that.*

### 🎨 Host-Specific Behavior

Templates render based on hostname:
- `.zshrc##template.j2` - Sets ZSH_THEME based on HOSTNAME
- `.aliases##template.j2` - Different aliases for different machines

*Yes, there are two different variables for "which machine is this". No, I don't know why either.*

### 📚 Further Reading

- [yadm overview][yadm-overview] - How yadm manages $HOME as a bare repository
- [yadm alternates][yadm-alt] - The `##` suffix mechanism
- [yadm templates][yadm-tpl] - Jinja2 rendering
- [Charm Gum][gum] - The TUI menu library the bootstrap depends on
- [bats][bats] - The test runner

### ⚖️ License

[MIT](LICENSE) — because even chaotic dotfiles need a license.

[bstrap]: https://github.com/b08x/dots/blob/main/.config/yadm/bootstrap
[files]: https://github.com/b08x/dots/tree/main/.config/yadm/files
[yadm-overview]: https://yadm.io/docs/overview
[yadm-alt]: https://yadm.io/docs/alternates
[yadm-tpl]: https://yadm.io/docs/templates
[gum]: https://github.com/charmbracelet/gum
[bats]: https://github.com/bats-core/bats-core
