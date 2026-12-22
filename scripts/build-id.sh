#!/bin/sh
# Writes game/scripts/build_id.gd, so that an exported game knows its build: the commit, and "+changes" when the
# game's files have changes that are not in a commit. Online, every machine must run the host's build.
# The export scripts run it just before they export, and delete the file after. See game/scripts/build.gd.
root=$(cd "$(dirname "$0")/.." && pwd)
commit=$(git -C "$root" rev-parse --short HEAD 2>/dev/null || echo unknown)
if [ -n "$(git -C "$root" status --porcelain -- game 2>/dev/null)" ]; then
	commit="$commit+changes"
fi
printf 'extends RefCounted\n## Written by scripts/build-id.sh for an export. Not in git.\nconst ID := "%s"\n' "$commit" \
	> "$root/game/scripts/build_id.gd"
