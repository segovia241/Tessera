# Pokémon Centers, respawn points and losing

## Respawn points

A map can have a **respawn point**: a cell and the way the player faces (the map editor, Map
properties, Pokémon group: *Respawn point X / Y*, *Respawn facing*; -1 is none). It is where a
black-out brings the player when that map is the last heal place: the player's bed in the house
(`littleroot_town_brendans_house_2f`, (4, 2)), the cell in front of a Pokémon Center's counter
(`oldale_town_pokemon_center_1f`, (7, 4)).

The heal place (`TBw2HealPoint`, saved with the game) is set by:

- `setrespawn(MAP_X)`: that map's respawn point (the truck sets the house upstairs, as Emerald);
- `setrespawn`: the current map's respawn point, or where the player stands when it has none;
- `special(HealPlayerParty)` (the nurse): heals the party and sets the current map's respawn point.

## Losing a battle

Losing a wild battle, or any battle by default, blacks out: money lost, the party healed, and the
player wakes up at the heal place. An event that lets the player lose calls `battlecanlose` before
its battle: then the player stays where they were, the party is healed ("X lost the battle...") and
the script goes on (`trainerbattle_*` leave `VAR_RESULT` 0).

## Pokémon Centers

The nurse's script (`maps/oldale_town_pokemon_center_1f.pks`) is B2W2's: "Would you like to rest
your Pokémon?", then `dofieldeffect(FLDEFF_POKECENTER_HEAL)` / `waitfieldeffect(...)`:

- **HealMachine** (`TBw2HealMachine`, a node on the machine on the counter): a Poké Ball for each
  party Pokémon, one every 25 frames (Emerald's `PokeballGlowEffect`), then the healing jingle (B2W2's
  `ME_ASA`) while they flash.
- **HealMonitor** (`TBw2HealMonitor`, a node over the wall tiles, `cells` wide and high): while
  healing, the menu icons of the Pokémon being healed, animated; idle, Emerald's screen.

Put both nodes in any map (in the editor's scene) to make another Pokémon Center.

## Music

The template's music is B2W2's, rendered from pokebw2's sound data by
`tools/pokebw2/import_music.py` (NoomEngine's sequence player): `assets/audio/music` (the intro,
towns, the first route, the lab, Pokémon Centers) and `assets/audio/me` (healing, items, Pokémon
received). Maps set theirs in Map properties; scripts name them `MUS_X` / `ME_X`.

## Remaking the maps

`tools/pokebw2/rebuild_template_maps.sh <project made from the template>` converts the Emerald maps,
makes missing tilesets, wires them (`tools/pokebw2/build_opening_maps.gd`) and copies them back.
