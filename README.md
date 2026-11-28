# Arch Linux – Manjaro Awesome Edition (Nordic Theme)

An automated post-installation script to recreate the classic **Manjaro Awesome Community Edition** workflow on a fresh minimal **Arch Linux** installation, styled with a unified **Nordic** color palette (`#2E3440`).

## Features
* **Window Manager & Bar:** AwesomeWM configured with the classic Manjaro layout, `lain` widgets, `awesome-freedesktop` dynamic app menu, `picom` compositor, and `rofi` launcher.
* **Unified Nord Look:** Uses `Nordic` GTK theme, `Nordzy-dark` icons, `Breeze_Snow` cursors, a Nord-styled LightDM login screen, and a matching Arch Nord wallpaper via `nitrogen`.
* **Complete App Suite:** Pre-installs the classic Manjaro Awesome software stack including `pamac-aur` (GUI package manager with AUR enabled), `alacritty`, `pcmanfm`, `firefox`, `thunderbird`, `libreoffice-fresh`, `gimp`, `vlc`, `flameshot`, `btop`, and `timeshift`.
* **VM Ready:** Automatically detects VirtualBox and installs/enables `virtualbox-guest-utils` along with the required Xorg display drivers.

## Prerequisites
* A fresh **Arch Linux** installation (e.g., via `archinstall` using the **Minimal** profile).
* A non-root user with `sudo` privileges and an active internet connection.

## Quick Installation

1. Log in as your regular user (do **not** run as `root`) and clone this repository:
   ```bash
   sudo pacman -Sy --noconfirm git
   git clone https://github.com<YOUR-GITHUB-USERNAME>/arch-awesome.git
   cd arch-awesome
   ```

2. Make the script executable and run it:
   ```bash
   chmod +x install.sh
   ./install.sh
   ```

3. Once the script finishes and confirms `✔ Configuration file syntax OK.`, reboot your system:
   ```bash
   sudo reboot
   ```

## Essential Keybindings
* **`Super + Enter`** – Open Terminal (`alacritty`)
* **`Super + D`** – Application Launcher (`rofi`)
* **`Super + S`** – Show interactive AwesomeWM shortcut cheat sheet
* **`Super + Q`** – Close focused window
* **`Super + 1–9`** – Switch workspaces (Tags)
* **`Super + Ctrl + R`** – Reload AwesomeWM configuration
