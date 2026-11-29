#!/usr/bin/env bash
# =============================================================================
# picom-debug.sh - sammelt Infos zum "grauen Terminal beim Fokuswechsel"
#
# Vorbereitung:
#   * In der laufenden Awesome-Sitzung starten (nicht per SSH/TTY).
#   * ZWEI Alacritty-Fenster öffnen (Super+Enter, zweimal), das Problem
#     sollte beim Wechsel zwischen ihnen auftreten.
#
# Aufruf:  bash picom-debug.sh
# Ergebnis: ~/picom-debug.txt  (Inhalt hier in den Chat kopieren)
# =============================================================================
set -u

OUT="$HOME/picom-debug.txt"
PLOG="/tmp/picom-debug.log"

[ -n "${DISPLAY:-}" ] || { echo "Keine X-Sitzung (DISPLAY leer). Bitte im Awesome-Terminal starten."; exit 1; }

echo "Installiere Diagnose-Werkzeuge (xprop, xwininfo, glxinfo, xdotool) ..."
sudo pacman -S --needed --noconfirm xorg-xprop xorg-xwininfo mesa-utils xdotool pciutils || true

: > "$OUT"
section() { printf '\n\n##### %s #####\n' "$*" >> "$OUT"; }
run()     { section "$1"; bash -c "$1" >> "$OUT" 2>&1 || true; }

echo "Sammle System- und Konfigurationsdaten ..."
run 'date; uname -a'
run 'systemd-detect-virt || true'
run 'lspci -k 2>/dev/null | grep -EA3 "VGA|3D|Display"'
run 'glxinfo -B'
run 'picom --version'
run 'picom --diagnostics'
run 'awesome --version | head -3'
run 'alacritty --version'
run 'xrandr --query | head -8'
run 'ps aux | grep -E "picom|compton|xcompmgr" | grep -v grep'
run 'cat ~/.config/picom/picom.conf'
run 'cat ~/.config/alacritty/alacritty.toml'
run 'grep -n -i "opacity" ~/.config/awesome/rc.lua ~/.config/awesome/themes/powerarrow-dark/theme.lua'
run 'tail -n 40 ~/.xsession-errors 2>/dev/null'

echo
echo "=== Fenster-Eigenschaften ==="
echo "1) Klicke jetzt mit der Maus auf Terminal A."
ID_A="$(xdotool selectwindow 2>/dev/null || true)"
echo "2) Klicke jetzt auf Terminal B (danach ist A INAKTIV und B AKTIV)."
ID_B="$(xdotool selectwindow 2>/dev/null || true)"

dump_window() {   # $1 = Label, $2 = Window-ID
    section "Fenster $1 (ID: $2)"
    {
        xprop -id "$2" 2>&1 | grep -E 'WM_CLASS|_NET_WM_WINDOW_OPACITY|_NET_WM_STATE|_NET_WM_WINDOW_TYPE|_NET_WM_BYPASS_COMPOSITOR|_MOTIF_WM_HINTS|_NET_FRAME_EXTENTS|_NET_WM_OPAQUE_REGION'
        xwininfo -id "$2" 2>&1 | grep -E 'Depth|Visual|Map State|Absolute|Width|Height'
    } >> "$OUT" 2>&1
}
run 'xprop -root _NET_ACTIVE_WINDOW'
dump_window "A (inaktiv)" "$ID_A"
dump_window "B (aktiv)"   "$ID_B"

echo
echo "=== Picom-Debug-Log ==="
pkill -x picom || true
sleep 1
rm -f "$PLOG"
picom -b --log-level=debug --log-file="$PLOG" || true
sleep 2
if pgrep -x picom >/dev/null; then
    echo "Picom läuft jetzt mit Debug-Log."
    echo "Wechsle ca. 10 Sekunden mit Super+Tab zwischen den Terminals hin und her,"
    echo "bis das Grau sichtbar ist. Danach hier ENTER drücken."
    read -r _
else
    echo "Picom ist NICHT gestartet - das Log zeigt warum."
fi
section "picom-Log (letzte 200 Zeilen)"
tail -n 200 "$PLOG" >> "$OUT" 2>&1 || true

# Picom wieder normal starten
pkill -x picom || true
sleep 1
picom -b || true

echo
echo "Fertig. Bitte den Inhalt von $OUT hier in den Chat kopieren"
echo "und zusätzlich zwei Screenshots anhängen: Terminal AKTIV und Terminal INAKTIV (grau)."
echo "Hinweis: Die Datei enthält Pfade/Benutzername - bei Bedarf vorher unkenntlich machen."
