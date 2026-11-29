# Arch Linux – Awesome Edition (Nordic Theme)

Two scripts that turn a fresh, minimal **Arch Linux** installation into an AwesomeWM desktop inspired by the **Manjaro Awesome Community Edition**, styled with a unified Nord colour palette (`#2E3440`).

> Not affiliated with Manjaro. The look is based on [awesome-copycats](https://github.com/lcpz/awesome-copycats) (theme `powerarrow-dark`) by lcpz.

## Workflow

1. Install Arch Linux with `archinstall` (official ISO, **Minimal** profile, user with sudo rights, NetworkManager or "copy ISO network configuration").
2. Run **`install.sh`** – desktop, apps, themes, display manager. Reboot.
3. Log in to AwesomeWM and run **`post-install.sh`** in a terminal inside that session – Rofi theme, Zsh, Picom, Timeshift. Log out and back in once (Zsh becomes your login shell).

## Features

### `install.sh`
* **Window manager & bar:** AwesomeWM with awesome-copycats (`powerarrow-dark`), `lain` widgets, `awesome-freedesktop` app menu, `picom` compositor and `rofi` launcher.
* **Nord look:** `Nordic` GTK theme, `Nordzy-dark` icons, `Adwaita` cursor, Nord-styled LightDM greeter and a solid Nord-coloured wallpaper set via `nitrogen`.
* **App suite:** `alacritty`, `pcmanfm`, `firefox`, `thunderbird`, `libreoffice-fresh`, `gimp`, `vlc`, `flameshot`, `btop`, `timeshift`, `pamac-aur` (GUI package manager with AUR enabled) and more.
* **Audio:** PipeWire (`pipewire-pulse`, `wireplumber`) and `alsa-utils` for the volume widget.
* **VM ready:** detects VirtualBox, VMware and KVM/QEMU and installs/enables the matching guest tools.
* **System basics:** `yay` as AUR helper, X11 keyboard layout, German language packs for Firefox, Thunderbird and LibreOffice, `NetworkManager` as the network backend.

### `post-install.sh`
* **Rofi:** Nord theme with icons.
* **Zsh (Manjaro style):** autosuggestions, syntax highlighting, history substring search, `command-not-found` via `pkgfile`, Starship prompt in Nord colours.
* **Picom:** shadows, fading, rounded corners (blur on real hardware; `xrender` without blur in VMs).
* **Timeshift:** automatic snapshots (daily/weekly/monthly) via a systemd timer, btrfs or rsync mode detected automatically; optional `timeshift-autosnap` (snapshot before every pacman upgrade).

## Prerequisites

* Fresh Arch Linux installation via `archinstall` (Minimal profile).
* A **non-root** user with `sudo` privileges and a working internet connection.

## Quick installation

Log in as your regular user (do **not** run as `root`):

```bash
sudo pacman -Syu --needed git
git clone https://github.com/seantum/arch-awesome.git
cd arch-awesome
bash install.sh
```

When the script prints `✔ Configuration file syntax OK.`, reboot:

```bash
sudo reboot
```

After logging in to Awesome, open a terminal (`Super + Enter`) and run:

```bash
cd arch-awesome
bash post-install.sh
```

Then log out and back in.

## Options

Both scripts are configured through environment variables:

| Variable | Script | Default | Meaning |
|---|---|---|---|
| `KEYMAP_X11` | `install.sh` | `de` | X11 keyboard layout (`de`, `at`, `ch`, `us`, …) |
| `INSTALL_PAMAC` | `install.sh` | `1` | `0` skips building `pamac-aur` (saves a long build) |
| `DO_ROFI`, `DO_ZSH`, `DO_PICOM`, `DO_TIMESHIFT` | `post-install.sh` | `1` | `0` skips that part |
| `FIRST_SNAPSHOT` | `post-install.sh` | `1` | create the first Timeshift snapshot right away |
| `INSTALL_AUTOSNAP` | `post-install.sh` | `0` | `1` installs `timeshift-autosnap` |

Example: `KEYMAP_X11=at INSTALL_PAMAC=0 bash install.sh`

## Essential keybindings

`Super` = Windows key. Keys that were already taken in the Copycats config are not overridden – press `Super + S` for the authoritative cheat sheet.

| Keys | Action |
|---|---|
| `Super + Enter` | Open terminal (`alacritty`) |
| `Super + D` | Rofi launcher (`Super + Shift + D` if `Super + D` was already bound) |
| `Super + S` | Show the AwesomeWM shortcut cheat sheet |
| `Super + Shift + C` | Close focused window (Awesome default) |
| `Super + Q` | Close focused window (only if the key was free) |
| `Super + 1–9` | Switch tags (workspaces) |
| `Super + Ctrl + R` | Reload AwesomeWM configuration |

## Notes

* **Existing configs are backed up**, not overwritten (`*.bak.<timestamp>`, e.g. `~/.config/awesome.bak.…`).
* **Network:** the script enables NetworkManager and disables `systemd-networkd`/`iwd` if they were active. Wi-Fi users have to enter their password again after the reboot (`nmtui`).
* **Alacritty in a VM** needs OpenGL. If it does not start, try `LIBGL_ALWAYS_SOFTWARE=1 alacritty`.
* **Logs:** `~/arch-awesome-setup.log` and `~/post-install.log`.
* Running the scripts again is safe, but `~/.config/awesome` is replaced by a fresh Copycats copy each time (the old one is kept as backup).
