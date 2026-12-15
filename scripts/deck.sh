#!/bin/sh
# Builds the game for Linux and copies it to a Steam Deck over SSH, to ~/Games/finite-space.
# The Steam shortcut on the Deck then runs the new copy.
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

out="$root/build/linux"
rm -rf "$out"
mkdir -p "$out"
echo "== Building for Linux"
sh "$here/godot.sh" --headless --path "$root/game" --import >/dev/null 2>&1 || true
sh "$here/godot.sh" --headless --path "$root/game" --export-release Linux "$out/finite-space.x86_64" 2>&1 \
	| grep -E "ERROR" || true
[ -x "$out/finite-space.x86_64" ] || { echo "The Linux export made no game file." >&2; exit 1; }
cp "$root/LICENSE" "$root/LICENSING.md" "$out/"
cp -r "$root/licenses" "$out/"

echo "== Copying to $target:~/$folder"
ssh $ssh_options "$target" "mkdir -p ~/$folder" || {
	echo "Can not reach the Deck at $deck. Is it awake, on the same Wi-Fi, with SSH on?" >&2
	exit 1
}
scp $ssh_options -q -r "$out"/* "$target:~/$folder/"
ssh $ssh_options "$target" "ls -l ~/$folder"
echo "Done. Start Finite Space from Game Mode."
