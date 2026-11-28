#!/usr/bin/env bash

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

echo "=== 6. Pamac, Nord-Themes & Nord-Wallpapers aus dem AUR installieren ==="
for pkg in nordic-theme nordzy-icon-theme nordic-wallpapers libpamac-aur pamac-aur; do
    yay -S --needed --noconfirm "$pkg" || echo "WARNUNG: $pkg übersprungen"
done

if [ -f /etc/pamac.conf ]; then
    sudo sed -i 's/^#EnableAUR/EnableAUR/' /etc/pamac.conf
    sudo sed -i 's/^#CheckAURUpdates/CheckAURUpdates/' /etc/pamac.conf
fi

echo "=== 7. Nord-Wallpaper einbinden ==="
WALL_DIR="$HOME/Bilder/Wallpapers"
WALL_FILE="$WALL_DIR/nord-arch.png"
mkdir -p "$WALL_DIR" "$HOME/.config/nitrogen"

# Nimmt ein echtes Bild aus dem installierten nordic-wallpapers Paket (Fallback: einfarbiges Nord-PNG via ImageMagick/Python oder GTK-Background)
FOUND_WALL=$(find /usr/share/backgrounds/nordic-wallpapers -type f \( -iname "*.png" -o -iname "*.jpg" \) 2>/dev/null | sort | head -n 1)

if [ -n "$FOUND_WALL" ]; then
    cp "$FOUND_WALL" "$WALL_FILE"
else
    # Fallback: Erzeugt ein sauberes #2e3440 Nord-Hintergrundbild direkt lokal mit Python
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

echo "=== 8. AwesomeWM Config inkl. Submodulen (lain & freedesktop) einrichten ==="
rm -rf "$HOME/.config/awesome"
git clone --recurse-submodules --remote-submodules --depth 1 https://github.com "$HOME/.config/awesome"
cp "$HOME/.config/awesome/rc.lua.template" "$HOME/.config/awesome/rc.lua"

RC_LUA="$HOME/.config/awesome/rc.lua"

sed -i 's/local chosen_theme = .*/local chosen_theme = "powerarrow-dark"/' "$RC_LUA"
sed -i 's/local terminal     = .*/local terminal     = "alacritty"/' "$RC_LUA"
sed -i 's/local browser      = .*/local browser      = "firefox"/' "$RC_LUA"
sed -i 's/urxvtc/alacritty/g; s/urxvt/alacritty/g; s/xterm/alacritty/g' "$RC_LUA"

THEME_LUA="$HOME/.config/awesome/themes/powerarrow-dark/theme.lua"
if [ -f "$THEME_LUA" ]; then
    sed -i "s|theme.wallpaper.*|theme.wallpaper = \"$WALL_FILE\"|" "$THEME_LUA"
fi

cat << 'EOF' >> "$RC_LUA"

-- === Autostart ===
awful.spawn.with_shell("picom -b")
awful.spawn.with_shell("nitrogen --restore")
awful.spawn.with_shell("nm-applet")
awful.spawn.with_shell("volumeicon")
awful.spawn.with_shell("xfce4-power-manager")
awful.spawn.with_shell("/usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1")

-- === Manjaro Keybindings ===
awful.keyboard.append_global_keybindings({
    awful.key({ "Mod4" }, "Return", function () awful.spawn("alacritty") end,
              {description = "open alacritty", group = "launcher"}),
    awful.key({ "Mod4" }, "d", function () awful.spawn("rofi -show drun") end,
              {description = "rofi launcher", group = "launcher"}),
})
EOF

echo "=== 9. GTK, Icons & LightDM aktivieren ==="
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
echo "=== FERTIG! Bitte jetzt 'sudo reboot' ausführen. ==="
