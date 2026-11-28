#!/bin/sh
# Prints every GDScript error and warning of the project (file:line, message):
#   tools/check_script_warnings.sh [godot command...]
cd "$(dirname "$0")/.." || exit 1
[ $# -eq 0 ] && set -- godot
yes c | head -200000 | "$@" --headless --path . -d -s res://tools/check_script_warnings.gd 2>&1 \
	| sed 's/^debug> //' | grep -A1 -E "^(WARNING|SCRIPT ERROR)" | grep -v "^--" | paste - - \
	| grep "GDScript::reload\|Parse Error\|Compile Error" | sed 's/ at line [0-9]*//' \
	| sed -E 's/^(WARNING|SCRIPT ERROR): (.*)\s+at: GDScript::reload \((.*)\)$/\3\t\1: \2/' | sort -u
