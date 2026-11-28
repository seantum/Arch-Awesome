#!/usr/bin/env bash

echo "=== 1. System aktualisieren & Xorg/Grafik-Basis installieren ==="
sudo pacman -Syu --noconfirm
sudo pacman -S --needed --noconfirm \
    base-devel git wget curl unzip p7zip unrar \
    xorg-server xorg-xinit xorg-xrandr xorg-xsetroot xterm \
    xf86-video-vmware xf86-video-vesa mesa \
    awesome picom rofi dmenu lightdm lightdm-gtk-greeter light-locker \
    lua lua-lgi polkit-gnome archlinux-appstream-data

echo "=== 2. Alle Programme der Manjaro Awesome Edition installieren ==="
sudo pacman -S --needed --noconfirm \
    alacritty rxvt-unicode zsh zsh-completions \
    pcmanfm gvfs gvfs-mtp gvfs-smb file-roller ranger \
    firefox thunderbird transmission-gtk \
    vlc audacious pavucontrol volumeicon \
    viewnior gimp flameshot \
    libreoffice-fresh evince mousepad vim \
    networkmanager network-manager-applet xfce4-power-manager \
    lxappearance arandr nitrogen clipit conky numlockx xdotool \
    gparted htop btop fastfetch timeshift \
    noto-fonts noto-fonts-emoji ttf-dejavu ttf-jetbrains-mono-nerd xcursor-breeze

echo "=== 3. VirtualBox Guest Utils aktivieren (falls in VirtualBox) ==="
if systemd-detect-virt | grep -qi "oracle"; then
    sudo pacman -S --needed --noconfirm virtualbox-guest-utils
    sudo systemctl enable vboxservice
fi

echo "=== 4. makepkg optimieren (alle CPU-Kerne nutzen & Debug-Pakete deaktivieren) ==="
sudo sed -i "s/^#MAKEFLAGS=.*/MAKEFLAGS=\"-j$(nproc)\"/" /etc/makepkg.conf
sudo sed -i 's/\bdebug\b/!debug/g' /etc/makepkg.conf

echo "=== 5. AUR-Helper (yay) sauber installieren ==="
if ! command -v yay &> /dev/null; then
    cd /tmp
    rm -rf yay
    git clone https://archlinux.org
    cd yay
    makepkg -si --noconfirm
    cd ~
    rm -rf /tmp/yay
fi

echo "=== 6. Pamac, Lua-Module & Nord-Themes aus dem AUR installieren ==="
for pkg in lain-git awesome-freedesktop-git nordic-theme nordzy-icon-theme libpamac-aur pamac-aur; do
    yay -S --needed --noconfirm "$pkg" || echo "WARNUNG: $pkg konnte nicht installiert werden, mache weiter..."
done

if [ -f /etc/pamac.conf ]; then
    sudo sed -i 's/^#EnableAUR/EnableAUR/' /etc/pamac.conf
    sudo sed -i 's/^#CheckAURUpdates/CheckAURUpdates/' /etc/pamac.conf
fi

echo "=== 7. Manjaro Awesome Archiv-Konfiguration & Nord-Theme einrichten ==="
cd /tmp
rm -rf desktop-settings awesome-copycats-nord
git clone --depth=1 https://github.com
git clone --depth=1 https://github.com awesome-copycats-nord

mkdir -p ~/.config_backup
[ -d ~/.config/awesome ] && mv ~/.config/awesome ~/.config_backup/awesome_$(date +%s)

# Manjaro Skel-Dateien (picom, rofi, Xresources, awesome) kopieren
cp -r /tmp/desktop-settings/community/awesome/skel/. ~/

# Nord-Themes in das Awesome-Verzeichnis kopieren
mkdir -p ~/.config/awesome/themes
cp -r /tmp/awesome-copycats-nord/themes/* ~/.config/awesome/themes/

# Moderne rc.lua im Manjaro-Stil mit Nord-Theme & Super+Enter einrichten
if [ -f /tmp/awesome-copycats-nord/rc.lua ]; then
    cp /tmp/awesome-copycats-nord/rc.lua ~/.config/awesome/rc.lua
fi

RC_LUA="$HOME/.config/awesome/rc.lua"
if [ -f "$RC_LUA" ]; then
    sed -i 's/local chosen_theme = .*/local chosen_theme = "multicolor"/' "$RC_LUA"
    sed -i 's/local terminal = .*/local terminal = "alacritty"/' "$RC_LUA"
    sed -i 's/local browser = .*/local browser = "firefox"/' "$RC_LUA"
    sed -i 's/urxvt/alacritty/g' "$RC_LUA"
    sed -i 's/terminator/alacritty/g' "$RC_LUA"
fi

echo "=== 8. Nord-Wallpaper & Nitrogen konfigurieren ==="
WALL_DIR="$HOME/Bilder/Wallpapers"
mkdir -p "$WALL_DIR" ~/.config/nitrogen
curl -fL "https://githubusercontent.com" -o "$WALL_DIR/nord-arch.png"

cat <<EOF > ~/.config/nitrogen/bg-saved.cfg
[xin_-1]
file=$WALL_DIR/nord-arch.png
mode=5
bgcolor=#2e3440
EOF

echo "=== 9. GTK, Icons & LightDM out-of-the-box aktivieren ==="
mkdir -p ~/.config/gtk-3.0
cat <<EOF > ~/.config/gtk-3.0/settings.ini
[Settings]
gtk-theme-name=Nordic
gtk-icon-theme-name=Nordzy-dark
gtk-font-name=Noto Sans 10
gtk-cursor-theme-name=Breeze_Snow
gtk-application-prefer-dark-theme=1
EOF

sudo sed -i 's/^#greeter-session=.*/greeter-session=lightdm-gtk-greeter/' /etc/lightdm/lightdm.conf
sudo sed -i 's/^#user-session=.*/user-session=awesome/' /etc/lightdm/lightdm.conf
sudo sed -i 's/^#logind-check-graphical=.*/logind-check-graphical=true/' /etc/lightdm/lightdm.conf

cat <<EOF | sudo tee /etc/lightdm/lightdm-gtk-greeter.conf > /dev/null
[greeter]
theme-name=Nordic
icon-theme-name=Nordzy-dark
font-name=Noto Sans 10
background=#2e3440
EOF

sudo systemctl set-default graphical.target
sudo systemctl enable NetworkManager
sudo systemctl enable --force lightdm

echo "=== 10. Syntax-Check ==="
awesome -k
echo "=== FERTIG! Starte jetzt neu mit: sudo reboot ==="
