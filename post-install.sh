#!/usr/bin/env bash
# =============================================================================
# post-install.sh - Feinschliff nach arch-awesome-setup.sh
#
#   0. Fixes       Copycats-Bug im Theme (Batterie-Widget: "compare nil with number")
#   1. Rofi        Nord-Theme mit Icons
#   2. Zsh         Manjaro-Stil (Autosuggestions, Syntax-Highlighting,
#                  History-Suche, command-not-found, Starship-Prompt)
#   3. Picom       Schatten, Fading, runde Ecken (+ Blur auf echter Hardware)
#   4. Timeshift   automatische Snapshots (systemd-Timer), optional Autosnap
#
# Am besten im Terminal der laufenden Awesome-Sitzung starten (wegen Picom).
#
# Aufruf:   bash post-install.sh
# Optionen (Umgebungsvariablen, Standard in Klammern):
#   DO_FIXES=1  DO_ROFI=1  DO_ZSH=1  DO_PICOM=1  DO_TIMESHIFT=1   Teile abwählen mit 0
#   FIRST_SNAPSHOT=1      ersten Timeshift-Snapshot sofort anlegen (1)
#   INSTALL_AUTOSNAP=0    timeshift-autosnap (Snapshot vor jedem pacman-Update) (0)
# Beispiel: DO_ZSH=0 INSTALL_AUTOSNAP=1 bash post-install.sh
# Log: ~/post-install.log
# =============================================================================
set -euo pipefail

DO_FIXES="${DO_FIXES:-1}"
DO_ROFI="${DO_ROFI:-1}"
DO_ZSH="${DO_ZSH:-1}"
DO_PICOM="${DO_PICOM:-1}"
DO_TIMESHIFT="${DO_TIMESHIFT:-1}"
FIRST_SNAPSHOT="${FIRST_SNAPSHOT:-1}"
INSTALL_AUTOSNAP="${INSTALL_AUTOSNAP:-0}"
LOG="$HOME/post-install.log"
STAMP="$(date +%Y%m%d-%H%M%S)"

info()  { printf '\n\033[1;34m=== %s ===\033[0m\n' "$*"; }
warn()  { printf '\033[1;33mWARNUNG: %s\033[0m\n' "$*"; }
die()   { printf '\033[1;31mFEHLER: %s\033[0m\n' "$*" >&2; exit 1; }

[ "$EUID" -ne 0 ] || die "Bitte als normaler Benutzer ausführen (nicht mit sudo/root)!"
command -v sudo >/dev/null || die "sudo fehlt."

exec > >(tee -a "$LOG") 2>&1

sudo -v || die "sudo-Authentifizierung fehlgeschlagen."
( while true; do sudo -n true; sleep 50; kill -0 "$$" 2>/dev/null || exit; done ) 2>/dev/null &
SUDO_KEEPALIVE_PID=$!
trap 'kill "$SUDO_KEEPALIVE_PID" 2>/dev/null || true' EXIT

# --- Hilfsfunktionen ----------------------------------------------------------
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

backup_file() {   # bestehende Datei sichern, statt sie stillschweigend zu überschreiben
    if [ -e "$1" ]; then
        mv "$1" "$1.bak.$STAMP"
        echo "Gesichert: $1 -> $1.bak.$STAMP"
    fi
    return 0
}

sudo pacman -Syu --noconfirm   # aktuelle Paketdatenbank + kein Partial-Upgrade

# =============================================================================
if [ "$DO_FIXES" = "1" ]; then
info "0. Awesome-Theme-Fixes"
# =============================================================================
THEME_LUA="$HOME/.config/awesome/themes/powerarrow-dark/theme.lua"
if [ -f "$THEME_LUA" ]; then
    cp "$THEME_LUA" "$THEME_LUA.bak.$STAMP"
    CHANGED=0

    # Fix 1 - Batterie-Widget (Copycats-Bug): "not bat_now.perc and tonumber(...) <= 5"
    # vergleicht nil mit einer Zahl, sobald bat_now.perc leer ist (VM, Desktop-PC,
    # ACPI ohne Kapazitätsangabe) -> "attempt to compare nil with number".
    if grep -q 'not bat_now\.perc and' "$THEME_LUA"; then
        sed -i 's/not bat_now\.perc and/bat_now.perc and/g' "$THEME_LUA"
        CHANGED=1
        echo "Fix 1: Batterie-Bedingung korrigiert."
    fi
    # ... und die Anzeige selbst darf bei leerem Wert nicht an nil scheitern
    if grep -q '" " \.\. bat_now\.perc \.\.' "$THEME_LUA"; then
        sed -i 's/" " \.\. bat_now\.perc \.\./" " .. (bat_now.perc or 0) ../g' "$THEME_LUA"
        CHANGED=1
        echo "Fix 2: Batterie-Anzeige gegen leeren Wert abgesichert."
    fi

    # Fix 3 - Lautstärke-Widget: volume_now.level ist nil, wenn amixer nichts liefert
    # (kein Audiogerät/kein Mixer 'Master', z. B. in VMs) -> gleicher Fehler bei
    # "tonumber(volume_now.level) <= 50" bzw. beim Zusammensetzen der Anzeige.
    if grep -q 'volume_now\.level' "$THEME_LUA" && ! grep -q 'volume_now\.level or 0' "$THEME_LUA"; then
        sed -i 's/\bvolume_now\.level\b/(volume_now.level or 0)/g' "$THEME_LUA"
        CHANGED=1
        echo "Fix 3: Lautstärke-Widget gegen leeren Wert abgesichert."
    fi

    if [ "$CHANGED" = "1" ]; then
        echo "Backup des Originals: theme.lua.bak.$STAMP"
    else
        rm -f "$THEME_LUA.bak.$STAMP"
        echo "Theme war bereits repariert - nichts zu tun."
    fi
    # Awesome-Prompt (Mod+r / Mod+x) und Menubar speichern ihre Historie in ~/.cache/awesome;
    # fehlt das Verzeichnis, kann das zu "attempt to index a nil value" in prompt.lua führen.
    mkdir -p "${XDG_CACHE_HOME:-$HOME/.cache}/awesome"

    echo "Zeile 237 der theme.lua lautet jetzt:"
    sed -n '237p' "$THEME_LUA" || true

    if command -v awesome >/dev/null; then
        if awesome -k; then
            echo "Awesome-Konfiguration: Syntax OK (neu laden mit Super+Ctrl+R)."
        else
            warn "awesome -k meldet einen Fehler - bitte Ausgabe oben prüfen."
        fi
    fi
else
    warn "$THEME_LUA nicht gefunden - Fixes übersprungen."
fi
fi

# =============================================================================
if [ "$DO_ROFI" = "1" ]; then
info "1. Rofi: Nord-Theme"
# =============================================================================
install_official rofi
mkdir -p "$HOME/.config/rofi/themes"

cat > "$HOME/.config/rofi/themes/nord.rasi" <<'EOF'
/* Nord-Theme für Rofi (drun / run / window) */
* {
    nord0:  #2e3440;
    nord1:  #3b4252;
    nord2:  #434c5e;
    nord3:  #4c566a;
    nord4:  #d8dee9;
    nord6:  #eceff4;
    nord8:  #88c0d0;
    nord9:  #81a1c1;
    nord11: #bf616a;

    background-color: transparent;
    text-color:       @nord4;
}

window {
    width:            42%;
    background-color: @nord0;
    border:           2px;
    border-color:     @nord8;
    border-radius:    10px;
    padding:          10px;
}

mainbox {
    spacing:  10px;
    children: [ inputbar, listview ];
}

inputbar {
    padding:          10px 12px;
    spacing:          10px;
    background-color: @nord1;
    border-radius:    8px;
    children:         [ prompt, entry ];
}

prompt {
    text-color: @nord8;
}

entry {
    placeholder:       "Suchen ...";
    placeholder-color: @nord3;
    text-color:        @nord6;
}

listview {
    lines:        8;
    columns:      1;
    spacing:      4px;
    scrollbar:    false;
    fixed-height: true;
}

element {
    padding:       8px 10px;
    spacing:       10px;
    border-radius: 8px;
}

element normal.normal,
element alternate.normal {
    background-color: transparent;
    text-color:       @nord4;
}

element selected.normal {
    background-color: @nord8;
    text-color:       @nord0;
}

element normal.urgent,
element selected.urgent {
    text-color: @nord11;
}

element-icon {
    size:             1.4em;
    background-color: transparent;
}

element-text {
    background-color: transparent;
    text-color:       inherit;
    vertical-align:   0.5;
}
EOF

backup_file "$HOME/.config/rofi/config.rasi"
cat > "$HOME/.config/rofi/config.rasi" <<EOF
configuration {
    modi:                 "drun,run,window";
    show-icons:           true;
    icon-theme:           "Nordzy-dark";
    font:                 "JetBrainsMono Nerd Font 11";
    drun-display-format:  "{name}";
    display-drun:         " Apps";
    display-run:          " Run";
    display-window:       " Fenster";
}

@theme "$HOME/.config/rofi/themes/nord.rasi"
EOF
echo "Rofi-Theme installiert (Test: rofi -show drun)."
fi

# =============================================================================
if [ "$DO_ZSH" = "1" ]; then
info "2. Zsh im Manjaro-Stil"
# =============================================================================
install_official zsh zsh-completions zsh-autosuggestions zsh-syntax-highlighting \
                 zsh-history-substring-search starship pkgfile

# command-not-found-Datenbank (wie bei Manjaro) + automatische Aktualisierung
if command -v pkgfile >/dev/null; then
    sudo pkgfile --update || warn "pkgfile --update fehlgeschlagen (später erneut versuchen)."
    sudo systemctl enable --now pkgfile-update.timer || true
fi

# --- Starship-Prompt mit Nord-Palette ---
mkdir -p "$HOME/.config"
backup_file "$HOME/.config/starship.toml"
cat > "$HOME/.config/starship.toml" <<'EOF'
add_newline = false
palette = "nord"
format = """
$username$hostname$directory$git_branch$git_status$cmd_duration
$character"""

[palettes.nord]
nord3  = "#4c566a"
nord8  = "#88c0d0"
nord9  = "#81a1c1"
nord11 = "#bf616a"
nord13 = "#ebcb8b"
nord14 = "#a3be8c"

[username]
format = "[$user]($style)@"
style_user = "bold nord14"
style_root = "bold nord11"

[hostname]
ssh_only = false
format = "[$hostname]($style) "
style = "bold nord14"

[directory]
style = "bold nord8"
truncation_length = 3
truncation_symbol = "…/"

[git_branch]
symbol = " "
style = "nord9"

[git_status]
style = "nord13"

[cmd_duration]
min_time = 2000
style = "nord13"
format = "took [$duration]($style) "

[character]
success_symbol = "[❯](bold nord8)"
error_symbol = "[❯](bold nord11)"
EOF

# --- .zshrc ---
backup_file "$HOME/.zshrc"
cat > "$HOME/.zshrc" <<'EOF'
# ~/.zshrc - Manjaro-ähnliche Zsh-Konfiguration

# --- Historie ---
HISTFILE=~/.zsh_history
HISTSIZE=50000
SAVEHIST=50000
setopt APPEND_HISTORY SHARE_HISTORY INC_APPEND_HISTORY
setopt HIST_IGNORE_DUPS HIST_IGNORE_SPACE HIST_REDUCE_BLANKS

# --- Allgemeine Optionen ---
setopt AUTO_CD INTERACTIVE_COMMENTS NO_BEEP EXTENDED_GLOB

# --- Vervollständigung ---
autoload -Uz compinit && compinit
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"

# --- Tastenkürzel ---
bindkey -e
bindkey '^[[H'    beginning-of-line
bindkey '^[OH'    beginning-of-line
bindkey '^[[F'    end-of-line
bindkey '^[OF'    end-of-line
bindkey '^[[3~'   delete-char
bindkey '^[[1;5C' forward-word
bindkey '^[[1;5D' backward-word

# --- Aliase ---
alias ls='ls --color=auto'
alias ll='ls -lah --color=auto'
alias la='ls -A --color=auto'
alias grep='grep --color=auto'
alias ip='ip -color=auto'
alias df='df -h'
alias free='free -h'
alias update='sudo pacman -Syu'
alias yayu='yay -Syu'
alias orphans='pacman -Qtdq'

# --- command-not-found (pkgfile) ---
[ -f /usr/share/doc/pkgfile/command-not-found.zsh ] && source /usr/share/doc/pkgfile/command-not-found.zsh

# --- Plugins (syntax-highlighting muss zuletzt geladen werden) ---
[ -f /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh ] && \
    source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
ZSH_AUTOSUGGEST_STRATEGY=(history completion)

[ -f /usr/share/zsh/plugins/zsh-history-substring-search/zsh-history-substring-search.zsh ] && {
    source /usr/share/zsh/plugins/zsh-history-substring-search/zsh-history-substring-search.zsh
    bindkey '^[[A' history-substring-search-up
    bindkey '^[[B' history-substring-search-down
    bindkey '^[OA' history-substring-search-up
    bindkey '^[OB' history-substring-search-down
}

# --- Prompt ---
if command -v starship >/dev/null; then
    eval "$(starship init zsh)"
else
    PROMPT='%F{cyan}%n@%m%f %F{blue}%~%f %# '
fi

[ -f /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ] && \
    source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
EOF

# Login-Shell auf zsh setzen (greift nach Neuanmeldung)
sudo usermod -s /usr/bin/zsh "$USER"
echo "Zsh als Standard-Shell gesetzt (wirksam nach Ab-/Anmelden)."
fi

# =============================================================================
if [ "$DO_PICOM" = "1" ]; then
info "3. Picom: Schatten, Fading, runde Ecken"
# =============================================================================
install_official picom
mkdir -p "$HOME/.config/picom"
backup_file "$HOME/.config/picom/picom.conf"

# Blur braucht das glx-Backend -> immer zuerst glx versuchen (auch in VMs, dort per
# Software-Rendering). Nur wenn Picom damit nicht startet, gibt es unten den xrender-Fallback.
PICOM_BACKEND="${PICOM_BACKEND:-glx}"
echo "Picom-Backend: $PICOM_BACKEND"

cat > "$HOME/.config/picom/picom.conf" <<EOF
# ~/.config/picom/picom.conf

backend = "${PICOM_BACKEND}";
vsync = true;
use-damage = false;
log-level = "warn";

# --- Schatten ---
shadow = true;
shadow-radius = 12;
shadow-opacity = 0.45;
shadow-offset-x = -12;
shadow-offset-y = -12;
shadow-exclude = [
    "window_type = 'dock'",
    "window_type = 'desktop'",
    "_GTK_FRAME_EXTENTS@:c"
];

# --- Fading ---
fading = true;
fade-in-step = 0.06;
fade-out-step = 0.06;
fade-delta = 8;

# --- Transparenz ---
# Fokuswechsel darf das Aussehen nie verändern: kein Dimmen, keine Sonderbehandlung
active-opacity = 1.0;
inactive-opacity = 1.0;
inactive-dim = 0.0;
frame-opacity = 1.0;
inactive-opacity-override = false;
# Alacritty/Rofi gelten für Picom immer als "fokussiert"
focus-exclude = [ "class_g = 'Alacritty'", "class_g = 'Rofi'" ];
opacity-rule = [
    "100:class_g = 'Alacritty'",
    "100:class_g = 'firefox'",
    "100:class_g = 'vlc'",
    "100:class_g = 'Gimp'",
    "100:fullscreen"
];

# --- Runde Ecken ---
corner-radius = 8;
rounded-corners-exclude = [
    "window_type = 'dock'",
    "window_type = 'desktop'"
];

# --- Erkennung ---
detect-rounded-corners = true;
detect-client-opacity = true;
detect-transient = true;

wintypes:
{
    tooltip       = { fade = true; shadow = false; opacity = 0.95; focus = true; };
    dock          = { shadow = false; };
    dnd           = { shadow = false; };
    popup_menu    = { opacity = 0.95; };
    dropdown_menu = { opacity = 0.95; };
};
EOF

if [ "$PICOM_BACKEND" = "glx" ]; then
cat >> "$HOME/.config/picom/picom.conf" <<'EOF'

# --- Blur (nur mit glx) ---
blur-method = "dual_kawase";
blur-strength = 5;
blur-background-exclude = [
    "window_type = 'dock'",
    "window_type = 'desktop'",
    "_GTK_FRAME_EXTENTS@:c"
];
EOF
fi

# Picom neu starten, falls eine X-Sitzung läuft
if [ -n "${DISPLAY:-}" ]; then
    pkill -x picom || true
    sleep 1
    picom -b || true
    sleep 2
    if pgrep -x picom >/dev/null; then
        echo "Picom läuft mit der neuen Konfiguration (Backend: $PICOM_BACKEND, Blur aktiv)."
    elif [ "$PICOM_BACKEND" = "glx" ]; then
        warn "Picom startet mit glx nicht - Fallback auf xrender (OHNE Blur)."
        sed -i 's/^backend = .*/backend = "xrender";/' "$HOME/.config/picom/picom.conf"
        sed -i '/^# --- Blur/,$d' "$HOME/.config/picom/picom.conf"
        picom -b || true
        sleep 2
        pgrep -x picom >/dev/null || warn "Picom startet auch mit xrender nicht: picom --log-level=debug"
    else
        warn "Picom ist nicht gestartet - Fehler prüfen mit: picom --log-level=debug"
    fi
else
    echo "Keine X-Sitzung erkannt - Picom nimmt die Konfiguration beim nächsten Login."
fi
fi

# =============================================================================
if [ "$DO_TIMESHIFT" = "1" ]; then
info "4. Timeshift: automatische Snapshots"
# =============================================================================
install_official timeshift

ROOT_UUID="$(findmnt -no UUID / || true)"
ROOT_FSTYPE="$(findmnt -no FSTYPE / || true)"
echo "Root-Dateisystem: ${ROOT_FSTYPE:-unbekannt}, UUID: ${ROOT_UUID:-unbekannt}"

if [ -z "$ROOT_UUID" ]; then
    warn "Root-UUID nicht ermittelbar - Timeshift-Einrichtung übersprungen."
else
    case "$ROOT_FSTYPE" in
        btrfs)      BTRFS_MODE="true"  ;;
        ext4|xfs)   BTRFS_MODE="false" ;;
        *)          BTRFS_MODE="false"; warn "Dateisystem '$ROOT_FSTYPE' ist für Timeshift evtl. ungeeignet." ;;
    esac

    sudo mkdir -p /etc/timeshift
    if [ -f /etc/timeshift/timeshift.json ]; then
        sudo cp /etc/timeshift/timeshift.json "/etc/timeshift/timeshift.json.bak.$STAMP"
    fi

    sudo tee /etc/timeshift/timeshift.json >/dev/null <<EOF
{
  "backup_device_uuid" : "${ROOT_UUID}",
  "parent_device_uuid" : "",
  "do_first_run" : "false",
  "btrfs_mode" : "${BTRFS_MODE}",
  "include_btrfs_home_for_backup" : "false",
  "include_btrfs_home_for_restore" : "false",
  "stop_cron_emails" : "true",
  "btrfs_use_qgroup" : "true",
  "schedule_monthly" : "true",
  "schedule_weekly" : "true",
  "schedule_daily" : "true",
  "schedule_hourly" : "false",
  "schedule_boot" : "false",
  "count_monthly" : "2",
  "count_weekly" : "3",
  "count_daily" : "5",
  "count_hourly" : "6",
  "count_boot" : "5",
  "snapshot_size" : "0",
  "snapshot_count" : "0",
  "date_format" : "%Y-%m-%d %H:%M:%S",
  "exclude" : [
    "/var/cache/pacman/pkg/**"
  ],
  "exclude-apps" : []
}
EOF

    # systemd-Timer statt cron: Timeshift entscheidet selbst, ob ein Snapshot fällig ist
    sudo tee /etc/systemd/system/timeshift-check.service >/dev/null <<'EOF'
[Unit]
Description=Timeshift: fällige Snapshots anlegen

[Service]
Type=oneshot
ExecStart=/usr/bin/timeshift --check --scripted
EOF

    sudo tee /etc/systemd/system/timeshift-check.timer >/dev/null <<'EOF'
[Unit]
Description=Stündliche Timeshift-Prüfung

[Timer]
OnCalendar=hourly
Persistent=true
RandomizedDelaySec=120

[Install]
WantedBy=timers.target
EOF

    sudo systemctl daemon-reload
    sudo systemctl enable --now timeshift-check.timer

    if [ "$INSTALL_AUTOSNAP" = "1" ]; then
        if command -v yay >/dev/null; then
            yay -S --needed --noconfirm timeshift-autosnap || warn "timeshift-autosnap konnte nicht installiert werden."
        else
            warn "yay nicht gefunden - timeshift-autosnap übersprungen."
        fi
    fi

    if [ "$FIRST_SNAPSHOT" = "1" ]; then
        echo "Lege ersten Snapshot an (kann einige Minuten dauern) ..."
        sudo timeshift --create --comments "Erster Snapshot nach Setup" --tags D --scripted \
            || warn "Snapshot fehlgeschlagen - einmal 'sudo timeshift-gtk' öffnen und das Gerät auswählen."
    fi

    echo "Vorhandene Snapshots:"
    sudo timeshift --list --scripted || true
fi
fi

# =============================================================================
info "FERTIG"
# =============================================================================
cat <<EOF

Zusammenfassung:
  * Rofi:      rofi -show drun   (Mod+d in Awesome)
  * Zsh:       gilt nach Ab-/Anmelden (oder direkt testen: zsh)
  * Picom:     ~/.config/picom/picom.conf  (Blur wirkt nur bei transparenten Fenstern)
  * Timeshift: stündliche Prüfung über 'systemctl list-timers timeshift-check.timer'
               GUI: sudo timeshift-gtk
  * Log:       $LOG

Gesicherte Originale haben die Endung .bak.$STAMP
EOF
