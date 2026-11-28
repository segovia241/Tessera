#!/bin/sh
# Prints every GDScript warning of the project, counted by kind:
#   tools/check_script_warnings.sh [godot command...]
cd "$(dirname "$0")/.." || exit 1
[ $# -eq 0 ] && set -- godot
yes c | head -200000 | "$@" --headless --path . -d -s res://tools/check_script_warnings.gd 2>&1 \
	| grep -A1 "^WARNING" | grep -v "^--" | paste - - | sed 's/ at line [0-9]*//' \
	| sed -E 's/^WARNING: (.*)\s+at: GDScript::reload \((.*)\)$/\2\t\1/' | sort -u
