# dots 📁

*Not just for licking anymore. (Though tbh, that was its primary use case for years.)*

[![yadm](https://img.shields.io/badge/managed%20by-yadm-2f2f2f?logo=git&logoColor=white)][yadm-overview]
[![shell](https://img.shields.io/badge/shell-Bash%20%2F%20Zsh-4EAA25?logo=gnu-bash&logoColor=white)](https://www.zsh.org)
[![tests](https://img.shields.io/badge/tests-bats-9B59B6)][bats]
[![license](https://img.shields.io/badge/license-MIT-blue)](#-license)

---

## 📦 What's in this repo?

Just **524 files** 🎉 documenting my dotfiles setup across multiple machines. This is my personal reference—nothing more, nothing less.

### 🏠 The Control Plane (28 files)
- `bootstrap` - The orchestrator that sets everything up (and occasionally updates itself)
- `ws-install.sh` - The installer that downloads itself before installing yadm
- 6 scripts in `bootstrap.d/` that run in exact order
- 5 manifests that declare what packages/gems/flatpaks should exist
- A test suite written in `bats`
- `encrypt` - For when I want to hide my secrets

### 🛠️ The Bootstrap Process
*"Just run this one-liner" they said. "It'll be fun" they said.*

**Front Door:**
```bash
# From this repo:
./WorkspaceV3/b08x.github.io/ws-install.sh

# Or from anywhere:
curl -fsSL https://b08x.github.io/ws-install.sh | sh
```
*This will:*
1. Detect I'm on Fedora (or "something Fedora-adjacent")
2. Enable the `b08x/syncopated` Copr repo
3. Install `yadm`, `uv`, `zsh`
4. Clone this repo
5. Offer a reboot
6. Run the bootstrap

**Side Door:**
```bash
yadm clone git@github.com:b08x/dots.git
yadm bootstrap
```
*Warning: May require manual intervention if I don't have uv installed.*

**Bootstrap Steps:**
1. **preflight** - Checks for drift, offers choices
2. **shell** - Changes my login shell to zsh
3. **decrypt** - Decrypts my files
4. **alternates** - Renders Jinja2 templates based on my hostname
5. **00-zsh.sh** - Installs oh-my-zsh and zoxide
6. **01-ruby.sh** - Installs Ruby gems
7. **02-ansible-pull.sh** - Runs ansible against a remote playbook at [https://gitlab.com/syncopatedX/workstation](https://gitlab.com/syncopatedX/workstation)
8. **80-install-user-flatpaks.sh** - Installs Obsidian, Typora, fre:ac, Helvum, Pwall, OBS Studio
9. **85-rubymine.sh** - Installs RubyMine as a system RPM
10. **90-obsidian-flatpak-setup.sh** - Sets up my Obsidian vault with plugins

*Missing gum? I'll get numbered prompts instead.*

### 🎛️ What This Actually Installs

#### 🪟 Wayland & Window Management
- **sway** - A tiling window manager that keeps my desktop organized
- **eww** - Widgets for everything: status bars, sidebars, calendars, powermenus, audio mixers
- **rofi** - Application launcher with a custom theme

#### 💻 Terminal & Media Tools
- **kitty** - A fast, feature-rich terminal emulator
- **mpv** - Video player with lua scripts for autoload, playlist management, and web downloads
- **ranger** - File manager with devicons and zoxide integration

#### ⌨️ Desktop & Input
- Keyboard remaps for Dell KB216, PowerMicII, and SayoDevice keyboards
- Input remapper configurations (two versions fossilized in one repo)
- GTK settings and Thunar custom actions

#### 🐚 Shell & Zsh
- Zsh configurations and function files
- Custom completions for gh, rspec, yadm, fd, ripgrep, and crush
- A minimal terminal prompt theme

#### 🔧 Development Tooling
- Configs for crush, glow, micro, noisetorch, pip, qmd, terrascope, weathr, gh, glab-cli
- **omega13** - A global `<ctrl>+<alt>+<space>` hotkey that records audio and transcribes via Whisper

#### 🤖 AI Agent Configurations
- **Vibe CLI** - Agents, prompts, and skills for rpm builds, Ansible, Ruby, and documentation
- **Gemini plugin** - Python development tools and agents

#### 📓 Obsidian Vault Setup
- Vault configuration files
- Template system for consistent note-taking
- TextGenerator templates for automated content

#### 📜 Scripts & Automation
- Real workflow automation scripts
- NotebookLM batch transcription tools

### 📋 Adding Tools

Manifests are straightforward: edit a file, run a command:

```bash
$EDITOR ~/.config/yadm/files/default-gems.txt
~/.config/yadm/bootstrap --only ruby
```

*No lockfiles. Just edit and move on.*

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
