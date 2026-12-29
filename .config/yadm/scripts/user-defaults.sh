#!/usr/bin/env bash
# shellcheck disable=SC2034
RUBY_VERSION_WANTED=${SYNCOPATED_RUBY_VERSION:-4.0.4}
FLATHUB_URL=${SYNCOPATED_FLATHUB_URL:-https://dl.flathub.org/repo/flathub.flatpakrepo}
FLATPAK_APP_ID=${SYNCOPATED_VSCODE_ID:-com.visualstudio.code}
OMZ_URL=${SYNCOPATED_OMZ_URL:-https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh}
ZOXIDE_URL=${SYNCOPATED_ZOXIDE_URL:-https://raw.githubusercontent.com/ajeetdsouza/zoxide/main/install.sh}
SYSTEM_OMZ=${SYNCOPATED_SYSTEM_OMZ:-/usr/share/oh-my-zsh}

BINSTALL_URL=https://raw.githubusercontent.com/cargo-bins/cargo-binstall/main/install-from-binstall-release.sh
RUSTUP_URL=${SYNCOPATED_RUSTUP_URL:-https://sh.rustup.rs}
CARGO_BUILD_JOBS=${CARGO_BUILD_JOBS:-4}
