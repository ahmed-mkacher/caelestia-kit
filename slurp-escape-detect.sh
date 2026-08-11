#!/bin/sh
set -e

for tool in curl python3 meson ninja; do
	if ! command -v "$tool" >/dev/null 2>&1; then
		echo "==> Missing build dependency: $tool" >&2
		echo "    Install it with: sudo pacman -S $tool" >&2
		exit 1
	fi
done

WORKDIR=$(mktemp -d)
trap 'rm -rf "$WORKDIR"' EXIT

echo "==> Downloading slurp v1.5.0..."
curl -sL "https://github.com/emersion/slurp/archive/refs/tags/v1.5.0.tar.gz" | tar xz -C "$WORKDIR"
cd "$WORKDIR/slurp-1.5.0"

echo "==> Patching main.c..."

cat > "$WORKDIR/patch.py" << 'PYEOF'
import sys

with open(sys.argv[1], 'r') as f:
    content = f.read()

# Change 1: have click produce 1x1 point, add handle_selection_cancelled
old1 = ("\tif (current_selection->has_selection) {\n"
        "\t\tstate->result = current_selection->selection;\n"
        "\t}\n"
        "\tstate->running = false;\n"
        "}")
new1 = ("\tif (current_selection->has_selection) {\n"
        "\t\tstate->result = current_selection->selection;\n"
        "\t} else {\n"
        "\t\tstate->result.x = current_selection->x;\n"
        "\t\tstate->result.y = current_selection->y;\n"
        "\t\tstate->result.width = state->result.height = 1;\n"
        "\t}\n"
        "\tstate->running = false;\n"
        "}\n"
        "\n"
        "static void handle_selection_cancelled(struct slurp_seat *seat) {\n"
        "\tstruct slurp_state *state = seat->state;\n"
        "\tseat->pointer_selection.has_selection = false;\n"
        "\tseat->touch_selection.has_selection = false;\n"
        "\tstate->edit_anchor = false;\n"
        "\tstate->running = false;\n"
        "}")
assert old1 in content, "Change 1: context not found"
content = content.replace(old1, new1, 1)

# Change 2: pointer_handle_button - left-button only, right/middle cancel
old2 = ("\tseat->button_state = button_state;\n"
        "\n"
        "\tswitch (button_state) {\n"
        "\tcase WL_POINTER_BUTTON_STATE_PRESSED:\n"
        "\t\thandle_selection_start(seat, &seat->pointer_selection);\n"
        "\t\tbreak;\n"
        "\tcase WL_POINTER_BUTTON_STATE_RELEASED:\n"
        "\t\thandle_selection_end(seat, &seat->pointer_selection);\n"
        "\t\tbreak;\n"
        "\t}\n"
        "}")
new2 = ("\tseat->button_state = button_state;\n"
        "\n"
        "\tswitch (button) {\n"
        "\tcase BTN_LEFT:\n"
        "\t\tswitch (button_state) {\n"
        "\t\tcase WL_POINTER_BUTTON_STATE_PRESSED:\n"
        "\t\t\thandle_selection_start(seat, &seat->pointer_selection);\n"
        "\t\t\tbreak;\n"
        "\t\tcase WL_POINTER_BUTTON_STATE_RELEASED:\n"
        "\t\t\thandle_selection_end(seat, &seat->pointer_selection);\n"
        "\t\t\tbreak;\n"
        "\t\t}\n"
        "\t\tbreak;\n"
        "\tdefault:\n"
        "\t\thandle_selection_cancelled(seat);\n"
        "\t\tbreak;\n"
        "\t}\n"
        "}")
assert old2 in content, "Change 2: context not found"
content = content.replace(old2, new2, 1)

# Change 3: Escape key - call handle_selection_cancelled + write to stderr
old3 = ("\t\tcase XKB_KEY_Escape:\n"
        "\t\t\tseat->pointer_selection.has_selection = false;\n"
        "\t\t\tseat->touch_selection.has_selection = false;\n"
        "\t\t\tstate->edit_anchor = false;\n"
        "\t\t\tstate->running = false;\n"
        "\t\t\tbreak;")
new3 = ('\t\tcase XKB_KEY_Escape:\n'
        '\t\t\tfprintf(stderr, "ESC pressed\\n");\n'
        '\t\t\thandle_selection_cancelled(seat);\n'
        '\t\t\tbreak;')
assert old3 in content, "Change 3: context not found"
content = content.replace(old3, new3, 1)

with open(sys.argv[1], 'w') as f:
    f.write(content)
print("ok")
PYEOF

python3 "$WORKDIR/patch.py" main.c

echo "==> Building..."
meson setup build --buildtype=release
ninja -C build

echo "==> Installing (requires sudo)..."
sudo cp build/slurp /usr/bin/slurp
echo "==> Done! Left-click = point selection, Escape = cancel."
