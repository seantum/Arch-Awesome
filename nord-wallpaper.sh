#!/usr/bin/env bash
set -e

echo "=== 1. System aktualisieren & Basis-Pakete installieren ==="
sudo pacman -Syu --noconfirm
sudo pacman -S --needed --noconfirm \
    base-devel git wget curl unzip \
    xorg-server xorg-xinit xorg-xrandr xorg-xsetroot \
    awesome picom rofi lightdm lightdm-gtk-greeter \
    alacritty pcmanfm firefox \
    volumeicon network-manager-applet xfce4-power-manager \
    lxappearance nitrogen flameshot polkit-gnome \
    noto-fonts ttf-dejavu ttf-jetbrains-mono-nerd xcursor-breeze \
    lua lua-lgi

echo "=== 2. AUR-Helper (yay) installieren, falls nicht vorhanden ==="
if ! command -v yay &> /dev/null; then
    cd /tmp
    git clone https://archlinux.org
    cd yay-bin
    makepkg -si --noconfirm
    cd ~
fi

echo "=== 3. Lua-Module & Nordic-Themes aus dem AUR installieren ==="
yay -S --needed --noconfirm \
    lain-git \
    awesome-freedesktop-git \
    nordic-theme \
    nordzy-icon-theme

echo "=== 4. Manjaro Awesome Archiv-Konfiguration (Skel) laden ==="
cd /tmp
rm -rf desktop-settings
git clone --depth=1 https://github.com

# Backup bestehender Configs anlegen
mkdir -p ~/.config_backup
[ -d ~/.config/awesome ] && cp -r ~/.config/awesome ~/.config_backup/

# Manjaro Skel-Dateien ins Home-Verzeichnis kopieren
cp -rn desktop-settings/community/awesome/skel/. ~/

echo "=== 5. Nordic-Theme für AwesomeWM (Copycats Nord) einrichten ==="
rm -rf /tmp/awesome-copycats-nord
git clone --depth=1 https://github.com /tmp/awesome-copycats-nord
mkdir -p ~/.config/awesome/themes
cp -r /tmp/awesome-copycats-nord/themes/* ~/.config/awesome/themes/

# In der Manjaro rc.lua das Theme auf 'multicolor' (Nord-Variante) umstellen und Terminal setzen
RC_LUA="$HOME/.config/awesome/rc.lua"
if [ -f "$RC_LUA" ]; then
    sed -i 's/local chosen_theme = .*/local chosen_theme = "multicolor"/' "$RC_LUA"
    sed -i 's/local terminal = .*/local terminal = "alacritty"/' "$RC_LUA"
    sed -i 's/local browser = .*/local browser = "firefox"/' "$RC_LUA"
fi

echo "=== 6. GTK- & Icon-Theme global auf Nordic setzen ==="
mkdir -p ~/.config/gtk-3.0
cat <<EOF > ~/.config/gtk-3.0/settings.ini
[Settings]
gtk-theme-name=Nordic
gtk-icon-theme-name=Nordzy-dark
gtk-font-name=Noto Sans 10
gtk-cursor-theme-name=Breeze_Snow
gtk-application-prefer-dark-theme=1
EOF

# LightDM Greeter an Nord anpassen
sudo sed -i 's/^#theme-name=.*/theme-name=Nordic/' /etc/lightdm/lightdm-gtk-greeter.conf
sudo sed -i 's/^#icon-theme-name=.*/icon-theme-name=Nordzy-dark/' /etc/lightdm/lightdm-gtk-greeter.conf
sudo sed -i 's/^#background=.*/background=#2e3440/' /etc/lightdm/lightdm-gtk-greeter.conf

echo "=== 7. Dienste aktivieren & Konfiguration prüfen ==="
sudo systemctl enable NetworkManager
sudo systemctl enable lightdm

echo "Prüfe AwesomeWM-Konfiguration auf Syntaxfehler:"
awesome -k

echo "=== Fertig! Bitte starte deine VM jetzt neu (sudo reboot). ==="
