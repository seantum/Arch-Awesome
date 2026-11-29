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
    rm -rf yay-bin
    git clone https://aur.archlinux.org/yay-bin.git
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
git clone --depth=1 https://gitlab.manjaro.org/profiles-and-settings/desktop-settings.git

# Backup bestehender Configs anlegen
mkdir -p ~/.config_backup
[ -d ~/.config/awesome ] && cp -r ~/.config/awesome ~/.config_backup/

# Manjaro Skel-Dateien inklusive versteckter Ordner (.config) ins Home kopieren
cp -rT desktop-settings/community/awesome/skel/ ~/

echo "=== 5. Nordic-Theme & Wallpaper für AwesomeWM einrichten ==="
rm -rf /tmp/awesome-copycats
git clone --depth=1 https://github.com/lcpz/awesome-copycats.git /tmp/awesome-copycats
mkdir -p ~/.config/awesome/themes
cp -r /tmp/awesome-copycats/themes/* ~/.config/awesome/themes/

# Wallpaper-Ordner anlegen und ein passendes Nord-Wallpaper hinterlegen
mkdir -p ~/Pictures/Wallpapers
# Fallback: Standard-Wallpaper aus dem Copycats-Theme kopieren
cp ~/.config/awesome/themes/powerarrow-dark/wall.png ~/Pictures/Wallpapers/nord-wallpaper.png

# In der Manjaro rc.lua Theme, Terminal, Browser und Wallpaper setzen
RC_LUA="$HOME/.config/awesome/rc.lua"
if [ -f "$RC_LUA" ]; then
    sed -i 's/local chosen_theme = .*/local chosen_theme = "powerarrow-dark"/' "$RC_LUA"
    sed -i 's/local terminal = .*/local terminal = "alacritty"/' "$RC_LUA"
    sed -i 's/local browser = .*/local browser = "firefox"/' "$RC_LUA"
fi

# In der theme.lua den Wallpaper-Pfad fest auf das kopierte Bild setzen
THEME_LUA="$HOME/.config/awesome/themes/powerarrow-dark/theme.lua"
if [ -f "$THEME_LUA" ]; then
    sed -i "s|theme.wallpaper = .*|theme.wallpaper = \"$HOME/Pictures/Wallpapers/nord-wallpaper.png\"|" "$THEME_LUA"
fi

# Nitrogen ebenfalls auf das Wallpaper konfigurieren
mkdir -p ~/.config/nitrogen
cat <<EOF > ~/.config/nitrogen/bg-saved.cfg
[xin_-1]
file=$HOME/Pictures/Wallpapers/nord-wallpaper.png
mode=5
bgcolor=#2e3440
EOF

echo "=== 6. Funktionierende Picom-Konfiguration einrichten ==="
mkdir -p "$HOME/.config/picom"
cat << 'EOF' > "$HOME/.config/picom/picom.conf"
backend = "xrender";
vsync = true;

shadow = true;
shadow-radius = 12;
shadow-offset-x = -12;
shadow-offset-y = -12;
shadow-opacity = 0.45;

shadow-exclude = [
    "name = 'Notification'",
    "class_g = 'Conky'",
    "class_g ?= 'Notify-osd'",
    "class_g = 'Cairo-clock'",
    "class_g = 'slop'",
    "class_g = 'Polybar'",
    "_GTK_FRAME_EXTENTS@:c",
    "_NET_WM_STATE@:32a *= '_NET_WM_STATE_HIDDEN'"
];

fading = true;
fade-in-step = 0.03;
fade-out-step = 0.03;
fade-delta = 5;

fade-exclude = [
    "class_g = 'slop'"
];

inactive-opacity = 1.0;
active-opacity = 1.0;
frame-opacity = 1.0;
inactive-opacity-override = false;
inactive-dim = 0.0;
inactive-dim-fixed = true;

opacity-rule = [
    "95:class_g = 'Alacritty' && focused",
    "95:class_g = 'Alacritty' && !focused",
    "95:class_g = 'Rofi'"
];

mark-wmwin-focused = true;
mark-ovredir-focused = true;
detect-rounded-corners = true;
detect-client-opacity = true;
detect-transient = true;
use-damage = false;

wintypes:
{
    tooltip       = { fade = true; shadow = true; opacity = 0.95; focus = true; full-shadow = false; };
    dock          = { shadow = false; clip-shadow-above = true; };
    dnd           = { shadow = false; };
    popup_menu    = { opacity = 0.95; shadow = true; };
    dropdown_menu = { opacity = 0.95; shadow = true; };
    utility       = { shadow = false; };
};
EOF

echo "=== 7. GTK- & Icon-Theme global auf Nordic setzen ==="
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

echo "=== 8. Dienste aktivieren & Konfiguration prüfen ==="
sudo systemctl enable NetworkManager
sudo systemctl enable lightdm

echo "Prüfe AwesomeWM-Konfiguration auf Syntaxfehler:"
awesome -k

echo "=== Fertig! Bitte starte deine VM jetzt neu (sudo reboot). ==="
