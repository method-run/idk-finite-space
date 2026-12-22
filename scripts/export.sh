#!/bin/sh
# Exports the game for Linux, Windows, and macOS, and zips each build in build/:
# finite-space-linux.zip, finite-space-windows.zip, and finite-space-macos.zip.
# The names have no version, so that a link to the newest release always works.
# Needs Godot's export templates for the same Godot version.
set -e
here=$(cd "$(dirname "$0")" && pwd)
root=$(dirname "$here")
build="$root/build"
rm -rf "$build"
mkdir -p "$build/linux" "$build/windows" "$build/macos"

export_preset() {
	echo "== $1"
	sh "$here/godot.sh" --headless --path "$root/game" --export-release "$1" "$2" 2>&1 \
		| grep -vE "Case mismatch|open_internal" || true
	[ -e "$2" ] || { echo "The $1 export made no file at $2." >&2; exit 1; }
}

# The desktop builds play over Steam. The iPad build has no Steam: its preset leaves GodotSteam out.
sh "$here/godotsteam.sh"
# The game knows its build, so that online play can check that every machine runs the host's build.
sh "$here/build-id.sh"
trap 'rm -f "$root/game/scripts/build_id.gd" "$root/game/scripts/build_id.gd.uid"' EXIT
sh "$here/godot.sh" --headless --path "$root/game" --import >/dev/null 2>&1 || true
export_preset Linux "$build/linux/finite-space.x86_64"
export_preset Windows "$build/windows/finite-space.exe"
export_preset macOS "$build/macos/finite-space.zip"

# Each build has the game's licences, and Godot's licence and the licences of the libraries inside Godot,
# which Godot's licence asks every game to include. The game's Credits show them too.
for system in linux windows; do
	cp "$root/LICENSE" "$root/LICENSING.md" "$build/$system/"
	cp -r "$root/licenses" "$build/$system/"
done
(cd "$build/linux" && zip -qr "$build/finite-space-linux.zip" .)
(cd "$build/windows" && zip -qr "$build/finite-space-windows.zip" .)
# Godot already zips the macOS app. The licences go next to the app in the zip.
mv "$build/macos/finite-space.zip" "$build/finite-space-macos.zip"
(cd "$root" && zip -qr "$build/finite-space-macos.zip" LICENSE LICENSING.md licenses)
ls -l "$build"/*.zip
