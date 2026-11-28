#!/usr/bin/env bash
set -e

echo "=== 1. System & Basis-Pakete installieren ==="
sudo pacman -Syu --noconfirm
sudo pacman -S --needed --noconfirm \
    base-devel git wget curl unzip p7zip unrar \
    xorg-server xorg-xinit xorg-xrandr xorg-xsetroot xterm \
    awesome picom rofi dmenu lightdm lightdm-gtk-greeter light-locker \
    lua lua-lgi polkit-gnome archlinux-appstream-data \
    alacritty rxvt-unicode zsh zsh-completions \
    pcmanfm gvfs gvfs-mtp gvfs-smb file-roller ranger \
    firefox thunderbird transmission-gtk \
    vlc audacious pavucontrol volumeicon \
    viewnior gimp flameshot \
    libreoffice-fresh evince mousepad vim \
    network-manager-applet xfce4-power-manager \
    lxappearance arandr nitrogen clipit conky numlockx xdotool \
    gparted htop btop fastfetch timeshift \
    noto-fonts noto-fonts-emoji ttf-dejavu ttf-jetbrains-mono-nerd xcursor-breeze

echo "=== 2. VirtualBox Guest Utils (falls in VirtualBox) ==="
if systemd-detect-virt | grep -qi "oracle"; then
    sudo pacman -S --needed --noconfirm virtualbox-guest-utils
    sudo systemctl enable vboxservice
fi

echo "=== 3. AUR-Helper (yay) installieren ==="
if ! command -v yay &> /dev/null; then
    cd /tmp
    rm -rf yay-bin
    git clone https://archlinux.org
    cd yay-bin
    makepkg -si --noconfirm
    cd ~
fi

echo "=== 4. Pamac, Lua-Module & Nord-Themes installieren ==="
yay -S --needed --noconfirm \
    libpamac-aur \
    pamac-aur \
    lain-git \
    awesome-freedesktop-git \
    nordic-theme \
    nordzy-icon-theme

if [ -f /etc/pamac.conf ]; then
    sudo sed -i 's/^#EnableAUR/EnableAUR/' /etc/pamac.conf
    sudo sed -i 's/^#CheckAURUpdates/CheckAURUpdates/' /etc/pamac.conf
fi

echo "=== 5. Manjaro Awesome Nord-Konfiguration einspielen ==="
cd /tmp
rm -rf manjaro-awesome-nord
git clone --depth=1 https://github.com manjaro-awesome-nord

mkdir -p ~/.config_backup
[ -d ~/.config/awesome ] && mv ~/.config/awesome ~/.config_backup/awesome_$(date +%s)

# Config-Dateien aus dem Manjaro-Awesome-Nord-Repo kopieren
cp -r /tmp/manjaro-awesome-nord/.config/* ~/.config/ 2>/dev/null || true
if [ -d /tmp/manjaro-awesome-nord/etc/skel/.config ]; then
    cp -r /tmp/manjaro-awesome-nord/etc/skel/.config/* ~/.config/
fi

# Fallback: Falls rc.lua direkt im Repo-Root liegt
if [ -f /tmp/manjaro-awesome-nord/rc.lua ]; then
    mkdir -p ~/.config/awesome
    cp -r /tmp/manjaro-awesome-nord/* ~/.config/awesome/
fi

# Terminal in rc.lua sicher auf alacritty setzen
RC_LUA="$HOME/.config/awesome/rc.lua"
if [ -f "$RC_LUA" ]; then
    sed -i 's/urxvt/alacritty/g' "$RC_LUA"
    sed -i 's/terminator/alacritty/g' "$RC_LUA"
fi

echo "=== 6. Nord-Wallpaper einrichten ==="
WALL_DIR="$HOME/Bilder/Wallpapers"
mkdir -p "$WALL_DIR"
curl -fL "https://githubusercontent.com" -o "$WALL_DIR/nord-arch.png"
mkdir -p ~/.config/nitrogen
cat <<EOF > ~/.config/nitrogen/bg-saved.cfg
[xin_-1]
file=$WALL_DIR/nord-arch.png
mode=5
bgcolor=#2e3440
EOF

echo "=== 7. GTK, Icons & LightDM sauber konfigurieren ==="
mkdir -p ~/.config/gtk-3.0
cat <<EOF > ~/.config/gtk-3.0/settings.ini
[Settings]
gtk-theme-name=Nordic
gtk-icon-theme-name=Nordzy-dark
gtk-font-name=Noto Sans 10
gtk-cursor-theme-name=Breeze_Snow
gtk-application-prefer-dark-theme=1
EOF

# LightDM Greeter explizit aktivieren (verhindert schwarzen Bildschirm beim Booten!)
sudo sed -i 's/^#greeter-session=.*/greeter-session=lightdm-gtk-greeter/' /etc/lightdm/lightdm.conf
sudo sed -i 's/^#user-session=.*/user-session=awesome/' /etc/lightdm/lightdm.conf

cat <<EOF | sudo tee /etc/lightdm/lightdm-gtk-greeter.conf > /dev/null
[greeter]
theme-name=Nordic
icon-theme-name=Nordzy-dark
font-name=Noto Sans 10
background=#2e3440
EOF

# Dienste aktivieren (Graphical Target erzwingen)
sudo systemctl set-default graphical.target
sudo systemctl enable NetworkManager
sudo systemctl enable lightdm

echo "=== 8. AwesomeWM-Syntax prüfen ==="
awesome -k

echo "=== FERTIG! Bitte starte jetzt mit 'sudo reboot' neu. ==="
