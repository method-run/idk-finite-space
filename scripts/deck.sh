#!/bin/sh
# Makes the Steam build of the game for Linux, and copies it to your own Steam Deck over SSH, to ~/Games/finite-space.
# The Steam shortcut on the Deck then runs the new copy. The build has Steam in it, so it is for your own Deck only:
# see docs/steam-builds.md.
#
# The Deck's address comes from DECK, or from the file .deck-address, which git ignores.
# The Deck needs SSH turned on: see docs/download.md.
set -e
here=$(cd "$(dirname "$0")" && pwd)
root=$(dirname "$here")
deck="$DECK"
[ -n "$deck" ] || [ ! -f "$root/.deck-address" ] || deck=$(tr -d '[:space:]' < "$root/.deck-address")
if [ -z "$deck" ]; then
	echo "No Deck address. Put it in .deck-address, or run: DECK=<address> npm run deck" >&2
	exit 1
fi
target="deck@$deck"
folder="Games/finite-space"
ssh_options="-o BatchMode=yes -o ConnectTimeout=10"

out="$root/build/steam/linux"
rm -rf "$out"
mkdir -p "$out"
echo "== Building for Linux, with Steam"
# The game knows its build, so that online play can check that every machine runs the host's build.
sh "$here/build-id.sh"
# GodotSteam, so that the Deck can host and join over Steam.
sh "$here/godotsteam.sh"
trap 'rm -f "$root/game/scripts/build_id.gd" "$root/game/scripts/build_id.gd.uid"' EXIT
sh "$here/godot.sh" --headless --path "$root/game" --import >/dev/null 2>&1 || true
sh "$here/godot.sh" --headless --path "$root/game" --export-release "Linux Steam" "$out/finite-space.x86_64" 2>&1 \
	| grep -E "ERROR" || true
[ -x "$out/finite-space.x86_64" ] || { echo "The Linux export made no game file." >&2; exit 1; }
cp "$root/LICENSE" "$root/LICENSING.md" "$out/"
cp -r "$root/licenses" "$out/"

echo "== Copying to $target:~/$folder"
ssh $ssh_options "$target" "mkdir -p ~/$folder" || {
	echo "Can not reach the Deck at $deck. Is it awake, on the same Wi-Fi, with SSH on?" >&2
	exit 1
}
# Linux does not let a program be overwritten while it runs. So the game goes to a new name first,
# then takes the place of the old one: that works while the old one runs, and the next start uses the new one.
scp $ssh_options -q "$out/finite-space.x86_64" "$target:~/$folder/finite-space.x86_64.new"
scp $ssh_options -q -r "$out/LICENSE" "$out/LICENSING.md" "$out/licenses" "$target:~/$folder/"
# GodotSteam's library and Steam's. The game loads them only when a player hosts or joins over Steam. Each goes to a
# new name first, as the game does, so that a running game keeps its own copy.
for library in "$out"/*.so; do
	name=$(basename "$library")
	scp $ssh_options -q "$library" "$target:~/$folder/$name.new"
	ssh $ssh_options "$target" "mv -f ~/$folder/$name.new ~/$folder/$name"
done
ssh $ssh_options "$target" "mv -f ~/$folder/finite-space.x86_64.new ~/$folder/finite-space.x86_64 && ls -l ~/$folder"
# The brackets keep pgrep from finding this command itself, whose text holds the game's path too.
if ssh $ssh_options "$target" "pgrep -f '[${folder:0:1}]${folder:1}/finite-space.x86_64' >/dev/null"; then
	echo "Done. The game is still running on the Deck: quit it, and start it again to get this version."
else
	echo "Done. Start Finite Space from Game Mode."
fi
