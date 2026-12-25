#!/bin/sh
# Puts GodotSteam in game/addons/godotsteam/, so that the game can play over Steam. GodotSteam is under the MIT
# licence. It brings the Steamworks SDK's own library, which is closed: see LICENSING.md.
#
# The files are not in git, because they are large. This script downloads one exact version, checks it, and puts only
# the libraries for macOS, Linux on x86_64, and Windows on x86_64 in the game. It leaves out GodotSteam's editor
# updater, which asks the internet for new versions and could change the version that the game uses.
#
# Without these files, the game runs as before, but with no Steam. The tests do not need them. The Steam builds do:
# `npm run build:steam` runs this script first. The builds for GitHub leave GodotSteam out, even when it is here.
# Run it again to change nothing; delete game/addons/godotsteam/ to get the files again.
set -e
here=$(cd "$(dirname "$0")" && pwd)
root=$(dirname "$here")
version="4.24"
url="https://codeberg.org/godotsteam/godotsteam/releases/download/v4.24-gde/godotsteam-4.24-gdextension-plugin-4.4.zip"
sha256="d4358888959a03f4df0c71aafbcdca8f34b8cb9d4522aa5c8454f0e9e3debbf7"
addon="$root/game/addons/godotsteam"

if [ -f "$addon/version.txt" ] && [ "$(cat "$addon/version.txt")" = "$version" ]; then
	exit 0
fi

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
echo "Downloading GodotSteam $version ..."
curl -fsSL -o "$work/godotsteam.zip" "$url"
got=$(shasum -a 256 "$work/godotsteam.zip" | cut -d ' ' -f 1)
if [ "$got" != "$sha256" ]; then
	echo "The GodotSteam download is not the expected file (SHA-256 $got)." >&2
	exit 1
fi
unzip -q "$work/godotsteam.zip" -d "$work/zip" \
	'addons/godotsteam/osx/*' 'addons/godotsteam/linux64/*' 'addons/godotsteam/win64/*' 'addons/godotsteam/license.md'

rm -rf "$addon"
mkdir -p "$addon"
cp -R "$work/zip/addons/godotsteam/osx" "$work/zip/addons/godotsteam/linux64" "$work/zip/addons/godotsteam/win64" "$addon/"
cp "$work/zip/addons/godotsteam/license.md" "$addon/"
# Only the three systems of the Steam builds. The iPad build has no Steam.
cat > "$addon/godotsteam.gdextension" <<'EOF'
[configuration]
entry_symbol = "godotsteam_init"
compatibility_minimum = "4.4"

[libraries]
linux.debug.x86_64 = "res://addons/godotsteam/linux64/libgodotsteam.linux.template_debug.x86_64.so"
linux.release.x86_64 = "res://addons/godotsteam/linux64/libgodotsteam.linux.template_release.x86_64.so"
macos.debug = "res://addons/godotsteam/osx/libgodotsteam.macos.template_debug.universal.dylib"
macos.release = "res://addons/godotsteam/osx/libgodotsteam.macos.template_release.universal.dylib"
windows.debug.x86_64 = "res://addons/godotsteam/win64/libgodotsteam.windows.template_debug.x86_64.dll"
windows.release.x86_64 = "res://addons/godotsteam/win64/libgodotsteam.windows.template_release.x86_64.dll"

[dependencies]
linux.x86_64 = { "res://addons/godotsteam/linux64/libsteam_api.so": "" }
macos.universal = { "res://addons/godotsteam/osx/libsteam_api.dylib": "" }
windows.x86_64 = { "res://addons/godotsteam/win64/steam_api64.dll": "" }
EOF
echo "$version" > "$addon/version.txt"
echo "GodotSteam $version is in game/addons/godotsteam/."
