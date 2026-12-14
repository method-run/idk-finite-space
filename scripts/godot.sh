#!/bin/sh
# Runs Godot with the arguments given. Finds Godot in this order:
# the GODOT environment variable, the Mac app in /Applications, then `godot` on the PATH.
if [ -n "$GODOT" ]; then
	exec "$GODOT" "$@"
elif [ -x /Applications/Godot.app/Contents/MacOS/Godot ]; then
	exec /Applications/Godot.app/Contents/MacOS/Godot "$@"
elif command -v godot >/dev/null 2>&1; then
	exec godot "$@"
fi
echo "Godot not found. Install Godot 4.8, or set GODOT to the path of the Godot program." >&2
exit 1
