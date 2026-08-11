#!/usr/bin/env bash
# Caelestia Launcher Extras Patch
# Applies clipboard history, emoji picker, wallpaper refresh fix,
# settings fix, and quickshell symlinks on top of Caelestia + AW.

set -euo pipefail

GREEN="\033[1;32m"
BLUE="\033[1;34m"
CYAN="\033[1;36m"
YELLOW="\033[1;33m"
RED="\033[1;31m"
RESET="\033[0m"
BOLD="\033[1m"

SHELL_DEST="/etc/xdg/quickshell/caelestia"
USER_QUICKSHELL="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/caelestia"
LOCAL_BIN="${HOME}/.local/bin"
CAELESTIA_CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}/caelestia"

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
KIT_DIR="$(dirname "$SCRIPT_DIR")"

log()    { echo -e "${BLUE}[INFO]${RESET} $1"; }
success() { echo -e "${GREEN}[OK]${RESET} $1"; }
warn()   { echo -e "${YELLOW}[WARN]${RESET} $1"; }
error()  { echo -e "${RED}[ERROR]${RESET} $1"; exit 1; }

header() {
    echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
    echo -e "${BOLD}  Caelestia Launcher Extras — Clipboard + Emoji + Fixes${RESET}"
    echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
    echo
}

# ── 1. QML overlays ──
install_qml() {
    log "Installing QML overlays..."
    local dests=(
        "$SHELL_DEST/modules/launcher/items"
        "$SHELL_DEST/modules/launcher/services"
        "$SHELL_DEST/modules/launcher"
        "$SHELL_DEST/modules"
        "$SHELL_DEST/services"
        "$SHELL_DEST/modules/background"
    )
    for d in "${dests[@]}"; do
        sudo mkdir -p "$d"
    done

    local backup_dir="$KIT_DIR/.backups"
    mkdir -p "$backup_dir"

    # Back up originals before overwriting
    for f in AppList.qml Wallpapers.qml; do
        local src=""
        case "$f" in
            AppList.qml) src="$SHELL_DEST/modules/launcher/$f" ;;
            Wallpapers.qml) src="$SHELL_DEST/services/$f" ;;
        esac
        if [ -f "$src" ] && [ ! -f "$backup_dir/$f" ]; then
            sudo cp "$src" "$backup_dir/$f"
        fi
    done

    sudo cp "$SCRIPT_DIR/qml/items/ClipboardItem.qml" "$SHELL_DEST/modules/launcher/items/"
    sudo cp "$SCRIPT_DIR/qml/items/EmojiItem.qml"     "$SHELL_DEST/modules/launcher/items/"
    sudo cp "$SCRIPT_DIR/qml/items/KeybindItem.qml" "$SHELL_DEST/modules/launcher/items/"
    sudo cp "$SCRIPT_DIR/qml/services/Clipboard.qml"  "$SHELL_DEST/modules/launcher/services/"
    sudo cp "$SCRIPT_DIR/qml/services/Emoji.qml"      "$SHELL_DEST/modules/launcher/services/"
    sudo cp "$SCRIPT_DIR/qml/services/Keybinds.qml" "$SHELL_DEST/modules/launcher/services/"
    sudo cp "$SCRIPT_DIR/qml/AppList.qml"             "$SHELL_DEST/modules/launcher/"
    sudo cp "$SCRIPT_DIR/qml/Shortcuts.qml"          "$SHELL_DEST/modules/"
    sudo cp "$SCRIPT_DIR/qml/Content.qml"            "$SHELL_DEST/modules/launcher/"
    sudo cp "$SCRIPT_DIR/qml/Wallpapers.qml"          "$SHELL_DEST/services/"
    sudo cp "$SCRIPT_DIR/qml/background/Wallpaper.qml" "$SHELL_DEST/modules/background/"
    success "QML files copied to $SHELL_DEST"
}

# ── 2. Helper scripts ──
install_helpers() {
    log "Installing helper scripts..."
    mkdir -p "$LOCAL_BIN"
    cp "$SCRIPT_DIR/helpers/"* "$LOCAL_BIN/"
    chmod +x "$LOCAL_BIN"/caelestia-clipboard-* "$LOCAL_BIN"/caelestia-emoji-* "$LOCAL_BIN"/cliphist-* "$LOCAL_BIN"/caelestia-keybinds-json
    success "Helpers installed to $LOCAL_BIN"
}

# ── 3. Launcher config ──
install_config() {
    log "Installing launcher config..."
    mkdir -p "$CAELESTIA_CONFIG"
    cp "$SCRIPT_DIR/configs/shell.json" "$CAELESTIA_CONFIG/shell.json"
    success "shell.json installed to $CAELESTIA_CONFIG"
}

# ── 4. Quickshell symlinks ──
install_symlinks() {
    log "Creating quickshell symlinks..."
    mkdir -p "$USER_QUICKSHELL/modules/background"
    mkdir -p "$USER_QUICKSHELL/modules/launcher/items"
    mkdir -p "$USER_QUICKSHELL/modules/launcher/services"
    mkdir -p "$USER_QUICKSHELL/modules/launcher"
    mkdir -p "$USER_QUICKSHELL/modules"
    mkdir -p "$USER_QUICKSHELL/modules/nexus/navpane"
    mkdir -p "$USER_QUICKSHELL/components/controls"
    mkdir -p "$USER_QUICKSHELL/services"

    local symlinks=(
        "modules/background/VideoWallpaper.qml"
        "modules/background/Wallpaper.qml"
        "modules/launcher/WallpaperItem.qml"
        "modules/launcher/items/ClipboardItem.qml"
        "modules/launcher/items/EmojiItem.qml"
        "modules/launcher/items/KeybindItem.qml"
        "modules/launcher/services/Clipboard.qml"
        "modules/launcher/services/Emoji.qml"
        "modules/launcher/services/Keybinds.qml"
        "modules/launcher/Content.qml"
        "modules/Shortcuts.qml"
        "modules/nexus/navpane/SearchBar.qml"
        "components/controls/CustomSpinBox.qml"
        "components/controls/M3TextField.qml"
        "components/controls/Tooltip.qml"
        "components/DashboardState.qml"
        "components/DrawerVisibilities.qml"
        "services/WallpaperPauser.qml"
        "services/Visibilities.qml"
    )

    for rel in "${symlinks[@]}"; do
        local target="$USER_QUICKSHELL/$rel"
        if [ ! -e "$target" ]; then
            ln -s "$SHELL_DEST/$rel" "$target"
        fi
    done
    success "Quickshell symlinks created"
}

# ── 5. Cava compat ──
install_cava_fix() {
    if [ -f /usr/lib/libcava.so.1 ] && [ ! -e /usr/lib/libcava.so.0 ]; then
        log "Creating cava compat symlink..."
        sudo ln -s /usr/lib/libcava.so.1 /usr/lib/libcava.so.0
        success "libcava.so.0 -> libcava.so.1"
    else
        success "cava symlink already present or not needed"
    fi
}

# ── 6. Keybind patching ──
install_keybinds() {
    local kb_file="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/hyprland/keybinds.lua"
    if [ ! -f "$kb_file" ]; then
        warn "keybinds.lua not found — skipping clipboard keybind patch"
        return
    fi

    log "Patching clipboard keybind..."

    if grep -q 'launcherClipboard' "$kb_file" 2>/dev/null; then
        success "Clipboard keybind already uses launcher"
        return
    fi

    # Detect the modifier key, preferring the one used by the launcher keybind
    # (present in every caelestia config), then the most common modifier in the
    # file, with SUPER as final fallback.
    local mod=""
    local launcher_line
    launcher_line="$(grep -E 'caelestia:launcher\b' "$kb_file" | head -1)"
    if [ -n "$launcher_line" ]; then
        mod="$(printf '%s' "$launcher_line" | grep -oE '"[A-Za-z]+[[:space:]]*\+' | head -1 | tr -d '"+[:space:]' | tr '[:lower:]' '[:upper:]')"
    fi
    if [ -z "$mod" ]; then
        # Fallback: the most common modifier across quoted combos
        mod="$(grep -oE '"[A-Za-z]+[[:space:]]*\+' "$kb_file" | tr -d '"+[:space:]' | tr '[:lower:]' '[:upper:]' | sort | uniq -c | sort -rn | head -1 | awk '{print $2}')"
    fi
    mod="${mod:-SUPER}"

    local combo="${mod} + V"
    local clipboard_bind="hl.bind(\"${combo}\", hl.dsp.global(\"caelestia:launcherClipboard\"))"

    # Disable existing clipboard-history binds (fuzzel, cliphist, ...) that use
    # the same combo so they don't conflict with the new keybind.
    sed -i.bak -E "/\"${mod}[[:space:]]*\+[[:space:]]*V\"/{/(fuzzel|cliphist|clipmenu|clipman|copyq|parcellite|wl-clipboard|clipboard-history)/s/^/-- [caelestia-kit] /}" "$kb_file"
    local had_clipboard_bind=false
    grep -q -- '-- \[caelestia-kit\]' "$kb_file" 2>/dev/null && had_clipboard_bind=true
    rm -f "${kb_file}.bak"

    # Warn if the combo is still taken by something unrelated.
    if grep -qiE '^[[:space:]]*[^-].*'${mod}'[[:space:]]*\+[[:space:]]*V' "$kb_file" 2>/dev/null; then
        warn "${combo} is already bound to another action — the launcher keybind may not trigger"
    fi

    echo "" >> "$kb_file"
    echo "-- Clipboard history (launcher)" >> "$kb_file"
    echo "$clipboard_bind" >> "$kb_file"

    if $had_clipboard_bind; then
        success "Disabled previous clipboard keybind, added ${combo} → launcher clipboard"
    else
        success "Added ${combo} → launcher clipboard keybind"
    fi
}

# ── Main ──
header
install_qml
install_helpers
install_config
install_symlinks
install_cava_fix
install_keybinds

echo
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
echo -e "${BOLD}${GREEN}  Launcher extras patch applied successfully!${RESET}"
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
echo
echo "  Restart Caelestia:  qs -c caelestia kill; sleep 1; caelestia shell -d"
echo
