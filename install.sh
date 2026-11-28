#!/usr/bin/env bash

# Sicherstellen, dass das Skript NICHT als root läuft
if [ "$EUID" -eq 0 ]; then
  echo "FEHLER: Bitte führe dieses Skript als normaler Benutzer aus (nicht mit sudo)!"
  exit 1
fi

echo "=== 1. System & Grafik-Basis installieren ==="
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

echo "=== 3. VirtualBox Guest Utils aktivieren ==="
if systemd-detect-virt | grep -qi "oracle"; then
    sudo pacman -S --needed --noconfirm virtualbox-guest-utils
    sudo systemctl enable vboxservice
fi

echo "=== 4. makepkg beschleunigen (Multi-Core & ohne Debug-Pakete) ==="
sudo sed -i "s/^#MAKEFLAGS=.*/MAKEFLAGS=\"-j$(nproc)\"/" /etc/makepkg.conf
sudo sed -i 's/\bdebug\b/!debug/g' /etc/makepkg.conf

echo "=== 5. AUR-Helper (yay) installieren ==="
if ! command -v yay &> /dev/null; then
    cd /tmp
    rm -rf yay
    git clone https://archlinux.org
    cd yay
    makepkg -si --noconfirm
    cd ~
    rm -rf /tmp/yay
fi

echo "=== 6. Pamac, Lua-Module & Nord-Themes installieren ==="
for pkg in lain-git awesome-freedesktop-git nordic-theme nordzy-icon-theme libpamac-aur pamac-aur; do
    yay -S --needed --noconfirm "$pkg" || echo "WARNUNG: $pkg übersprungen"
done

if [ -f /etc/pamac.conf ]; then
    sudo sed -i 's/^#EnableAUR/EnableAUR/' /etc/pamac.conf
    sudo sed -i 's/^#CheckAURUpdates/CheckAURUpdates/' /etc/pamac.conf
fi

echo "=== 7. Nord-Wallpaper herunterladen & konfigurieren ==="
WALL_DIR="$HOME/Bilder/Wallpapers"
WALL_FILE="$WALL_DIR/nord-arch.png"
mkdir -p "$WALL_DIR" "$HOME/.config/nitrogen"
curl -fL "https://githubusercontent.com" -o "$WALL_FILE"

cat <<EOF > "$HOME/.config/nitrogen/bg-saved.cfg"
[xin_-1]
file=$WALL_FILE
mode=5
bgcolor=#2e3440
EOF

echo "=== 8. Manjaro Awesome Config & Nord-Theme direkt einrichten ==="
rm -rf "$HOME/.config/awesome"
mkdir -p "$HOME/.config/awesome/themes"

cd /tmp
rm -rf desktop-settings awesome-copycats
git clone --depth=1 https://github.com
git clone --depth=1 https://github.com

# Manjaro Skel-Dateien kopieren (picom, rofi, Xresources)
cp -rn /tmp/desktop-settings/community/awesome/skel/. "$HOME/" 2>/dev/null || true

# Copycats Themes und Basis-rc.lua kopieren
cp -r /tmp/awesome-copycats/themes/* "$HOME/.config/awesome/themes/"
cp /tmp/awesome-copycats/rc.lua.template "$HOME/.config/awesome/rc.lua"

# rc.lua auf Nord ('multicolor'), Alacritty, Firefox, Rofi & Autostart (inkl. Nitrogen) anpassen
RC_LUA="$HOME/.config/awesome/rc.lua"
sed -i 's/local chosen_theme = .*/local chosen_theme = "multicolor"/' "$RC_LUA"
sed -i 's/local terminal     = .*/local terminal     = "alacritty"/' "$RC_LUA"
sed -i 's/local browser      = .*/local browser      = "firefox"/' "$RC_LUA"
sed -i 's/urxvtc/alacritty/g; s/urxvt/alacritty/g; s/xterm/alacritty/g' "$RC_LUA"

# Autostart-Programme (Picom, Nitrogen Wallpaper, NetworkManager, Volume, Polkit) direkt in rc.lua anhängen
cat << 'EOF' >> "$RC_LUA"

-- === Manjaro Nord Autostart ===
awful.spawn.with_shell("picom -b")
awful.spawn.with_shell("nitrogen --restore")
awful.spawn.with_shell("nm-applet")
awful.spawn.with_shell("volumeicon")
awful.spawn.with_shell("xfce4-power-manager")
awful.spawn.with_shell("/usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1")

-- Zusätzliche Manjaro-Shortcuts (Super+Enter für Terminal, Super+D für Rofi)
awful.keyboard.append_global_keybindings({
    awful.key({ "Mod4" }, "Return", function () awful.spawn("alacritty") end,
              {description = "open alacritty", group = "launcher"}),
    awful.key({ "Mod4" }, "d", function () awful.spawn("rofi -show drun") end,
              {description = "rofi launcher", group = "launcher"}),
})
EOF

echo "=== 9. GTK, Icons & LightDM out-of-the-box aktivieren ==="
mkdir -p "$HOME/.config/gtk-3.0"
cat <<EOF > "$HOME/.config/gtk-3.0/settings.ini"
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

echo "=== 10. Prüfung ==="
ls -lh "$HOME/.config/awesome/rc.lua" "$WALL_FILE"
awesome -k
echo "=== ALLES BEREIT! Bitte jetzt 'sudo reboot' ausführen. ==="
