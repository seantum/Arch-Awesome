# Arch Linux – Awesome Edition (Nordic Theme)

Zwei Skripte, die aus einer frischen, minimalen **Arch-Linux**-Installation einen AwesomeWM-Desktop machen, der sich an der **Manjaro Awesome Community Edition** orientiert – durchgehend im Nord-Farbschema (`#2E3440`).

> Nicht mit Manjaro verbunden. Der Look basiert auf [awesome-copycats](https://github.com/lcpz/awesome-copycats) (Theme `powerarrow-dark`) von lcpz.

## Dateien

| Datei | Zweck |
|---|---|
| `install.sh` | Desktop, Programme, Themes, Display-Manager, Awesome-Konfiguration |
| `post-install.sh` | Feinschliff: Rofi-Theme, Zsh, Picom, Timeshift (+ Theme-Reparatur) |
| `picom-debug.sh` | Diagnose: sammelt Infos zum Picom-/Transparenz-Problem (siehe Fehlersuche) |

## Ablauf

1. Arch Linux mit `archinstall` installieren (offizielles ISO, Profil **Minimal**, Benutzer mit sudo-Rechten, NetworkManager oder „ISO-Netzwerkkonfiguration kopieren“).
2. Als normaler Benutzer **`install.sh`** ausführen, danach neu starten.
3. In Awesome anmelden, ein Terminal öffnen (`Super + Enter`) und **`post-install.sh`** ausführen. Danach einmal ab- und anmelden (Zsh wird erst dann Login-Shell).

## Schnellstart

Als normaler Benutzer anmelden (**nicht** als `root`):

```bash
sudo pacman -Syu --needed git
git clone https://github.com/seantum/arch-awesome.git
cd arch-awesome
bash install.sh
```

Wenn `✔ Configuration file syntax OK.` erscheint, neu starten:

```bash
sudo reboot
```

In Awesome ein Terminal öffnen und weitermachen:

```bash
cd arch-awesome
bash post-install.sh
```

## Was die Skripte einrichten

### `install.sh`
* **Fenstermanager und Leiste:** AwesomeWM mit awesome-copycats (`powerarrow-dark`), `lain`-Widgets, `awesome-freedesktop`-Menü, `picom` und `rofi`.
* **Nord-Look:** GTK-Theme `Nordic`, Icons `Nordzy-dark`, Cursor `Adwaita`, Nord-LightDM-Greeter und ein einfarbiges Nord-Hintergrundbild (per `nitrogen`).
* **Programme:** `alacritty`, `pcmanfm`, `firefox`, `thunderbird`, `libreoffice-fresh`, `gimp`, `vlc`, `flameshot`, `btop`, `timeshift`, `pamac-aur` (mit AUR) und mehr.
* **Audio:** PipeWire (`pipewire-pulse`, `wireplumber`) und `alsa-utils` für das Lautstärke-Widget.
* **VMs:** Erkennt VirtualBox, VMware und KVM/QEMU und installiert die passenden Gast-Tools.
* **Grundlagen:** `yay` als AUR-Helfer, X11-Tastaturlayout, deutsche Sprachpakete für Firefox, Thunderbird und LibreOffice, NetworkManager als Netzwerk-Backend, `libcanberra` für GTK-Klangmodule.
* **Reparaturen am Theme:** Behebt drei Fehler im Original-`theme.lua` (siehe Fehlersuche) und legt `~/.cache/awesome` an.

### `post-install.sh`
* **Theme-Reparatur:** Wendet die Theme-Fixes auch auf bereits installierte Systeme an (wiederholbar, mit Backup).
* **Rofi:** Nord-Theme mit Icons.
* **Zsh (Manjaro-Stil):** Autosuggestions, Syntax-Highlighting, History-Suche, `command-not-found` über `pkgfile`, Starship-Prompt in Nord-Farben.
* **Picom:** Schatten, Fading, runde Ecken und Blur (`glx`-Backend, Fallback auf `xrender` ohne Blur, falls Picom nicht startet).
* **Timeshift:** Automatische Snapshots (täglich/wöchentlich/monatlich) über einen systemd-Timer, btrfs oder rsync wird erkannt. Optional `timeshift-autosnap` (Snapshot vor jedem pacman-Update).

## Optionen

Alle Optionen sind Umgebungsvariablen:

| Variable | Skript | Standard | Bedeutung |
|---|---|---|---|
| `KEYMAP_X11` | `install.sh` | `de` | X11-Tastaturlayout (`de`, `at`, `ch`, `us`, …) |
| `INSTALL_PAMAC` | `install.sh` | `1` | `0` überspringt den langen Build von `pamac-aur` |
| `DESKTOP_ICONS` | `install.sh` | `0` | `1` startet `pcmanfm` als Desktop-Manager (Icons, Rechtsklick-Menü) statt `nitrogen` |
| `DO_FIXES`, `DO_ROFI`, `DO_ZSH`, `DO_PICOM`, `DO_TIMESHIFT` | `post-install.sh` | `1` | `0` überspringt den jeweiligen Teil |
| `FIRST_SNAPSHOT` | `post-install.sh` | `1` | ersten Timeshift-Snapshot sofort anlegen |
| `INSTALL_AUTOSNAP` | `post-install.sh` | `0` | `1` installiert `timeshift-autosnap` |

Beispiele:

```bash
KEYMAP_X11=at INSTALL_PAMAC=0 bash install.sh
DO_ROFI=0 DO_ZSH=0 DO_PICOM=0 DO_TIMESHIFT=0 bash post-install.sh   # nur Theme-Reparatur
```

## Wichtige Tastenkürzel

`Super` = Windows-Taste. Tasten, die in der Copycats-Konfiguration schon belegt waren, werden nicht überschrieben. `Super + S` zeigt die verbindliche Übersicht.

| Tasten | Aktion |
|---|---|
| `Super + Enter` | Terminal (`alacritty`) |
| `Super + D` | Rofi-Launcher (`Super + Shift + D`, falls `Super + D` schon belegt war) |
| `Super + S` | Übersicht der Awesome-Tastenkürzel |
| `Super + Shift + C` | Fokussiertes Fenster schließen (Awesome-Standard) |
| `Super + Q` | Fokussiertes Fenster schließen (nur, wenn die Taste frei war) |
| `Super + 1–9` | Tag (Arbeitsfläche) wechseln |
| `Super + Ctrl + R` | Awesome-Konfiguration neu laden |

## Fehlersuche

**`attempt to compare nil with number` in `powerarrow-dark/theme.lua`**
Das Original-Theme vergleicht im Batterie- und im Lautstärke-Widget leere Werte mit Zahlen (typisch in VMs und auf Desktop-PCs ohne Batterie bzw. ohne Mixer `Master`). Beide Skripte reparieren das (Backup: `theme.lua.bak.<Zeitstempel>`). Auf einem bestehenden System genügt:

```bash
DO_ROFI=0 DO_ZSH=0 DO_PICOM=0 DO_TIMESHIFT=0 bash post-install.sh
```

Danach `Super + Ctrl + R`. Bleibt der Fehler, bitte die Zeile ansehen: `sed -n '225,260p' ~/.config/awesome/themes/powerarrow-dark/theme.lua`.

**`attempt to index a nil value` in `awful/prompt.lua`**
Der Awesome-Prompt (`Super + R`, `Super + X`) legt seine Historie in `~/.cache/awesome` ab. Beide Skripte erstellen das Verzeichnis; manuell: `mkdir -p ~/.cache/awesome`. Bleibt der Fehler, helfen die genaue Zeile (`sed -n '865,880p /usr/share/awesome/lib/awful/prompt.lua'`) und der komplette Traceback.

**`Failed to load module "canberra-gtk-module"`**
Harmlose GTK-Warnung (Klangmodul). `libcanberra` wird mitinstalliert. Meldet ein GTK-2-Programm sie weiterhin, kann sie ignoriert werden.

**`Desktop manager is not active` (pcmanfm)**
Normal: Das Hintergrundbild kommt von `nitrogen`, es läuft kein Desktop-Manager. Hintergrund ändern mit `nitrogen ~/Bilder/Wallpapers`. Wer Desktop-Icons will: `DESKTOP_ICONS=1 bash install.sh` (oder `pcmanfm --desktop` in den Autostart aufnehmen und `nitrogen --restore` entfernen).

**Terminal wird beim Fokuswechsel grau und deckend (offenes Problem)**
Die Ursache ist noch nicht gesichert. Die Picom-Konfiguration schaltet bereits Fokus-Dimmen, Damage-Tracking und Sonderbehandlung für Alacritty ab. Tritt es weiterhin auf: in der Awesome-Sitzung zwei Terminals öffnen, `bash picom-debug.sh` ausführen und die Datei `~/picom-debug.txt` zusammen mit Screenshots (aktiv/inaktiv) weitergeben. Schneller Test, ob Picom schuld ist: `pkill -x picom`, dann zwischen den Terminals wechseln (danach `picom -b`).

**Alacritty startet in der VM nicht**
Alacritty braucht OpenGL: `LIBGL_ALWAYS_SOFTWARE=1 alacritty`.

**WLAN nach dem Neustart**
Die Skripte aktivieren NetworkManager und deaktivieren `systemd-networkd` bzw. `iwd`, falls aktiv. WLAN-Zugangsdaten müssen danach neu eingegeben werden (`nmtui`).

## Hinweise

* Bestehende Konfigurationen werden gesichert, nicht überschrieben (`*.bak.<Zeitstempel>`, z. B. `~/.config/awesome.bak.…`).
* Beide Skripte lassen sich wiederholen; `~/.config/awesome` wird bei `install.sh` jedes Mal durch eine frische Copycats-Kopie ersetzt (die alte bleibt als Backup).
* Logs: `~/arch-awesome-install.log` und `~/post-install.log`.
