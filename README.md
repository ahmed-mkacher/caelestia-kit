# caelestia-kit

> Community extensions for [Caelestia](https://github.com/dylanmccune/caelestia-shell) on Arch Linux.

One command to add a well integrated and better looking clipboard history, emoji picker, keybinds viewer, animated wallpapers, and a patched screenshot tool to your Caelestia desktop.

```bash
git clone https://github.com/ahmed-mkacher/caelestia-kit.git ~/caelestia-kit
cd ~/caelestia-kit && ./install.sh
```

> **Important:** This kit is meant to be installed on a **fresh Caelestia dots setup** — run it right after applying your dots, before customizing further. It replaces stock QML files and directly patches `~/.config/hypr/hyprland/keybinds.lua`. Installing it on a heavily modified or older setup is not supported; if things misbehave there, you're on your own during debugging (reinstall the shell with `paru -S caelestia-shell caelestia-cli quickshell-git` to get back to stock).

---

## What's included

### Launcher extras

Custom QML modules that extend Caelestia's launcher:

| Feature | Launcher action |
|---|---|
| **Clipboard history** | Browse and search clipboard entries with image previews |
| **Emoji picker** | Browse emoji by category, copy to clipboard |
| **Keybinds viewer** | Live-updated list of keyboard shortcuts from your Hyprland config |
| **Wallpaper refresh fix** | Fixes stale wallpaper display in the launcher |
| **Cava compat** | Symlinks `libcava.so.1` → `libcava.so.0` for music visualizer support |

### Animated wallpapers

Patches [caelestia-aw](https://github.com/adiambassador/caelestia-aw) (originally by [@adiambassador](https://github.com/adiambassador)) to work on Arch/CachyOS. Adds video wallpaper support to Caelestia's background module.

### Patched slurp

A modified `slurp` (Wayland region selector) with three improvements for screenshot workflows:

| Action | Result |
|---|---|
| **Left click** | Captures a 1×1 point selection (your screenshot script can then grab the focused window) |
| **Right/middle click** | Cancels the selection |
| **Escape** | Cancels with `ESC pressed` written to stderr for scripts to detect |

---

## Screenshots

| Clipboard history | Emoji picker | Keybinds viewer |
|---|---|---|
| ![](screenshots/clipboard.png) | ![](screenshots/emoji.png) | ![](screenshots/keybinds.png) |

| Animated wallpapers |
|---|
| ![](screenshots/animated-wallpapers.png) |

---

## Install options

```bash
./install.sh                  # everything (same as --all)
./install.sh --launcher-extras  # clipboard, emoji, keybinds only
./install.sh --aw             # animated wallpaper only
./install.sh --slurp          # patched slurp only
./install.sh --launcher-extras --slurp  # combine flags
```

The script is idempotent — safe to re-run after system updates. Completed steps are tracked in `.install-state`.

### Uninstall

```bash
./install.sh --uninstall                      # remove everything, back to vanilla
./install.sh --uninstall --launcher-extras    # remove those only
./install.sh --uninstall --slurp             # restore stock slurp
```

---

## Dependencies

Install script handles these automatically, but if you want to pre-install:

**Official repos:** `cliphist` `wl-clipboard` `grim` `slurp` `swappy` `hyprpicker` `noto-fonts-emoji` `python-pillow` `inotify-tools` `ydotool` `ffmpeg` `qt6-multimedia` `qt6-multimedia-ffmpeg` `cava`

**AUR:** `caelestia-cli` `caelestia-shell` `quickshell-git`

---

## Updating after system upgrades

Caelestia updates from `paru -Syu` can overwrite QML files in `/etc/xdg/quickshell/caelestia/` and replace the patched `slurp` binary. Re-run the installer to re-apply patches:

```bash
cd ~/caelestia-kit && ./install.sh
```

---

## Credits

- [Caelestia](https://github.com/dylanmccune/caelestia-shell) — the shell by [@dylanmccune](https://github.com/dylanmccune)
- [caelestia-aw](https://github.com/adiambassador/caelestia-aw) — original animated wallpaper module by [@adiambassador](https://github.com/adiambassador)

## License

MIT
