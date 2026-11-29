#!/usr/bin/env bash
set -e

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

echo "=== 4. makepkg beschleunigen ==="
sudo sed -i "s/^#MAKEFLAGS=.*/MAKEFLAGS=\"-j$(nproc)\"/" /etc/makepkg.conf
sudo sed -i 's/!\+debug/debug/g; s/\bdebug\b/!debug/g' /etc/makepkg.conf

echo "=== 5. AUR-Helper (yay) installieren ==="
if ! command -v yay &> /dev/null; then
    cd /tmp
    rm -rf yay
    git clone https://aur.archlinux.org/yay.git
    cd yay
    makepkg -si --noconfirm
    cd ~
    rm -rf /tmp/yay
fi

echo "=== 6. Pamac & Nord-Themes aus dem AUR installieren ==="
for pkg in nordic-theme nordzy-icon-theme pamac-aur; do
    yay -S --needed --noconfirm "$pkg" || echo "WARNUNG: $pkg übersprungen"
done
if [ -f /etc/pamac.conf ]; then
    sudo sed -i 's/^#EnableAUR/EnableAUR/' /etc/pamac.conf
    sudo sed -i 's/^#CheckAURUpdates/CheckAURUpdates/' /etc/pamac.conf
fi

echo "=== 7. Nord-Wallpaper einbinden ==="
WALL_DIR="$HOME/Bilder/Wallpapers"
WALL_FILE="$WALL_DIR/nord-wallpaper.png"
mkdir -p "$WALL_DIR" "$HOME/.config/nitrogen"
if [ ! -s "$WALL_FILE" ]; then
    python3 -c '
import zlib, struct
w, h = 1920, 1080
raw = b"".join(b"\x00" + b"\x2e\x34\x40" * w for _ in range(h))
def chunk(t, d):
    return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xffffffff)
png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(raw)) + chunk(b"IEND", b"")
open("'"$WALL_FILE"'", "wb").write(png)
'
fi
cat <<EOF > "$HOME/.config/nitrogen/bg-saved.cfg"
[xin_-1]
file=$WALL_FILE
mode=5
bgcolor=#2e3440
EOF

echo "=== 8. AwesomeWM (Copycats / Manjaro-Look) & Module einrichten ==="
rm -rf "$HOME/.config/awesome"
git clone --recursive https://github.com/lcpz/awesome-copycats.git "$HOME/.config/awesome"

# Fallback, falls Submodule nicht vollständig geladen wurden
if [ ! -d "$HOME/.config/awesome/lain/init.lua" ] && [ ! -f "$HOME/.config/awesome/lain/init.lua" ]; then
    rm -rf "$HOME/.config/awesome/lain"
    git clone https://github.com/lcpz/lain.git "$HOME/.config/awesome/lain"
fi
if [ ! -f "$HOME/.config/awesome/freedesktop/init.lua" ]; then
    rm -rf "$HOME/.config/awesome/freedesktop"
    git clone https://github.com/lcpz/awesome-freedesktop.git "$HOME/.config/awesome/freedesktop"
fi

cp "$HOME/.config/awesome/rc.lua.template" "$HOME/.config/awesome/rc.lua"
RC_LUA="$HOME/.config/awesome/rc.lua"

# Theme auf powerarrow-dark (Manjaro-Optik) und Alacritty als Standard-Terminal setzen
sed -i 's/local chosen_theme = .*/local chosen_theme = "powerarrow-dark"/' "$RC_LUA"
sed -i 's/local terminal     = .*/local terminal     = "alacritty"/' "$RC_LUA"
sed -i 's/local browser      = .*/local browser      = "firefox"/' "$RC_LUA"
sed -i 's/"urxvtc"/"alacritty"/g; s/"urxvt"/"alacritty"/g; s/"xterm"/"alacritty"/g' "$RC_LUA"
sed -i 's/urxvtc/alacritty/g; s/urxvt/alacritty/g; s/xterm/alacritty/g' "$RC_LUA"

THEME_LUA="$HOME/.config/awesome/themes/powerarrow-dark/theme.lua"
if [ -f "$THEME_LUA" ]; then
    sed -i "s|theme.wallpaper.*|theme.wallpaper = \"$WALL_FILE\"|" "$THEME_LUA"
fi

# Autostart & Manjaro-Keybindings sauber ans Ende anhängen (hier sind awful & gears bereits geladen)
cat << 'EOF' >> "$RC_LUA"

-- === Autostart (nur einmal pro Sitzung) ===
local function run_once(cmd)
    local findme = cmd
    local firstspace = cmd:find(" ")
    if firstspace then
        findme = cmd:sub(0, firstspace - 1)
    end
    awful.spawn.with_shell(string.format("pgrep -u $USER -x %s > /dev/null || (%s)", findme, cmd))
end

run_once("picom -b")
run_once("nm-applet")
run_once("volumeicon")
run_once("xfce4-power-manager")
awful.spawn.with_shell("nitrogen --restore")
awful.spawn.with_shell("pgrep -f polkit-gnome-authentication-agent-1 > /dev/null || /usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1 &")

-- === Manjaro Keybindings ===
root.keys(gears.table.join(
    root.keys(),
    awful.key({ "Mod4" }, "Return", function () awful.spawn("alacritty") end,
              {description = "open alacritty", group = "launcher"}),
    awful.key({ "Mod4" }, "d", function () awful.spawn("rofi -show drun") end,
              {description = "rofi launcher", group = "launcher"}),
    awful.key({ "Mod4" }, "q", function () if client.focus then client.focus:kill() end end,
              {description = "close focused window", group = "client"})
))
EOF

echo "=== 9. Alacritty-Basis-Konfiguration (kompatibel mit VM & Hardware) ==="
mkdir -p "$HOME/.config/alacritty"
cat <<EOF > "$HOME/.config/alacritty/alacritty.toml"
[font]
size = 11.0

[font.normal]
family = "JetBrainsMono Nerd Font"
style = "Regular"

[window]
opacity = 0.95
padding = { x = 8, y = 8 }
EOF

echo "=== 10. GTK, Icons & LightDM aktivieren ==="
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

echo "=== 11. Prüfung ==="
ls -lh "$HOME/.config/awesome/rc.lua" "$WALL_FILE"
awesome -k

echo "=== FERTIG! Bitte jetzt 'sudo reboot' ausführen. ==="
