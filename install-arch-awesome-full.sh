#!/usr/bin/env bash
set -e

echo "=== 1. System aktualisieren & Basis-Tools installieren ==="
sudo pacman -Syu --noconfirm
sudo pacman -S --needed --noconfirm \
    base-devel git wget curl unzip p7zip unrar \
    xorg-server xorg-xinit xorg-xrandr xorg-xsetroot \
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
    network-manager-applet xfce4-power-manager \
    lxappearance arandr nitrogen clipit conky numlockx xdotool \
    gparted htop btop fastfetch timeshift \
    noto-fonts noto-fonts-emoji ttf-dejavu ttf-jetbrains-mono-nerd xcursor-breeze

echo "=== 3. AUR-Helper (yay) installieren ==="
if ! command -v yay &> /dev/null; then
    cd /tmp
    rm -rf yay-bin
    git clone https://archlinux.org
    cd yay-bin
    makepkg -si --noconfirm
    cd ~
fi

echo "=== 4. Pamac (GUI-Paketmanager) & Awesome-Erweiterungen aus dem AUR installieren ==="
# libpamac-aur und pamac-aur liefern die bekannte Manjaro-Softwareverwaltung
yay -S --needed --noconfirm \
    libpamac-aur \
    pamac-aur \
    lain-git \
    awesome-freedesktop-git \
    nordic-theme \
    nordzy-icon-theme

# AUR-Unterstützung in Pamac direkt aktivieren
if [ -f /etc/pamac.conf ]; then
    sudo sed -i 's/^#EnableAUR/EnableAUR/' /etc/pamac.conf
    sudo sed -i 's/^#CheckAURUpdates/CheckAURUpdates/' /etc/pamac.conf
fi

echo "=== 5. Manjaro Awesome Archiv-Konfiguration (Skel) einspielen ==="
cd /tmp
rm -rf desktop-settings
git clone --depth=1 https://github.com

mkdir -p ~/.config_backup
[ -d ~/.config/awesome ] && cp -r ~/.config/awesome ~/.config_backup/
cp -rn desktop-settings/community/awesome/skel/. ~/

echo "=== 6. Nordic-Theme für AwesomeWM, GTK & LightDM aktivieren ==="
rm -rf /tmp/awesome-copycats-nord
git clone --depth=1 https://github.com /tmp/awesome-copycats-nord
mkdir -p ~/.config/awesome/themes
cp -r /tmp/awesome-copycats-nord/themes/* ~/.config/awesome/themes/

RC_LUA="$HOME/.config/awesome/rc.lua"
if [ -f "$RC_LUA" ]; then
    sed -i 's/local chosen_theme = .*/local chosen_theme = "multicolor"/' "$RC_LUA"
    sed -i 's/local terminal = .*/local terminal = "alacritty"/' "$RC_LUA"
    sed -i 's/local browser = .*/local browser = "firefox"/' "$RC_LUA"
fi

mkdir -p ~/.config/gtk-3.0
cat <<EOF > ~/.config/gtk-3.0/settings.ini
[Settings]
gtk-theme-name=Nordic
gtk-icon-theme-name=Nordzy-dark
gtk-font-name=Noto Sans 10
gtk-cursor-theme-name=Breeze_Snow
gtk-application-prefer-dark-theme=1
EOF

sudo sed -i 's/^#theme-name=.*/theme-name=Nordic/' /etc/lightdm/lightdm-gtk-greeter.conf
sudo sed -i 's/^#icon-theme-name=.*/icon-theme-name=Nordzy-dark/' /etc/lightdm/lightdm-gtk-greeter.conf
sudo sed -i 's/^#background=.*/background=#2e3440/' /etc/lightdm/lightdm-gtk-greeter.conf

echo "=== 7. Dienste aktivieren & Config testen ==="
sudo systemctl enable NetworkManager
sudo systemctl enable lightdm

awesome -k
echo "=== Installation abgeschlossen! Starte deine VM jetzt mit 'sudo reboot' neu. ==="
