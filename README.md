# dots 📁

Not just for licking anymore.

[![yadm](https://img.shields.io/badge/managed%20by-yadm-2f2f2f?logo=git&logoColor=white)][yadm-overview]
[![shell](https://img.shields.io/badge/shell-Bash%20%2F%20Zsh-4EAA25?logo=gnu-bash&logoColor=white)](https://www.zsh.org)
[![tests](https://img.shields.io/badge/tests-bats-9B59B6)][bats]
[![license](https://img.shields.io/badge/license-MIT-blue)](#-license)

---

## 📦 What's in this repo?

Dotfiles setup across multiple machines. A personal reference.

### 🏠 The Control Plane
- `bootstrap` - Orchestrator that sets everything up
- `ws-install.sh` - Installer that downloads itself, sets up COPR repo, installs prerequisites and development packages, then clones dotfiles
- 6 scripts in `bootstrap.d/` that run in exact order
- 5 manifests declaring packages/gems/flatpaks
- Test suite written in `bats`
- `encrypt` - For hiding secrets

### 🛠️ The Bootstrap Process

**Front Door:**
```bash
# From this repo:
./WorkspaceV3/b08x.github.io/ws-install.sh

# Or from anywhere:
curl -fsSL https://b08x.github.io/ws-install.sh | sh
```

**Side Door:**
```bash
yadm clone git@github.com:b08x/dots.git
yadm bootstrap
```

**Seamless Handoff:**
`ws-install.sh` automatically creates a completion marker that `bootstrap` detects, eliminating redundant package installations and ensuring smooth transitions between the installer and the full bootstrap process.

**Bootstrap Steps:**
1. **preflight** - Checks for drift, offers choices
2. **shell** - Changes login shell to zsh
3. **decrypt** - Decrypts files
4. **alternates** - Renders Jinja2 templates based on hostname
5. **00-zsh.sh** - Installs oh-my-zsh and zoxide
6. **01-ruby.sh** - Installs Ruby gems
7. **02-ansible-pull.sh** - Runs ansible against [https://gitlab.com/syncopatedX/workstation](https://gitlab.com/syncopatedX/workstation)
8. **80-install-user-flatpaks.sh** - Installs Obsidian, Typora, fre:ac, Helvum, Pwall, OBS Studio
9. **85-rubymine.sh** - Installs RubyMine as a system RPM
10. **90-obsidian-flatpak-setup.sh** - Sets up Obsidian vault with plugins

**ws-install.sh Packages:**
Before cloning dotfiles, `ws-install.sh` installs the following via COPR and DNF:
- **Package Groups:** `@c-development`, `@development-tools`
- **CLI Tools:** aria2, bat, cmake, curl, eza, fastfetch, fd-find, fzf, git, golang, gum, htop, jq, lnav, micro, most, pinentry-tty, ranger, rsync, tar, unzip, yq, zoxide, zsh
- **Python:** python3-pyyaml, python3-rich
- **Ruby:** ruby-devel
- **Package Managers:** uv

*Missing gum? Numbered prompts appear instead.*

### 🎛️ What This Actually Installs

#### 🪟 Wayland & Window Management
- **sway** - Tiling window manager
- **eww** - Widgets for status bars, sidebars, calendars, powermenus, audio mixers
- **rofi** - Application launcher with custom theme

#### 💻 Terminal & Media Tools
- **kitty** - Fast terminal emulator
- **mpv** - Video player with lua scripts
- **ranger** - File manager with devicons

#### ⌨️ Desktop & Input
- Keyboard remaps for Dell KB216, PowerMicII, SayoDevice
- Input remapper configurations
- GTK settings and Thunar custom actions

#### 🐚 Shell & Zsh
- Zsh configurations and function files
- Custom completions for gh, rspec, yadm, fd, ripgrep, crush
- Minimal terminal prompt theme

#### 🔧 Development Tooling
- Configs for crush, glow, micro, noisetorch, pip, qmd, terrascope, weathr, gh, glab-cli
- **omega13** - Global hotkey for audio recording and Whisper transcription

#### 🤖 AI Agent Configurations
- **Vibe CLI** - Agents, prompts, skills for rpm builds, Ansible, Ruby, documentation
- **Gemini plugin** - Python development tools

#### 📓 Obsidian Vault Setup
- Vault configuration files
- Template system
- TextGenerator templates

#### 📜 Scripts & Automation
- Workflow automation scripts
- NotebookLM batch transcription tools

### 📋 Adding Tools

Edit a manifest file, then run:

```bash
$EDITOR ~/.config/yadm/files/default-gems.txt
~/.config/yadm/bootstrap --only ruby
```

*No lockfiles. Edit and move on.*

### 🧪 Testing

The control plane has its own test suite:

```bash
bats tests/
```

### 🎨 Host-Specific Behavior

Templates render based on hostname variables. Different machines get different configs.

### 📚 Further Reading

- [yadm overview][yadm-overview]
- [yadm alternates][yadm-alt]
- [yadm templates][yadm-tpl]
- [Charm Gum][gum]
- [bats][bats]

### ⚖️ License

[MIT](LICENSE)

---

[bstrap]: https://github.com/b08x/dots/blob/main/.config/yadm/bootstrap
[files]: https://github.com/b08x/dots/tree/main/.config/yadm/files
[yadm-overview]: https://yadm.io/docs/overview
[yadm-alt]: https://yadm.io/docs/alternates
[yadm-tpl]: https://yadm.io/docs/templates
[gum]: https://github.com/charmbracelet/gum
[bats]: https://github.com/bats-core/bats-core
