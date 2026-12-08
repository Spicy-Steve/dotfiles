#!/bin/bash
set -e   # Stop on any error
set -u   # Treat unset vars as errors
cd $HOME # Run script in home directory

# === Prevent accidentally running ===
echo "=== INFO ==="
echo "Actions performed by this script involve forcing symlinks for config directories"
echo "Existing configs WILL be overwritten, PLEASE make a backup before continuing"
echo ""
echo "Your system will be updated, if it is supported."
echo "Critical system packages will not be installed, such as correct GPU drivers or media codecs"
echo "Please consult https://rpmfusion.org or https://wiki.archlinux.org depending on your distro to install these"
echo ""
echo "Designed for KDE Plasma, will not apply KDE configs if plasmashell does not exist"
echo ""
read -p "Are you sure you want to start the setup? [Y/n]" {confirm,,}
if [[ $confirm = "y" || $confirm = "yes" || -z $confirm ]]; then
    echo "Starting system setup & configuration..."
else
    echo "Setup aborted!"
fi

# === CONFIG ===
GITHUB_USER="Spicy-Steve"
DOTFILES_REPO="dotfiles"
DOTFILES_DIR="$HOME/.dotfiles"

CURSOR_NAME="Bibata-Modern-Classic"            # Use from plasma-apply-cursortheme --list-themes
ICON_THEME="Papirus"              # Choose: Papirus, Papirus-Dark, Papirus-Light
ACCENT_COLOR="#ff0000"                 # Example: orange accent; use your hex color
PLASMA_THEME="Breeze-Dark"             # Your preferred Plasma look & feel theme
WALLPAPER_PATH="$DOTFILES_DIR/wallpapers"

echo "=== Starting setup for $USER ==="

# === Detect distro ===
if [ -f /etc/fedora-release ]; then
    LINUX="fedora"
    PKG_INSTALL="sudo dnf install -y --skip-unavailable"
elif [ -f /etc/arch-release ]; then
    LINUX="arch"
    PKG_INSTALL="sudo pacman -Syu --noconfirm"
elif [ -f /etc/debian_version ]; then
    LINUX="debian"
    PKG_INSTALL="sudo apt install -y"
else
    echo "Unsupported distro. Please edit script to add support."
    exit 1
fi

# === Check package manager for the system is functional ===
if [ $LINUX = "fedora" ] && ! command -v dnf &> /dev/null; then
        echo "Something has gone terribly wrong, dnf was not found!"
        echo "Try to remedy this by installing dnf (if this is Fedora, of course) or by reinstalling Fedora from https://fedoraproject.org (legitimate site)"
        exit 1
fi
if [ $LINUX = "arch" ] && ! command -v pacman &> /dev/null; then
        echo "Something has gone terribly wrong, pacman was not found!"
        echo "Try to remedy this by installing pacman (if this is Arch Linux, of course) or by reinstalling Arch Linux from https://archlinux.org (legitimate site)"
        exit 1
fi
if [ $LINUX = "debian" ] && ! command -v apt &> /dev/null; then
        echo "Something has gone terribly wrong, apt was not found!"
        echo "Try to remedy this by installing apt (if this is Debian, of course) or by reinstalling Debian from https://debian.org (legitimate site)"
        exit 1
fi


# === Update the system ===
if [ $LINUX = "fedora" ]; then
    sudo dnf update -y
elif [ $LINUX = "arch" ]; then
    sudo pacman -Syu --noconfirm
elif [ $LINUX = "debian" ]; then
    sudo apt update && sudo apt upgrade
fi

# === Set DNF defaultyes to "Y" ===
if [ $LINUX = "fedora" ]; then
    echo "Setting DNF to assume 'yes' for all prompts..."
    sudo echo "defaultyes=True" | sudo tee -a /etc/dnf/dnf.conf

    # === Update the system ===
    echo "Making sure the system is up to date..."
    sudo dnf update -y
fi

# === Install dependencies ===
echo "Installing dependencies..."
$PKG_INSTALL git fish curl wget cowsay fwupd

# === Install yay (AUR helper, Arch only) ===
if [ $LINUX = "arch" ]; then
    if ! command -v yay &> /dev/null; then
        echo "Installing yay (AUR helper)..."
        $PKG_INSTALL base-devel
        mkdir ~/.yay
        git clone https://aur.archlinux.org/yay-bin.git ~/.yay
        cd ~/.yay
        makepkg -si --noconfirm
    else
        echo "yay is already installed."
    fi
else
    echo "Skipping yay install - not an Arch system."
fi

# === Clone dotfiles repo ===
if [ ! -d "$DOTFILES_DIR" ]; then
    echo "Cloning dotfiles from GitHub..."
    git clone "https://github.com/$GITHUB_USER/$DOTFILES_REPO.git" "$DOTFILES_DIR"
else
    echo "Dotfiles already cloned - pulling latest changes..."
    git -C "$DOTFILES_DIR" pull
fi

# === Copy Pacman config (Arch only) ===
if [ $LINUX = "arch" ]; then
    if [ -f "$DOTFILES_DIR/config/pacman.conf" ]; then
        echo "Applying custom pacman configuration..."
        sudo cp -f "$DOTFILES_DIR/config/pacman.conf" /etc/pacman.conf
    else
        echo "No pacman.conf found in dotfiles, skipping..."
    fi
fi

# === Install Oh My Posh ===
if [ ! -f "$HOME/.local/bin/oh-my-posh" || ~ -f "$HOME/bin/oh-my-posh" ]; then
    echo "Installing Oh My Posh..."
    curl -s https://ohmyposh.dev/install.sh | bash -s
else
    echo "Oh My Posh already installed."
fi

# === Link Fish config ===
if [ -f "$DOTFILES_DIR/config/config.fish" ]; then
    echo "Applying config.fish from dotfiles..."
    ln -sf "$DOTFILES_DIR/config/config.fish" "$HOME/.config/fish/config.fish"
else
    echo "No config.fish found in dotfiles, skipping..."
fi

# === Link fastfetch config ===
if [ -f "$DOTFILES_DIR/config/ffconfig.jsonc" ]; then
    echo "Linking fastfetch configuration..."
    mkdir "$HOME/.config/fastfetch"
    ln -sf "$DOTFILES_DIR/config/ffconfig.jsonc" "$HOME/.config/fastfetch/config.jsonc"
else
    echo "No ffconfig.jsonc found in dotfiles, skipping..."
fi

# === KDE Appearance ===
echo "Applying KDE customization..."

# === Apply cursor from dotfiles ===
if [ -d "$DOTFILES_DIR/cursors" ]; then
    echo "Installing and applying custom cursor..."
    mkdir -p ~/.icons
    cp -r "$DOTFILES_DIR/cursors"/* ~/.icons/

    # Apply cursor (KDE or GNOME based)
    if command -v gsettings &> /dev/null; then
        gsettings set org.gnome.desktop.interface cursor-theme "$CURSOR_NAME"
    elif command -v plasma-apply-cursortheme &> /dev/null; then
        plasma-apply-cursortheme "$CURSOR_NAME"
    else
        echo "Could not automatically apply cursor - please select it manually in system settings."
    fi
else
    echo "No cursor directory found in dotfiles."
fi

# === Install Papirus Icon Theme ===
echo "Installing Papirus icons..."
$PKG_INSTALL papirus-icon-theme
echo "Applying folder colours..."
wget -qO- https://git.io/papirus-folders-install | sh
papirus-folders -C carmine --theme $ICON_THEME

# === KDE Only, skip otherwise ===
if command -v plasmashell &> /dev/null; then
    echo "Applying colours..."

    # Icon theme
    lookandfeeltool --apply org.kde.breeze.desktop || true
    kwriteconfig6 --file kdeglobals --group Icons --key Theme "$ICON_THEME"

    # Color scheme
    kwriteconfig6 --file kdeglobals --group General --key AccentColor "$ACCENT_COLOR"
    plasma-apply-colorscheme BreezeDark
else
    continue
fi

# Wallpaper
if [ -d "$WALLPAPER_PATH" ]; then
    echo "Copying (not linking) wallpapers..."
    mkdir -p ~/Pictures/Backgrounds/
    cp -r "$WALLPAPER_PATH"/* ~/Pictures/Backgrounds/
fi

# === Fonts ===
echo "Installing custom fonts..."
if command -v oh-my-posh &> /dev/null; then
    oh-my-posh font install FiraMono
fi

if [ -d "$DOTFILES_DIR/fonts" ]; then
    mkdir -p ~/.local/share/fonts/
    cp -r "$DOTFILES_DIR/fonts/"* ~/.local/share/fonts/
    fc-cache -fv
else
    echo "No extra fonts found, skipping..."
fi

# === Icons ===
if [ -d "$DOTFILES_DIR/icons" ]; then
    echo "Installing custom icons..."
    mkdir -p ~/.local/share/fonts/
    cp -r "$DOTFILES_DIR/icons/"* ~/.local/share/icons/
    fc-cache -fv
else
    echo "No extra icons found, skipping..."
fi

# === KDE Only, skip otherwise ===
if command -v plasmashell &> /dev/null; then
    # === Config ===
    if [ -d "$DOTFILES_DIR/kde-config" ]; then
        echo "Copying config files..."
        cp -r "$DOTFILES_DIR/kde-config/"* ~/.config/
    fi

    # === Konsole config ===
    if [ -d "$DOTFILES_DIR/konsole" ]; then
        echo "Applying Konsole profiles and color schemes..."
        mkdir -p ~/.local/share/konsole/
        cp -r "$DOTFILES_DIR/konsole/"* ~/.local/share/konsole/
    fi
else
    echo "Plasma not installed, apply icons, colours, fonts, and wallpapers manually..."
fi

# === Change default shell to zsh ===
if [ "$SHELL" != "$(which zsh)" ]; then
    echo "Changing default shell to zsh..."
    chsh -s "$(which zsh)"
fi

# === Package Installation ===
read -p "Would you like to install packages? [Y/n]" appsq
appsq=${appsq,,}
if [[ $appsq = "y" || $appsq = "yes" || -z $appsq ]]; then
    if [ $LINUX = "fedora" ]; then
        $PKG_INSTALL android-tools ark btop cava cmatrix discord easyeffects fastfetch mangohud python python-websockets qbittorrent qt6-qtwebsockets-devel speedtest-cli steam vlc vlc-plugins-all
        
        echo "Enabling flatpak repository..."
        sudo flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
    elif [ $LINUX = "arch" ]; then
        $PKG_INSTALL android-tools ark btop cava discord easyeffects ffmpeg fastfetch firefox flatpak mangohud partitionmanager prismlauncher python python-websockets qbittorrent qt6-websockets speedtest-cli steam vlc vlc-plugins-all
    elif [ $LINUX = "debian" ]; then
        $PKG_INSTALL ark btop cava cmatrix discord easyeffects fastfetch flatpak google-android-platform-tools-installer goverlay mangohud python python-websockets qbittorrent qt6-websockets speedtest-cli steam vlc vlc-plugins-all
    fi
else
    echo "Skipping package installation..."
fi

# === Flatpak Installation ===
read -p "Would you like to install essential flatpak apps? [Y/n]" flatpakq
flatpakq=${flatpakq,,}
if [[ $flatpakq = "y" || $flatpakq = "yes" || -z $flatpakq ]]; then
    flatpak install com.dec05eba.gpu_screen_recorder com.github.tchx84.Flatseal it.mijorus.gearlever org.localsend.localsend_app
    
    # === Ask for gaming flatpaks ===
    read -p "Would you like to install essential gaming flatpaks? [Y/n]" gamefpk
    gamefpk=${gamefpk,,}
    if [[ $gamefpk = "y" || $gamefpk = "yes" || -z $gamefpk ]]; then
        echo "Installing gaming flatpaks..."
        flatpak install -y com.github.Matoking.protontricks net.davidotek.pupgui2 com.steamgriddb.SGDBoop io.github.radiolamp.mangojuice
    else
        echo "Skipping..."
        continue
    fi

else
    echo "Skipping flatpak installation..."
fi

# === Package Installation (AUR) ===
if [ $LINUX = "arch" ]; then
    read -p "Would you like to install AUR packages? [Y/n]" aur_appsq
    aur_appsq=${aur_appsq,,}
    if [[ $aur_appsq = "y" || $aur_appsq = "yes" || -z $aur_appsq ]]; then
        yay -S --needed visual-studio-code-bin plasma6-applets-kurve coolercontrol-bin
    else
        echo "Skipping AUR package installation..."
    fi
fi

if command -v fastfetch  /dev/null; then
    fastfetch
fi
echo "=== Setup Complete! ==="
read -p "Do you wish to reboot? (please make sure everything is saved) [Y/n]" reboot
reboot=${reboot,,}
if [[ $reboot = "y" || $reboot = "yes" || -z $reboot ]]; then
    reboot now
fi