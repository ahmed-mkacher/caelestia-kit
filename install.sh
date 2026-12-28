#!/usr/bin/env bash
# caelestia-kit — Community extensions for Caelestia
# https://github.com/ahmed-mkacher/caelestia-kit
#
# Usage:
#   ./install.sh                           # everything
#   ./install.sh --launcher-extras         # clipboard, emoji, keybinds only
#   ./install.sh --aw                      # animated wallpaper only
#   ./install.sh --slurp                   # patched slurp only
#   ./install.sh --launcher-extras --slurp # combine
#   ./install.sh --verbose                 # show commands as they run

set -euo pipefail

GREEN="\033[1;32m"; BLUE="\033[1;34m"; CYAN="\033[1;36m"
YELLOW="\033[1;33m"; RED="\033[1;31m"; RESET="\033[0m"; BOLD="\033[1m"

KIT_DIR="$(cd "$(dirname "$0")" && pwd)"
STATE_FILE="$KIT_DIR/.install-state"
CURRENT_STEP=""

# ── Flags ──
VERBOSE=false
DO_LAUNCHER=false
DO_AW=false
DO_SLURP=false
DO_UNINSTALL=false

for arg in "$@"; do
	case "$arg" in
		-v|--verbose) VERBOSE=true ;;
		--all) DO_LAUNCHER=true; DO_AW=true; DO_SLURP=true ;;
		--launcher-extras) DO_LAUNCHER=true ;;
		--aw) DO_AW=true ;;
		--slurp) DO_SLURP=true ;;
		--uninstall) DO_UNINSTALL=true ;;
		-h|--help)
			echo "Usage: ./install.sh [flags]"
			echo
			echo "  --all                 Install everything (default if no flags given)"
			echo "  --launcher-extras     Clipboard history, emoji picker, keybinds viewer"
			echo "  --aw                  Animated wallpaper support"
			echo "  --slurp               Patched slurp for screenshot workflow"
			echo "  --uninstall           Remove patches and restore vanilla Caelestia"
			echo "  --verbose, -v         Show commands as they run"
			echo "  --help, -h            Show this help"
			echo
			echo "  Combine --uninstall with component flags to remove selectively:"
			echo "    ./install.sh --uninstall --launcher-extras    remove those only"
			echo "    ./install.sh --uninstall                      remove everything"
			echo
			echo "  Steps are tracked in .install-state — completed steps are skipped."
			echo "  Delete .install-state to force a full re-run."
			exit 0
			;;
		*) echo -e "${RED}[ERR]${RESET} Unknown flag: $arg"; exit 1 ;;
	esac
done

# Default: if no patch flags given, do everything
if ! $DO_LAUNCHER && ! $DO_AW && ! $DO_SLURP; then
	DO_LAUNCHER=true; DO_AW=true; DO_SLURP=true
fi

# ── Logging ──
log()     { echo -e "${BLUE}[INFO]${RESET} $1"; }
success() { echo -e "${GREEN}[OK]${RESET}  $1"; }
warn()    { echo -e "${YELLOW}[WARN]${RESET} $1"; }
error()   { echo -e "${RED}[ERR]${RESET} $1" >&2; }
header()  { echo; echo -e "${CYAN}━━━ $1 ━━━${RESET}"; }
vrun()    { $VERBOSE && echo -e " ${CYAN}→${RESET} $*" >&2; "$@"; }

# ── Error trap ──
trap 'error "Step '\''${CURRENT_STEP:-?}'\'' failed at line $LINENO\n       Fix the issue and re-run — completed steps are saved."; exit 1' ERR

# ── State tracking ──
is_step_done()  { grep -qxF "$1" "$STATE_FILE" 2>/dev/null; }
mark_step_done() { echo "$1" >> "$STATE_FILE"; }

# ── Pre-flight checks ──
preflight() {
	CURRENT_STEP="preflight"
	header "Pre-flight checks"

	local issues=()

	command -v pacman &>/dev/null || issues+=("pacman not found — not an Arch-based system?")
	command -v sudo &>/dev/null   || issues+=("sudo not found")
	command -v paru &>/dev/null   || issues+=("paru not found — AUR helper required")

	if ! ping -c 1 -W 2 archlinux.org &>/dev/null; then
		issues+=("No internet connectivity")
	fi

	if [ ${#issues[@]} -gt 0 ]; then
		error "Pre-flight checks failed:"
		for i in "${issues[@]}"; do echo "  • $i"; done
		exit 1
	fi

	success "All pre-flight checks passed"
}

# ── Package pre-scan ──
scan_packages() {
	local file="$1" manager="$2" label="$3" missing=()
	while IFS= read -r pkg; do
		[[ -z "$pkg" || "$pkg" == "#"* ]] && continue
		if ! "$manager" -Si "$pkg" &>/dev/null; then
			missing+=("$pkg")
		fi
	done < "$file"

	if [ ${#missing[@]} -gt 0 ]; then
		warn "$label packages not found in repos:"
		for pkg in "${missing[@]}"; do echo "    ${RED}✗${RESET} $pkg"; done
	else
		success "All $label packages found in repos"
	fi
}

# ── 1. Install dependencies ──
step_packages() {
	CURRENT_STEP="packages"
	header "Installing dependencies"

	if [ -f "$KIT_DIR/aur-packages.txt" ]; then
		scan_packages "$KIT_DIR/aur-packages.txt" paru "AUR"
		local aur_pkgs=($(grep -v '^#' "$KIT_DIR/aur-packages.txt" | tr '\n' ' '))
		if [ ${#aur_pkgs[@]} -gt 0 ]; then
			log "Installing ${#aur_pkgs[@]} AUR packages..."
			vrun paru -S --needed --noconfirm "${aur_pkgs[@]}" || warn "Some AUR packages may have failed"
		fi
	fi

	if [ -f "$KIT_DIR/packages.txt" ]; then
		scan_packages "$KIT_DIR/packages.txt" pacman "Official"
		local pkgs=($(grep -v '^#' "$KIT_DIR/packages.txt" | tr '\n' ' '))
		if [ ${#pkgs[@]} -gt 0 ]; then
			log "Installing ${#pkgs[@]} official packages..."
			vrun sudo pacman -S --needed --noconfirm "${pkgs[@]}" || warn "Some official packages may have failed"
		fi
	fi
	success "Dependencies installed"
}

# ── 2. Animated wallpaper patch ──
step_aw_patch() {
	CURRENT_STEP="aw_patch"
	header "Applying animated wallpaper patch"

	local aw_dir="$KIT_DIR/caelestia-aw"
	if [ ! -f "$aw_dir/patch.sh" ]; then
		log "Cloning caelestia-aw..."
		rm -rf "$aw_dir"
		vrun git clone --depth 1 https://github.com/AdiAmbassador/caelestia-aw.git "$aw_dir"
	fi
	vrun bash "$aw_dir/patch.sh"
	success "Animated wallpaper patch applied"
}

# ── 3. Launcher extras (clipboard, emoji, keybinds) ──
step_launcher_extras() {
	CURRENT_STEP="launcher_extras"
	header "Applying launcher extras patch"
	vrun bash "$KIT_DIR/launcher-extras/patch.sh"
	success "Launcher extras applied"
}

# ── 4. Patched slurp + screenshot script ──
step_slurp_patch() {
	CURRENT_STEP="slurp_patch"
	header "Building patched slurp"
	vrun bash "$KIT_DIR/slurp-escape-detect.sh"
	log "Installing screenshot helper to ~/.local/bin/"
	mkdir -p "$HOME/.local/bin"
	cp "$KIT_DIR/caelestia-screenshot" "$HOME/.local/bin/caelestia-screenshot"
	chmod +x "$HOME/.local/bin/caelestia-screenshot"
	success "Patched slurp + screenshot helper installed"
}

# ── 7. Relink shell config symlinks (always) ──
step_relink() {
	CURRENT_STEP="relink"
	header "Relinking shell config"
	vrun bash "$KIT_DIR/scripts/relink-shell.sh"
	success "Shell config relinked"
}

# ── 5. Reload shell ──
step_reload() {
	CURRENT_STEP="reload"
	header "Reloading Caelestia shell"
	qs -c caelestia kill 2>/dev/null || true
	sleep 1
	caelestia shell -d 2>/dev/null &
	success "Shell restarted"
}

# ── 6. Post-install verification ──
step_verify() {
	CURRENT_STEP="verify"
	header "Post-install verification"

	local bins=(cliphist grim slurp swappy hyprpicker wl-copy caelestia)
	local ok=true

	for bin in "${bins[@]}"; do
		if command -v "$bin" &>/dev/null; then
			echo "  ${GREEN}✓${RESET} $bin"
		else
			echo "  ${RED}✗${RESET} $bin — not on PATH"
			ok=false
		fi
	done

	$ok && success "All checks passed" || warn "Some binaries missing — try re-logging in"
}

# ── Uninstall ──
SHELL_DEST="/etc/xdg/quickshell/caelestia"
USER_QUICKSHELL="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/caelestia"
LOCAL_BIN="${HOME}/.local/bin"
CAELESTIA_CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}/caelestia"

uninstall_launcher_extras() {
	CURRENT_STEP="uninstall_launcher_extras"
	header "Removing launcher extras"

	log "Removing patched QML files..."
	local qml_files=(
		"$SHELL_DEST/modules/launcher/items/ClipboardItem.qml"
		"$SHELL_DEST/modules/launcher/items/EmojiItem.qml"
		"$SHELL_DEST/modules/launcher/items/KeybindItem.qml"
		"$SHELL_DEST/modules/launcher/services/Clipboard.qml"
		"$SHELL_DEST/modules/launcher/services/Emoji.qml"
		"$SHELL_DEST/modules/launcher/services/Keybinds.qml"
		"$SHELL_DEST/modules/launcher/services/LauncherSearch.qml"
		"$SHELL_DEST/modules/launcher/AppList.qml"
	)
	for f in "${qml_files[@]}"; do
		[ -f "$f" ] && vrun sudo rm -f "$f"
	done

	log "Removing quickshell symlinks..."
	local symlinks=(
		"modules/background/VideoWallpaper.qml"
		"modules/launcher/WallpaperItem.qml"
		"modules/launcher/items/ClipboardItem.qml"
		"modules/launcher/items/EmojiItem.qml"
		"modules/launcher/items/KeybindItem.qml"
		"modules/launcher/services/Clipboard.qml"
		"modules/launcher/services/Emoji.qml"
		"modules/launcher/services/Keybinds.qml"
		"modules/launcher/services/LauncherSearch.qml"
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
		[ -L "$target" ] && vrun rm -f "$target"
		[ -f "$target" ] && vrun rm -f "$target"
	done

	# Remove any real files caelestia may have cached locally
	for f in "$USER_QUICKSHELL/modules/launcher/AppList.qml"; do
		[ -f "$f" ] && vrun rm -f "$f"
	done

	log "Removing helper scripts..."
	local helpers=(
		caelestia-clipboard-copy caelestia-clipboard-json
		caelestia-emoji-copy caelestia-emoji-json
		caelestia-keybinds-json cliphist-launcher-update cliphist-picker
	)
	for h in "${helpers[@]}"; do
		[ -f "$LOCAL_BIN/$h" ] && vrun rm -f "$LOCAL_BIN/$h"
	done

	[ -f "$CAELESTIA_CONFIG/shell.json" ] && vrun rm -f "$CAELESTIA_CONFIG/shell.json"

	log "Restoring keybinds.lua..."
	local kb_file="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/hyprland/keybinds.lua"
	if [ -f "$kb_file" ]; then
		# Remove the appended launcher clipboard keybind
		vrun sed -i.bak '/^-- Clipboard history (launcher)$/,/^$/d' "$kb_file"
		rm -f "${kb_file}.bak"
		# Uncomment any keybinds the patch disabled (loop in case of repeated runs)
		while grep -q -- '-- \[caelestia-kit\] ' "$kb_file" 2>/dev/null; do
			vrun sed -i.bak 's/^-- \[caelestia-kit\] //' "$kb_file"
			rm -f "${kb_file}.bak"
		done
		success "keybinds.lua restored"
	else
		log "keybinds.lua not found — skipping"
	fi

	success "Launcher extras removed"
}

uninstall_slurp() {
	CURRENT_STEP="uninstall_slurp"
	header "Restoring original slurp"

	vrun sudo pacman -S --noconfirm slurp 2>/dev/null || log "slurp already at stock version"
	[ -f "$LOCAL_BIN/caelestia-screenshot" ] && vrun rm -f "$LOCAL_BIN/caelestia-screenshot"

	success "Original slurp restored"
}

uninstall_aw() {
	# Restore vanilla shell/CLI that caelestia-aw's patch replaced
	local aw_dir="$KIT_DIR/caelestia-aw"
	if [ -f "$aw_dir/uninstall.sh" ]; then
		CURRENT_STEP="uninstall_aw"
		header "Removing animated wallpaper patch"
		# Feed defaults: keep thumbnail cache
		printf 'y\nn\n' | vrun bash "$aw_dir/uninstall.sh" || true
	else
		warn "caelestia-aw clone not found — will restore via package reinstall"
	fi
}

restore_caelestia_stock() {
	log "Restoring original QML files from backup..."
	local backup_dir="$KIT_DIR/.backups"
	if [ -d "$backup_dir" ]; then
		for f in "$backup_dir"/*; do
			[ -f "$f" ] || continue
			local name="$(basename "$f")"
			local dest=""
			case "$name" in
				AppList.qml) dest="$SHELL_DEST/modules/launcher/AppList.qml" ;;
			esac
			if [ -n "$dest" ]; then
				vrun sudo cp "$f" "$dest"
			fi
		done
		rm -rf "$backup_dir"
		success "Original QML restored from backup"
	else
		log "No backups found, reinstalling caelestia shell..."
		vrun paru -S --noconfirm --rebuild caelestia-shell caelestia-cli quickshell-git
		success "Caelestia shell reinstalled"
	fi

	# Restore symlinks for AppList.qml so QML can find it
	# as a sibling type when loaded via other ~/.config/quickshell/ symlinks
	mkdir -p "$USER_QUICKSHELL/modules/launcher" "$USER_QUICKSHELL/services"
	for pair in "modules/launcher/AppList.qml"; do
		[ -e "$USER_QUICKSHELL/$pair" ] || ln -s "$SHELL_DEST/$pair" "$USER_QUICKSHELL/$pair"
	done
}

uninstall_all() {
	echo
	echo -e "${CYAN}╔══════════════════════════════════════════════════╗${RESET}"
	echo -e "${CYAN}║${RESET}        ${BOLD}caelestia-kit uninstaller${RESET}                ${CYAN}║${RESET}"
	echo -e "${CYAN}╚══════════════════════════════════════════════════╝${RESET}"
	echo

	$DO_LAUNCHER && uninstall_launcher_extras
	$DO_SLURP && uninstall_slurp
	$DO_AW && uninstall_aw

	if $DO_LAUNCHER || $DO_AW; then
		restore_caelestia_stock
	fi

	[ -f "$STATE_FILE" ] && rm -f "$STATE_FILE" && success "Install state cleared"

	if $DO_LAUNCHER || $DO_AW; then
		log "Restarting Caelestia shell..."
		qs -c caelestia kill 2>/dev/null || true
		sleep 1
		caelestia shell -d 2>/dev/null &
		success "Shell restarted"
	fi

	echo
	success "All selected patches removed. Caelestia is back to vanilla."
}

# ── Main ──
main() {
	if $DO_UNINSTALL; then
		uninstall_all
		exit 0
	fi

	echo
	echo -e "${CYAN}╔══════════════════════════════════════════════════╗${RESET}"
	echo -e "${CYAN}║${RESET}          ${BOLD}caelestia-kit installer${RESET}                  ${CYAN}║${RESET}"
	echo -e "${CYAN}╚══════════════════════════════════════════════════╝${RESET}"
	$VERBOSE && echo -e " ${CYAN}→${RESET} Verbose mode on" >&2
	echo

	preflight

	if is_step_done "packages"; then
		success "Step 'packages' already completed — skipping"
	else
		CURRENT_STEP="packages"
		step_packages
		mark_step_done "packages"
	fi

	if $DO_AW; then
		if is_step_done "aw_patch"; then
			success "Step 'aw_patch' already completed — skipping"
		else
			CURRENT_STEP="aw_patch"
			step_aw_patch
			mark_step_done "aw_patch"
		fi
	else
		log "Skipping animated wallpaper (use --aw to enable)"
	fi

	if $DO_LAUNCHER; then
		if is_step_done "launcher_extras"; then
			success "Step 'launcher_extras' already completed — skipping"
		else
			CURRENT_STEP="launcher_extras"
			step_launcher_extras
			mark_step_done "launcher_extras"
		fi
	else
		log "Skipping launcher extras (use --launcher-extras to enable)"
	fi

	if $DO_SLURP; then
		if is_step_done "slurp_patch"; then
			success "Step 'slurp_patch' already completed — skipping"
		else
			CURRENT_STEP="slurp_patch"
			step_slurp_patch
			mark_step_done "slurp_patch"
		fi
	else
		log "Skipping slurp patch (use --slurp to enable)"
	fi

	CURRENT_STEP="relink"
	step_relink

	if $DO_LAUNCHER || $DO_AW; then
		if is_step_done "reload"; then
			log "Skipping shell reload"
		else
			CURRENT_STEP="reload"
			step_reload
			mark_step_done "reload"
		fi
	fi

	if is_step_done "verify"; then
		success "Step 'verify' already completed — skipping"
	else
		CURRENT_STEP="verify"
		step_verify
		mark_step_done "verify"
	fi

	echo
	echo -e "${GREEN}╔══════════════════════════════════════════════════╗${RESET}"
	echo -e "${GREEN}║${RESET}       ${BOLD}caelestia-kit installation complete!${RESET}       ${GREEN}║${RESET}"
	echo -e "${GREEN}╚══════════════════════════════════════════════════╝${RESET}"
	echo
	echo "  Next steps:"
	$DO_AW && echo "  - Add videos to ~/Pictures/Wallpapers/Animated/"
	$DO_LAUNCHER && echo "  - Open launcher (Super), type >wallpaper, >clipboard, >emoji, >keybinds"
	echo "  - Re-run after paru -Syu to re-apply patches"
	echo "  - Delete .install-state to force a full re-run"
	echo
}

main
