#!/bin/sh
# Exports the game as an Xcode project for iPad and iPhone, and opens it in Xcode.
# In Xcode, pick your iPad as the destination and press Run.
#
# Apple needs your Team ID to sign the app. Sign in to Xcode with your Apple ID once
# (Xcode > Settings > Accounts), and this script finds the ID. Or give it as APPLE_TEAM_ID.
# The ID stays out of the repository: the script puts it in the export settings only while it
# exports, then takes it out again.
set -e
here=$(cd "$(dirname "$0")" && pwd)
root=$(dirname "$here")
presets="$root/game/export_presets.cfg"
out="$root/build/ios"

team="$APPLE_TEAM_ID"
if [ -z "$team" ]; then
	team=$(defaults read com.apple.dt.Xcode IDEProvisioningTeamByIdentifier 2>/dev/null \
		| sed -n 's/.*teamID = \([A-Z0-9]\{10\}\);.*/\1/p' | head -n 1)
fi
if [ -z "$team" ]; then
	echo "No Apple Team ID. Sign in to Xcode with your Apple ID (Xcode > Settings > Accounts)," >&2
	echo "or run: APPLE_TEAM_ID=<your team ID> npm run ipad" >&2
	exit 1
fi

restore() {
	sed -i '' 's/^application\/app_store_team_id=".*"$/application\/app_store_team_id=""/' "$presets"
	rm -f "$root/game/scripts/build_id.gd" "$root/game/scripts/build_id.gd.uid"
}
trap restore EXIT
sed -i '' "s/^application\/app_store_team_id=\"\"$/application\/app_store_team_id=\"$team\"/" "$presets"

rm -rf "$out"
mkdir -p "$out"
# The game knows its build, so that online play can check that every machine runs the host's build.
sh "$here/build-id.sh"
sh "$here/godot.sh" --headless --path "$root/game" --import >/dev/null 2>&1 || true
sh "$here/godot.sh" --headless --path "$root/game" --export-release iPad "$out/finite-space.ipa" 2>&1 \
	| grep -E "ERROR|error" || true
project=$(ls -d "$out"/*.xcodeproj 2>/dev/null | head -n 1)
[ -n "$project" ] || { echo "The export made no Xcode project in $out." >&2; exit 1; }
echo "Made $project"
[ -n "$NO_OPEN" ] || open -a /Applications/Xcode.app "$project"
