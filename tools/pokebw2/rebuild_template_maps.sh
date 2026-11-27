#!/usr/bin/env bash
# Rebuilds the Pokémon template's Emerald maps (docs/user/pokebw2/OPENING.md):
#   tools/pokebw2/rebuild_template_maps.sh <scratch project made from the template> [pokeemerald]
# FILES are the scenes Godot's to_snake_case gives the MAPS, in the same order.
# Copies Tessera's addons and the template's assets into the scratch project, converts the maps of
# MAPS with tools/demo/make_emerald_map2d.gd, wires them with tools/pokebw2/build_opening_maps.gd and
# copies the scenes back into templates/pokebw2/maps (Littleroot keeps the test map in its shared maps).
# GODOT (default: godot) runs Godot; wrap it to limit memory.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
P="$1"
E="${2:-$ROOT/../pokeemerald}"
GODOT="${GODOT:-godot}"
MAPS=(InsideOfTruck LittlerootTown LittlerootTown_BrendansHouse_1F LittlerootTown_BrendansHouse_2F LittlerootTown_ProfessorBirchsLab Route101 OldaleTown OldaleTown_Mart OldaleTown_PokemonCenter_1F)
rm -rf "$P/addons/tessera_runtime" "$P/addons/tessera_pokebw2"
cp -r "$ROOT/addons/tessera_runtime" "$ROOT/addons/tessera_pokebw2" "$P/addons/"
cp -r "$ROOT/templates/pokebw2/assets/." "$P/assets/"
cp -r "$ROOT/templates/pokebw2/tilesets/." "$P/tilesets/"
mkdir -p "$P/tools"
cp "$ROOT/tools/demo/make_emerald_map2d.gd" "$ROOT/tools/pokebw2/build_opening_maps.gd" "$P/tools/"
$GODOT --headless --path "$P" --import > /dev/null 2>&1 || true
for dir in "$ROOT"/templates/pokebw2/assets/emerald/tilesets/*/; do
	pair="$(basename "$dir")"
	if [ ! -f "$ROOT/templates/pokebw2/tilesets/emerald_$pair.tres" ]; then
		$GODOT --headless --path "$P" -s res://tools/make_emerald_map2d.gd -- tileset "$E" "$pair" 2>&1 | grep -E "^saved" || true
		cp "$P/tilesets/emerald_$pair.tres" "$ROOT/templates/pokebw2/tilesets/"
	fi
done
$GODOT --headless --path "$P" --import > /dev/null 2>&1 || true
for m in "${MAPS[@]}"; do
	$GODOT --headless --path "$P" -s res://tools/make_emerald_map2d.gd -- map "$E" "$m" 2>&1 | grep -E "^saved" || echo "failed $m"
done
$GODOT --headless --path "$P" -s res://tools/build_opening_maps.gd 2>&1 | grep -E "^saved|ERROR"
FILES=(inside_of_truck littleroot_town littleroot_town_brendans_house_1f littleroot_town_brendans_house_2f littleroot_town_professor_birchs_lab route_101 oldale_town oldale_town_mart oldale_town_pokemon_center_1f)
for f in "${FILES[@]}"; do
	cp "$P/maps/$f.tscn" "$ROOT/templates/pokebw2/maps/" 2>/dev/null || echo "missing $f"
done
sed -i 's|"res://maps/oldale_town_mart.tscn")|"res://maps/oldale_town_mart.tscn", "res://maps/test_map.tscn")|' "$ROOT/templates/pokebw2/maps/littleroot_town.tscn"
