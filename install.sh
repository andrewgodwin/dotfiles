#!/bin/bash

set -e

# Parse arguments
if [ $# -eq 0 ]; then
    echo "Usage: $0 <server|workstation>"
    exit 1
fi

MODE=$1

if [ "$MODE" != "server" ] && [ "$MODE" != "workstation" ]; then
    echo "Error: Mode must be 'server' or 'workstation'"
    echo "Usage: $0 <server|workstation>"
    exit 1
fi

# Print a step heading in bold blue (plain text if not on a terminal)
step() {
    if [ -t 1 ]; then
        printf '\033[1;34m==> %s\033[0m\n' "$*"
    else
        printf '==> %s\n' "$*"
    fi
}

step "Installing in $MODE mode"

# Get current directory
SCRIPT_DIR=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )

# Detect OS
OS=$(uname -s)

# Link dotfiles
step "Linking dotfiles"
ln -sf $SCRIPT_DIR/.bashrc $HOME/.bashrc
ln -sf $SCRIPT_DIR/.zshrc $HOME/.zshrc
ln -sf $SCRIPT_DIR/.gitconfig $HOME/.gitconfig
ln -sf $SCRIPT_DIR/.gitexclude $HOME/.gitexclude
ln -sf $SCRIPT_DIR/.screenrc $HOME/.screenrc
ln -sf $SCRIPT_DIR/.tmux.conf $HOME/.tmux.conf
ln -sfn $SCRIPT_DIR/bin $HOME/bin
mkdir -p $HOME/.config/zed/
ln -sf $SCRIPT_DIR/zed-settings.json $HOME/.config/zed/settings.json
# Hide Zed's recent remote projects lists from git (see .gitattributes)
git -C "$SCRIPT_DIR" config filter.zed-projects.clean "python3 git-filters/zed-projects.py"
git -C "$SCRIPT_DIR" config filter.zed-projects.smudge cat
mkdir -p $HOME/.ssh
ln -sf $SCRIPT_DIR/ssh-config $HOME/.ssh/config
ln -sf $SCRIPT_DIR/ssh-global-known-hosts $HOME/.ssh/global_known_hosts
if [ -d ~/Sync ]; then
    step "Installing SSH keys"
    install -m 600 ~/Sync/Dotfiles/.ssh/id_ecdsa ~/.ssh/id_ecdsa
    install -m 600 ~/Sync/Dotfiles/.ssh/id_ecdsa.pub ~/.ssh/id_ecdsa.pub
    install -m 600 ~/Sync/Dotfiles/.ssh/yubikey-38746834.pub ~/.ssh/yubikey-38746834.pub
    install -m 600 ~/Sync/Dotfiles/.ssh/yubikey-38749568.pub ~/.ssh/yubikey-38749568.pub
    install -m 600 ~/Sync/Dotfiles/.ssh/yubikey-41042261.pub ~/.ssh/yubikey-41042261.pub
fi

# Workstation-specific config
if [ "$MODE" = "workstation" ]; then
    # Standard home directories
    step "Creating standard home directories"
    mkdir -p $HOME/Programs $HOME/Projects $HOME/Tools $HOME/Scratch

    # Workstation git config (always use SSH)
    step "Linking workstation git config"
    ln -sf $SCRIPT_DIR/.gitconfig.workstation $HOME/.gitconfig.workstation

    # Plasma virtual keyboard layout overlay (custom fallback main.qml, with
    # symlinks back to the system layouts so the overlay directory still works)
    step "Installing Plasma virtual keyboard layouts"
    PLASMA_LAYOUTS=$HOME/.local/share/plasma/keyboard/layouts
    SYS_PLASMA_LAYOUTS=/usr/share/plasma/keyboard/layouts
    mkdir -p $PLASMA_LAYOUTS/fallback
    ln -sfn $SYS_PLASMA_LAYOUTS/en_GB $PLASMA_LAYOUTS/en_GB
    ln -sfn $SYS_PLASMA_LAYOUTS/en_US $PLASMA_LAYOUTS/en_US
    for f in dialpad.qml digits.qml handwriting.qml numbers.qml symbols.qml; do
        ln -sf $SYS_PLASMA_LAYOUTS/fallback/$f $PLASMA_LAYOUTS/fallback/$f
    done
    ln -sf $SCRIPT_DIR/plasma-keyboard-layouts/main.qml $PLASMA_LAYOUTS/fallback/main.qml

    # KDE settings (each script in kde/ configures one area)
    if command -v kwriteconfig6 &> /dev/null; then
        for script in $SCRIPT_DIR/kde/*; do
            if [ -f "$script" ] && [ -x "$script" ]; then
                step "Applying KDE settings: $(basename $script)"
                "$script" || echo "Warning: $(basename $script) failed"
            fi
        done
    fi
else
    step "Installing authorized keys"
    install -m 600 $SCRIPT_DIR/ssh-authorized-keys $HOME/.ssh/authorized_keys2
fi

# Package installation (Linux only)
if [ "$OS" = "Linux" ]; then
    # Install common packages on Debian/Ubuntu
    if [ -f "/usr/bin/apt" ]; then
        step "Installing apt packages"
        sudo apt-get update
        sudo apt-get install -y $(cat "$SCRIPT_DIR/packages/ubuntu-server-apt")

    # Install common packages on Ublue/Bazzite
    elif [ -f "/home/linuxbrew/.linuxbrew/bin/brew" ]; then
        step "Installing Homebrew packages"
        brew install $(cat "$SCRIPT_DIR/packages/bazzite-desktop-homebrew")
        step "Installing Flatpak packages"
        flatpak install --system -y $(cat "$SCRIPT_DIR/packages/bazzite-desktop-flatpak")
        step "Installing DNF layered packages"
        sudo rpm-ostree install --idempotent --allow-inactive --apply-live -y $(cat "$SCRIPT_DIR/packages/bazzite-desktop-dnf")

    # Install common packages on Fedora
    elif [ -f "/usr/bin/dnf" ]; then
        step "Installing dnf packages"
        sudo dnf install -y $(cat "$SCRIPT_DIR/packages/fedora-desktop-dnf")
    fi

    # Install pyenv and friends (workstation only)
    # if [ "$MODE" = "workstation" ]; then
    #     if [ ! -d $HOME/.pyenv ]; then
    #         git clone https://github.com/pyenv/pyenv.git ~/.pyenv
    #         eval "$(pyenv init -)"
    #     fi
    #     if [ ! -d $(pyenv root)/plugins/pyenv-virtualenv ]; then
    #         git clone https://github.com/pyenv/pyenv-virtualenv.git $(pyenv root)/plugins/pyenv-virtualenv
    #     fi
    # fi
fi

step "Done"
