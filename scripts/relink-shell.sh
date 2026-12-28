#!/usr/bin/env bash
# scripts/relink-shell.sh — recreate missing Caelestia shell config symlinks.
# Idempotent. Never overwrites real files. --dry-run prints actions only.
set -euo pipefail

SHELL_DEST="${SHELL_DEST:-/etc/xdg/quickshell/caelestia}"
USER_QUICKSHELL="${USER_QUICKSHELL:-${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/caelestia}"
DRY_RUN=false

usage() {
    cat <<EOF
Usage: relink-shell.sh [--dry-run]

Mirror $SHELL_DEST into $USER_QUICKSHELL as per-file symlinks.
Creates missing links, removes dangling ones, never overwrites real files.

  --dry-run   print planned actions without changing anything
  -h, --help  show this help
EOF
}

for arg in "$@"; do
    case "$arg" in
        --dry-run) DRY_RUN=true ;;
        -h|--help) usage; exit 0 ;;
        *) echo "relink: unknown argument: $arg" >&2; usage >&2; exit 2 ;;
    esac
done

created=0; removed=0; skipped=0; stale=0

skip_rel() {
    case "$1" in
        .github/*|nix/*|scripts/*|extras/*|.vscode/*) return 0 ;;
        README.md|.gitignore|.clang-format|.envrc|flake.lock.*) return 0 ;;
        *) return 1 ;;
    esac
}

[ -d "$SHELL_DEST" ] || { echo "relink: no source tree $SHELL_DEST" >&2; exit 1; }
[ -L "$USER_QUICKSHELL" ] && { echo "relink: config dir is itself a symlink; refusing" >&2; exit 1; }
mkdir -p "$USER_QUICKSHELL"

# 1) drop dangling symlinks that point into SHELL_DEST
while IFS= read -r -d '' link; do
    rel="${link#"$USER_QUICKSHELL"/}"
    tgt="$(readlink "$link")"
    case "$tgt" in "$SHELL_DEST"/*) ;; *) continue ;; esac
    [ -e "$tgt" ] && continue
    if $DRY_RUN; then
        echo "would remove dangling: $rel"
    else
        rm -f "$link"
        echo "removed dangling: $rel"
    fi
    removed=$((removed+1))
done < <(find "$USER_QUICKSHELL" -type l -print0)

# 2) create missing links; never overwrite real files
while IFS= read -r -d '' src; do
    rel="${src#"$SHELL_DEST"/}"
    skip_rel "$rel" && continue
    dst="$USER_QUICKSHELL/$rel"
    if [ -L "$dst" ]; then
        continue                        # symlink already present (step 1 proved it resolves)
    fi
    if [ -e "$dst" ]; then              # real local override -> keep
        skipped=$((skipped+1))
        if cmp -s "$src" "$dst"; then
            stale=$((stale+1))
            echo "warn: stale override (identical to upstream): $rel"
        fi
        continue
    fi
    if $DRY_RUN; then
        echo "would link: $rel"
    else
        mkdir -p "$(dirname "$dst")"
        ln -s "$src" "$dst"
        echo "linked: $rel"
    fi
    created=$((created+1))
done < <(find "$SHELL_DEST" -type f -print0)

echo "relink: created=$created removed-dangling=$removed skipped-real=$skipped stale-suspect=$stale"
