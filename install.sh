#!/usr/bin/env bash
# =============================================================================
# Arch Linux -> AwesomeWM im Stil der Manjaro Awesome Edition (Community)
# Voraussetzung: frische Installation mit archinstall (offizielles ISO),
#                normaler Benutzer mit sudo-Rechten, Internetverbindung.
#
# Aufruf:   bash install.sh
# Optionen (Umgebungsvariablen, Standard in Klammern):
#   KEYMAP_X11=de       X11-Tastaturlayout (de, at, ch, us ...)
#   INSTALL_PAMAC=1     pamac-aur aus dem AUR bauen (0 = überspringen, spart viel Zeit)
#   DESKTOP_ICONS=0     1 = pcmanfm als Desktop-Manager (Icons, Rechtsklick-Menü)
#                       statt reinem Hintergrundbild über nitrogen
# Beispiel: KEYMAP_X11=at INSTALL_PAMAC=0 bash install.sh
# Log:      ~/arch-awesome-install.log
#
# Danach: neu starten, in Awesome anmelden, dann post-install.sh ausführen.
# =============================================================================
set -euo pipefail

KEYMAP_X11="${KEYMAP_X11:-de}"      # X11-Tastaturlayout (de, at, ch, us ...)
INSTALL_PAMAC="${INSTALL_PAMAC:-1}" # 1 = pamac-aur aus dem AUR bauen (dauert lange)
DESKTOP_ICONS="${DESKTOP_ICONS:-0}" # 1 = pcmanfm --desktop statt nitrogen
LOG="$HOME/arch-awesome-install.log"

info()  { printf '\n\033[1;34m=== %s ===\033[0m\n' "$*"; }
warn()  { printf '\033[1;33mWARNUNG: %s\033[0m\n' "$*"; }
die()   { printf '\033[1;31mFEHLER: %s\033[0m\n' "$*" >&2; exit 1; }

if [ "$EUID" -eq 0 ]; then
    die "Bitte als normaler Benutzer ausführen (nicht mit sudo/root)!"
fi
command -v sudo >/dev/null || die "sudo ist nicht installiert (als root: pacman -S sudo, Benutzer in Gruppe wheel)."

exec > >(tee -a "$LOG") 2>&1

# --- sudo-Timestamp wach halten (lange AUR-Builds) ---------------------------
sudo -v || die "sudo-Authentifizierung fehlgeschlagen (hat der Benutzer sudo-Rechte?)."
( while true; do sudo -n true; sleep 50; kill -0 "$$" 2>/dev/null || exit; done ) 2>/dev/null &
SUDO_KEEPALIVE_PID=$!
trap 'kill "$SUDO_KEEPALIVE_PID" 2>/dev/null || true' EXIT

curl -fsI --max-time 10 https://archlinux.org >/dev/null 2>&1 || die "Keine Internetverbindung."

# --- Hilfsfunktion: nur Pakete installieren, die es in den Repos gibt --------
install_official() {
    local avail=() missing=() p
    for p in "$@"; do
        if pacman -Si "$p" &>/dev/null; then avail+=("$p"); else missing+=("$p"); fi
    done
    if [ "${#missing[@]}" -gt 0 ]; then
        warn "Nicht in den offiziellen Repos gefunden (übersprungen): ${missing[*]}"
    fi
    if [ "${#avail[@]}" -gt 0 ]; then
        sudo pacman -S --needed --noconfirm "${avail[@]}"
    fi
    return 0
}

# =============================================================================
info "1. System aktualisieren & Grafik-Basis"
# =============================================================================
# Keyring zuerst, sonst gibt es bei älteren ISOs gelegentlich PGP-Fehler
sudo pacman -Sy --needed --noconfirm archlinux-keyring
sudo pacman -Su --noconfirm

install_official \
    base-devel git wget curl unzip p7zip unrar python \
    xorg-server xorg-xinit xorg-xrandr xorg-xsetroot xorg-xset xterm mesa \
    awesome picom rofi dmenu \
    lightdm lightdm-gtk-greeter light-locker \
    lua lua-lgi polkit-gnome archlinux-appstream-data xdg-user-dirs

# Kernkomponenten müssen da sein, sonst hat das Weitermachen keinen Sinn
for core in awesome lightdm lightdm-gtk-greeter xorg-server picom; do
    pacman -Q "$core" &>/dev/null || die "Kernpaket '$core' ist nicht installiert."
done

# =============================================================================
info "2. Audio-Stack (PipeWire) & Manjaro-Awesome-Programme"
# =============================================================================
install_official \
    pipewire pipewire-pulse pipewire-alsa wireplumber alsa-utils pavucontrol volumeicon

install_official \
    alacritty rxvt-unicode zsh zsh-completions \
    pcmanfm gvfs gvfs-mtp gvfs-smb file-roller ranger \
    firefox thunderbird transmission-gtk \
    vlc audacious \
    viewnior gimp flameshot \
    libreoffice-fresh evince mousepad vim \
    networkmanager network-manager-applet xfce4-power-manager \
    lxappearance arandr nitrogen numlockx xdotool \
    gparted htop btop fastfetch timeshift \
    noto-fonts noto-fonts-emoji ttf-dejavu ttf-jetbrains-mono-nerd \
    adwaita-icon-theme libcanberra \
    firefox-i18n-de thunderbird-i18n-de libreoffice-fresh-de hunspell-de

# =============================================================================
info "3. Gast-Tools für virtuelle Maschinen (falls zutreffend)"
# =============================================================================
VIRT="$(systemd-detect-virt 2>/dev/null || true)"
case "$VIRT" in
    oracle)
        install_official virtualbox-guest-utils
        sudo systemctl enable vboxservice
        getent group vboxsf >/dev/null && sudo usermod -aG vboxsf "$USER"
        ;;
    vmware)
        install_official open-vm-tools
        sudo systemctl enable vmtoolsd vmware-vmblock-fuse
        ;;
    kvm|qemu)
        install_official spice-vdagent qemu-guest-agent
        sudo systemctl enable qemu-guest-agent || true
        ;;
    *) echo "Keine unterstützte VM erkannt ('${VIRT:-none}') - überspringe." ;;
esac

# =============================================================================
info "4. makepkg beschleunigen"
# =============================================================================
sudo sed -i "s/^#\?MAKEFLAGS=.*/MAKEFLAGS=\"-j$(nproc)\"/" /etc/makepkg.conf
# Debug-Pakete abschalten (nur in der OPTIONS-Zeile)
sudo sed -i '/^OPTIONS=/{s/!debug/debug/;s/\bdebug\b/!debug/}' /etc/makepkg.conf

# =============================================================================
info "5. AUR-Helper (yay) installieren"
# =============================================================================
if ! command -v yay &>/dev/null; then
    rm -rf /tmp/yay-build
    git clone https://aur.archlinux.org/yay.git /tmp/yay-build
    ( cd /tmp/yay-build && makepkg -si --noconfirm )
    rm -rf /tmp/yay-build
fi

# =============================================================================
info "6. AUR-Pakete: Nord-Themes, Clipboard-Manager (+ optional pamac)"
# =============================================================================
AUR_PKGS=(nordic-theme nordzy-icon-theme clipit)
[ "$INSTALL_PAMAC" = "1" ] && AUR_PKGS+=(pamac-aur)

for pkg in "${AUR_PKGS[@]}"; do
    yay -S --needed --noconfirm "$pkg" || warn "AUR-Paket $pkg übersprungen"
done

if [ -f /etc/pamac.conf ]; then
    sudo sed -i 's/^#EnableAUR/EnableAUR/; s/^#CheckAURUpdates/CheckAURUpdates/' /etc/pamac.conf
fi

# =============================================================================
info "7. Nord-Wallpaper erzeugen"
# =============================================================================
WALL_DIR="$HOME/Bilder/Wallpapers"
WALL_FILE="$WALL_DIR/nord-wallpaper.png"
mkdir -p "$WALL_DIR" "$HOME/.config/nitrogen"
if [ ! -s "$WALL_FILE" ]; then
    WALL_FILE="$WALL_FILE" python3 - <<'PY'
import os, struct, zlib
w, h = 1920, 1080
raw = b"".join(b"\x00" + b"\x2e\x34\x40" * w for _ in range(h))
def chunk(t, d):
    return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xffffffff)
png = (b"\x89PNG\r\n\x1a\n"
       + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
       + chunk(b"IDAT", zlib.compress(raw))
       + chunk(b"IEND", b""))
with open(os.environ["WALL_FILE"], "wb") as f:
    f.write(png)
PY
fi
cat > "$HOME/.config/nitrogen/bg-saved.cfg" <<EOF
[xin_-1]
file=$WALL_FILE
mode=5
bgcolor=#2e3440
EOF

# =============================================================================
info "8. AwesomeWM (Copycats, powerarrow-dark) einrichten"
# =============================================================================
AWESOME_DIR="$HOME/.config/awesome"
if [ -e "$AWESOME_DIR" ]; then
    BACKUP="$AWESOME_DIR.bak.$(date +%Y%m%d-%H%M%S)"
    mv "$AWESOME_DIR" "$BACKUP"
    echo "Bestehende Awesome-Konfiguration gesichert nach: $BACKUP"
fi
mkdir -p "$HOME/.config"

git clone --depth 1 --recurse-submodules --shallow-submodules \
    https://github.com/lcpz/awesome-copycats.git "$AWESOME_DIR"

# Fallback, falls Submodule nicht vollständig geladen wurden
if [ ! -f "$AWESOME_DIR/lain/init.lua" ]; then
    rm -rf "$AWESOME_DIR/lain"
    git clone --depth 1 https://github.com/lcpz/lain.git "$AWESOME_DIR/lain"
fi
if [ ! -f "$AWESOME_DIR/freedesktop/init.lua" ]; then
    rm -rf "$AWESOME_DIR/freedesktop"
    git clone --depth 1 https://github.com/lcpz/awesome-freedesktop.git "$AWESOME_DIR/freedesktop"
fi

RC_LUA="$AWESOME_DIR/rc.lua"
THEME_LUA="$AWESOME_DIR/themes/powerarrow-dark/theme.lua"
[ -f "$AWESOME_DIR/rc.lua.template" ] || die "rc.lua.template fehlt - Copycats-Repo hat sich geändert?"
[ -f "$THEME_LUA" ] || die "Theme powerarrow-dark nicht gefunden."
cp "$AWESOME_DIR/rc.lua.template" "$RC_LUA"

# Theme, Terminal, Browser
sed -i -E 's|^local chosen_theme[[:space:]]*=.*|local chosen_theme = "powerarrow-dark"|' "$RC_LUA"
sed -i -E 's|^local terminal[[:space:]]*=.*|local terminal     = "alacritty"|' "$RC_LUA"
sed -i -E 's|^local browser[[:space:]]*=.*|local browser      = "firefox"|' "$RC_LUA"
sed -i 's/"urxvtc"/"alacritty"/g; s/"urxvt"/"alacritty"/g; s/"xterm"/"alacritty"/g' "$RC_LUA"

grep -q 'chosen_theme = "powerarrow-dark"' "$RC_LUA" || warn "Theme-Zeile in rc.lua nicht angepasst - bitte manuell prüfen."
grep -q 'local terminal.*"alacritty"'      "$RC_LUA" || warn "Terminal-Zeile in rc.lua nicht angepasst - bitte manuell prüfen."

# Wallpaper & Schrift im Theme (Terminus wird von Pango nicht als Bitmap-Font gerendert)
sed -i -E "s|^theme\.wallpaper[[:space:]]*=.*|theme.wallpaper = \"$WALL_FILE\"|" "$THEME_LUA"
sed -i -E 's|^theme\.font[[:space:]]*=.*|theme.font = "JetBrainsMono Nerd Font 9"|' "$THEME_LUA"

# --- Copycats-Bugs im Theme (nil-Werte -> "attempt to compare nil with number") ---
# Fix 1: Batterie-Widget: "not bat_now.perc and tonumber(...) <= 5" vergleicht nil mit
#        einer Zahl, sobald bat_now.perc leer ist (VM, Desktop-PC).
grep -q 'not bat_now\.perc and' "$THEME_LUA" && \
    sed -i 's/not bat_now\.perc and/bat_now.perc and/g' "$THEME_LUA"
# Fix 2: Batterie-Anzeige darf bei leerem Wert nicht an nil scheitern.
grep -q '" " \.\. bat_now\.perc \.\.' "$THEME_LUA" && \
    sed -i 's/" " \.\. bat_now\.perc \.\./" " .. (bat_now.perc or 0) ../g' "$THEME_LUA"
# Fix 3: Lautstärke-Widget: volume_now.level ist nil, wenn amixer nichts liefert
#        (kein Audiogerät / kein Mixer 'Master', z. B. in VMs).
if grep -q 'volume_now\.level' "$THEME_LUA" && ! grep -q 'volume_now\.level or 0' "$THEME_LUA"; then
    sed -i 's/\bvolume_now\.level\b/(volume_now.level or 0)/g' "$THEME_LUA"
fi

# Awesome-Prompt (Mod+r / Mod+x) und Menubar speichern ihre Historie in ~/.cache/awesome;
# fehlt das Verzeichnis, kann das zu "attempt to index a nil value" in prompt.lua führen.
mkdir -p "${XDG_CACHE_HOME:-$HOME/.cache}/awesome"

# --- Autostart ans Ende der rc.lua (awful & gears sind dort bereits geladen) --
# pgrep -x vergleicht nur die ersten 15 Zeichen des Prozessnamens -> kürzen.
cat >> "$RC_LUA" <<'LUA'

-- === Autostart (nur einmal pro Sitzung) ===
local function run_once(cmd)
    local prog = cmd:match("^(%S+)")
    prog = prog:match("([^/]+)$"):sub(1, 15)
    awful.spawn.with_shell(string.format("pgrep -u $USER -x '%s' > /dev/null || (%s)", prog, cmd))
end

awful.spawn.with_shell("xsetroot -cursor_name left_ptr")
run_once("picom -b")
run_once("nm-applet")
run_once("volumeicon")
run_once("xfce4-power-manager")
run_once("light-locker --lock-on-suspend")
run_once("clipit")
run_once("/usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1")
awful.spawn.with_shell("numlockx on")
LUA

if [ "$DESKTOP_ICONS" = "1" ]; then
    # pcmanfm als Desktop-Manager: Icons + Rechtsklick-Menü; Hintergrund aus dessen Konfiguration
    install_official pcmanfm
    mkdir -p "$HOME/.config/pcmanfm/default"
    cat > "$HOME/.config/pcmanfm/default/desktop-items-0.conf" <<EOF
[*]
wallpaper_mode=crop
wallpaper=$WALL_FILE
desktop_bg=#2e3440
desktop_fg=#eceff4
desktop_shadow=#000000
show_wm_menu=0
sort=mtime;ascending;
show_documents=0
show_trash=1
show_mounts=0
EOF
    cat >> "$RC_LUA" <<'LUA'
awful.spawn.with_shell("pgrep -f '[p]cmanfm --desktop' > /dev/null || pcmanfm --desktop")
LUA
else
    cat >> "$RC_LUA" <<'LUA'
awful.spawn.with_shell("nitrogen --restore")
LUA
fi

# --- Manjaro-Keybindings, aber nur auf freien Tasten (Mod+Return existiert schon) ---
key_free() { ! grep -qE "\{ *modkey[ ,]*\}, *\"$1\"" "$RC_LUA"; }

if key_free d; then ROFI_MODS='{ "Mod4" }'; else ROFI_MODS='{ "Mod4", "Shift" }'; fi
if key_free q; then CLOSE_MODS='{ "Mod4" }'; else CLOSE_MODS='{ "Mod4", "Shift" }'; fi

cat >> "$RC_LUA" <<LUA

-- === Zusätzliche Keybindings (Rofi-Launcher, Fenster schließen) ===
root.keys(gears.table.join(
    root.keys(),
    awful.key(${ROFI_MODS}, "d", function () awful.spawn("rofi -show drun") end,
              {description = "rofi launcher", group = "launcher"}),
    awful.key(${CLOSE_MODS}, "q", function () if client.focus then client.focus:kill() end end,
              {description = "close focused window", group = "client"})
))
LUA

# =============================================================================
info "9. Alacritty-Basis-Konfiguration"
# =============================================================================
mkdir -p "$HOME/.config/alacritty"
cat > "$HOME/.config/alacritty/alacritty.toml" <<'EOF'
[font]
size = 11.0

[font.normal]
family = "JetBrainsMono Nerd Font"
style = "Regular"

[window]
opacity = 0.95
padding = { x = 8, y = 8 }
EOF

# =============================================================================
info "10. GTK, Cursor, Tastaturlayout & LightDM"
# =============================================================================
for v in 3.0 4.0; do
    mkdir -p "$HOME/.config/gtk-$v"
    cat > "$HOME/.config/gtk-$v/settings.ini" <<'EOF'
[Settings]
gtk-theme-name=Nordic
gtk-icon-theme-name=Nordzy-dark
gtk-font-name=Noto Sans 10
gtk-cursor-theme-name=Adwaita
gtk-application-prefer-dark-theme=1
EOF
done

# Cursor-Theme auch für Nicht-GTK-Programme und den Root-Window
mkdir -p "$HOME/.icons/default"
cat > "$HOME/.icons/default/index.theme" <<'EOF'
[Icon Theme]
Name=Default
Inherits=Adwaita
EOF

# X11-Tastaturlayout (archinstall setzt oft nur die Konsole)
sudo localectl set-x11-keymap "$KEYMAP_X11" || warn "X11-Keymap konnte nicht gesetzt werden."

# LightDM per Drop-in statt sed auf auskommentierte Zeilen
sudo mkdir -p /etc/lightdm/lightdm.conf.d
sudo tee /etc/lightdm/lightdm.conf.d/50-awesome.conf >/dev/null <<'EOF'
[Seat:*]
greeter-session=lightdm-gtk-greeter
user-session=awesome
greeter-setup-script=/usr/bin/numlockx on
EOF

sudo tee /etc/lightdm/lightdm-gtk-greeter.conf >/dev/null <<'EOF'
[greeter]
theme-name=Nordic
icon-theme-name=Nordzy-dark
font-name=Noto Sans 10
cursor-theme-name=Adwaita
background=#2e3440
EOF

# NetworkManager statt systemd-networkd/iwd (Konflikte vermeiden)
for svc in systemd-networkd systemd-networkd.socket systemd-networkd-wait-online iwd; do
    if systemctl is-enabled "$svc" &>/dev/null; then
        warn "Deaktiviere $svc zugunsten von NetworkManager."
        sudo systemctl disable "$svc" || true
    fi
done

sudo systemctl set-default graphical.target
sudo systemctl enable NetworkManager
sudo systemctl enable --force lightdm

# =============================================================================
info "11. Prüfung"
# =============================================================================
ls -lh "$RC_LUA" "$WALL_FILE"
if awesome -k; then
    echo "Awesome-Konfiguration: Syntax OK."
else
    die "Syntaxfehler in $RC_LUA - bitte Ausgabe oben prüfen."
fi

cat <<EOF

=== FERTIG! ===
Jetzt neu starten:  sudo reboot
Danach in Awesome anmelden, ein Terminal öffnen (Mod+Return) und ausführen:  bash post-install.sh

Tipps:
  * Mod = Super-Taste. Mod+Return = Terminal, Mod+Shift+c = Fenster schließen, Mod+s = Hilfe.
  * Rofi-Launcher: Mod+d (falls die Taste schon belegt war: Mod+Shift+d)
  * Fehler beim Start? Awesome zeigt oben eine Meldung; Log: $LOG
  * Falls Alacritty in der VM nicht startet: LIBGL_ALWAYS_SOFTWARE=1 alacritty
EOF
