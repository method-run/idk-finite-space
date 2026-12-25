#!/bin/sh
# Exports the game for Linux, Windows, and macOS. It makes one of two kinds of build:
#
# - With no argument, the builds for GitHub Releases. They have no Steam in them, so online play goes by address. Each
#   build is zipped in build/: finite-space-linux.zip, finite-space-windows.zip, and finite-space-macos.zip. The names
#   have no version, so that a link to the newest release always works.
# - With "steam", the builds with GodotSteam, which play over Steam. Each is a folder: build/steam/linux/,
#   build/steam/windows/, and build/steam/macos/. They are for tests over Steam now, and for Steam later. They reach
#   players only through Steam, so they are not zipped. See docs/steam-builds.md.
#
# Each kind replaces only its own builds. It fails when a build for GitHub has Steam in it, or a Steam build has none.
# Needs Godot's export templates for the same Godot version.
set -e
here=$(cd "$(dirname "$0")" && pwd)
root=$(dirname "$here")
build="$root/build"
case "$1" in
	"") kind=github ;;
	steam) kind=steam ;;
	*) echo "Run it with no argument for the builds for GitHub, or with \"steam\" for the Steam builds." >&2; exit 2 ;;
esac
if [ "$kind" = steam ]; then
	out="$build/steam"
	preset=" Steam"
	rm -rf "$out"
else
	out="$build"
	preset=""
	rm -rf "$out/linux" "$out/windows" "$out/macos" "$out"/finite-space-*.zip
fi
mkdir -p "$out/linux" "$out/windows" "$out/macos"

export_preset() {
	echo "== $1"
	sh "$here/godot.sh" --headless --path "$root/game" --export-release "$1" "$2" 2>&1 \
		| grep -vE "Case mismatch|open_internal" || true
	[ -e "$2" ] || { echo "The $1 export made no file at $2." >&2; exit 1; }
}

# Each build has the game's licences, and Godot's licence and the licences of the libraries inside Godot, which
# Godot's licence asks every game to include. A Steam build has GodotSteam's licence too. The game's Credits show them.
licences() {
	cp "$root/LICENSE" "$root/LICENSING.md" "$1/"
	cp -R "$root/licenses" "$1/"
	if [ "$kind" != steam ]; then
		rm "$1/licenses/godotsteam-license.txt"
	fi
}

# A build for GitHub must have no Steam in it. The presets of these builds leave out addons/godotsteam/, so Godot copies
# none of GodotSteam's files and none of its libraries, even when GodotSteam is in the project. This checks that no file
# is named for Steam, and that the game's program and pack never name GodotSteam or Steam's library.
check_no_steam() {
	found=$(find "$out/linux" "$out/windows" -iname '*steam*'; unzip -Z1 "$out/finite-space-macos.zip" | grep -i steam || true)
	for game in "$out/linux/finite-space.x86_64" "$out/windows/finite-space.exe"; do
		if LC_ALL=C grep -a -q -i -e godotsteam -e steam_api "$game"; then
			found="$found $game"
		fi
	done
	if unzip -p "$out/finite-space-macos.zip" '*/Contents/MacOS/*' '*.pck' | LC_ALL=C grep -a -q -i -e godotsteam -e steam_api; then
		found="$found finite-space-macos.zip"
	fi
	if [ -n "$found" ]; then
		rm -f "$out"/finite-space-*.zip
		echo "A build for GitHub has Steam in it, so its zips are deleted:" $found >&2
		exit 1
	fi
}

# A Steam build must have GodotSteam's library and Steam's own library.
check_steam() {
	for library in "$out/linux/libsteam_api.so" "$out/linux/libgodotsteam."*.so \
			"$out/windows/steam_api64.dll" "$out/windows/libgodotsteam."*.dll \
			"$out/macos/"*.app/Contents/Frameworks/libsteam_api.dylib "$out/macos/"*.app/Contents/Frameworks/libgodotsteam.*.dylib; do
		[ -e "$library" ] || { echo "A Steam build has no Steam library: $library" >&2; exit 1; }
	done
}

if [ "$kind" = steam ]; then
	sh "$here/godotsteam.sh"
fi
# The game knows its build, so that online play can check that every machine runs the host's build.
sh "$here/build-id.sh"
trap 'rm -f "$root/game/scripts/build_id.gd" "$root/game/scripts/build_id.gd.uid"' EXIT
sh "$here/godot.sh" --headless --path "$root/game" --import >/dev/null 2>&1 || true
export_preset "Linux$preset" "$out/linux/finite-space.x86_64"
export_preset "Windows$preset" "$out/windows/finite-space.exe"
export_preset "macOS$preset" "$out/macos/finite-space.zip"
licences "$out/linux"
licences "$out/windows"

if [ "$kind" = steam ]; then
	# Godot zips the macOS app. A Steam build is a folder, so the app comes out of the zip, with the licences next to it.
	unzip -q "$out/macos/finite-space.zip" -d "$out/macos"
	rm "$out/macos/finite-space.zip"
	licences "$out/macos"
	check_steam
	ls -l "$out"/*
	echo "These builds have Steam in them. Share them only through Steam: see docs/steam-builds.md."
	exit 0
fi

(cd "$out/linux" && zip -qr "$out/finite-space-linux.zip" .)
(cd "$out/windows" && zip -qr "$out/finite-space-windows.zip" .)
# Godot already zips the macOS app. The licences go next to the app in the zip.
mv "$out/macos/finite-space.zip" "$out/finite-space-macos.zip"
licences "$out/macos"
(cd "$out/macos" && zip -qr "$out/finite-space-macos.zip" LICENSE LICENSING.md licenses)
check_no_steam
ls -l "$out"/*.zip
