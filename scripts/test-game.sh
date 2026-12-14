#!/bin/sh
# Runs every test in game/tests/ without a window. Stops at the first test file that fails.
# Godot must import the project first, so that it knows the names of the scripts' classes.
set -e
here=$(dirname "$0")
sh "$here/godot.sh" --headless --path game --import >/dev/null 2>&1 || true
for test in game/tests/test_*.gd; do
	name=$(basename "$test")
	echo "== $name"
	output=$(sh "$here/godot.sh" --headless --path game -s "tests/$name" 2>&1) || {
		echo "$output" | grep -vE "Case mismatch|open_internal"
		exit 1
	}
	echo "$output" | grep -E "FAILED|passed|failed|SCRIPT ERROR"
done
