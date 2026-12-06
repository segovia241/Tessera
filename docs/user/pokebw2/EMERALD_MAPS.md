# Emerald maps

The pokebw2 template brings Littleroot Town (`maps/littleroot_town.tscn`), Petalburg City
(`maps/petalburg_city.tscn`) and the two routes that join it, Route 102 to the east
(`maps/route_102.tscn`) and Route 104 to the west (`maps/route_104.tscn`), converted from pokeemerald
with their own 16 by 16 tiles. The town and the routes are connected: you walk from one to the other
without a fade (see "Connected maps" in `MAPS_AND_COLLISION.md`). They are maps of every project
made from the Pokémon template.

## How a converted map is built

```
PetalburgCity        (TesseraMap)
├── Border           (Sprite2D)       the layout's 2x2 border.bin blocks, one texture repeated around
├── Ground           (TileMapLayer)   the lower half of each metatile
├── Cover            (TileMapLayer)   the upper half of COVERED metatiles, under the characters
├── Over             (TileMapLayer)   the upper half of NORMAL and SPLIT metatiles, Z Index 1, over them
├── Collision        (TileMapLayer)   collision and elevation of every block of map.bin
├── Player, characters and signs (TesseraPlayer, TesseraActor)
├── warp_0 ... warp_N (TesseraWarp)
└── UI               (CanvasLayer with the TouchPad)
```

This follows how NoomEngine converts Emerald maps:

- **Collision and elevation belong to the map block, not to the metatile**, as in Emerald. They go in
  the Collision layer, copied block by block from `map.bin` with the base template's
  `tilesets/collision_tiles.tres` (column = elevation 0 to 15, row 0 passable, row 1 blocked).
- **Behavior goes on the lower tile only**: tall grass, water, ledges, ice and counters become the
  Tessera behaviors; the rest stay normal. Each tile also keeps its `metatile` number.
- **The border** is drawn around the map but never counts for collision. It is one repeating texture,
  not tiles, so it costs nothing to draw; Camera Margin 12 lets the camera show it.
- **Connections** to other converted maps (`MAPS` in the tool) become `TMapConnection`s with Emerald's
  side and offset.
- **Characters** come from the map's `object_events` with their movement type and range (a trainer
  that looks around in three directions, `FACE_DOWN_LEFT_AND_RIGHT`, keeps all three), drawn with the
  Black 2 / White 2 characters closest to them (`SHEETS` in the tool: boys as the Youngster, girls and
  women as the Lass, men as the Hiker, the player as Nate...). Characters that Emerald hides at the
  start (`FLAG_HIDE_*`) are left out.
- **Signs** (`bg_events` of type sign) are invisible characters you can talk to.
- **Warps** (`warp_events`) are `TesseraWarp` named `warp_N`: doors (`MB_ANIMATED_DOOR`,
  `MB_NON_ANIMATED_DOOR`) are taken by walking into them, the rest by stepping on them. Interiors are
  not converted yet, so they are places to arrive only.
- **Animated tiles** (flowers, water edges, waterfalls) play their Emerald frames.
- **Camera Zoom** is 2: about 20 by 11 tiles on screen, close to the GBA's 15 by 10.

Not converted yet: interiors, coord events (triggers) and hidden items. Connections to maps that are
not converted are left out.

## Petalburg Woods (test map)

`maps/petalburg_woods.tscn` is Emerald's first forest, the map to try wild Pokémon and trainers (the
truck's guide takes you there, see `OPENING.md`). Its doors lead to Route 104's forest doors and back.

- **Wild Pokémon**: Emerald's own table (`assets/encounters/petalburg_woods.tres`, from
  `src/data/wild_encounters.json`): Poochyena, Wurmple, Shroomish, Silcoon, Cascoon, Taillow and
  Slakoth, levels 5 and 6, in the same 12 slots.
- **Trainers**: pokeemerald's (`trainer_parties.h`, `trainers.h`, the map's `scripts.inc`), on their
  cells and with their look-around directions:

  | Trainer | Team | Sight | B2W2 class used |
  |---|---|---|---|
  | Bug Catcher Lyle (7, 32) | Wurmple ×4, level 3 | 3 | Youngster |
  | Bug Catcher James (4, 14) | Nincada ×2, level 6 | 3 | Youngster |

  B2W2 has no Bug Catcher, so their battle sprite and music are the Youngster's. Emerald's Team Aqua
  Grunt (a story event with the Devon researcher) is left out for now. Names, intros and defeat lines
  are keys of `pokebw2.csv` (`WOODS_*`).
- **Items**: Emerald's four item balls (Great Ball, X Attack, Ether, Paralyze Heal) and four hidden
  items (Potion, two Tiny Mushrooms, Poké Ball), each with Emerald's flag (`WOODS_ITEMS` in the
  builder). The Great Ball and the X Attack are behind the cuttable trees. In a multiplayer session
  each player takes its own: the flags are in each save.
- **Signs**: the two Trainer Tips, Emerald's text (`WOODS_SIGN_EXPERIENCE`, `WOODS_SIGN_PP`).
- **Music**: B2W2's forest (`d_01`, Pinwheel Forest's inner part).
- **Cuttable trees**: Emerald's sprite (`assets/emerald/objects/cuttable_tree.png`, made by
  `tools/pokebw2/import_emerald_objects.py`); they block the way, there is no Cut yet.
- **Species art**: the template ships the art of the species this map uses, not all 649 (the file
  count slows projects down):
  - battle (animated front, back and shiny, `assets/bw2/pokemon/animated/<id>/`) of Poochyena,
    Wurmple, Shroomish, Silcoon, Cascoon, Taillow, Slakoth, Nincada and the test team (Snivy,
    Tepig, Oshawott), from Showdown's gen5ani sets in `../nextsprites`:
    `python3 tools/pokebw2/import_nextsprites.py templates/pokebw2/assets/bw2/pokemon/animated <id>...`;
  - overworld sheets of the eight woods species (`assets/pokemon/overworld/<id>/normal.png`,
    `shiny.png`, what a following Pokémon walks with), from La Base de Sky's Following Pokémon EX:
    `python3 tools/pokebw2/import_followers_ex.py "<La Base de Sky>/Graphics/Characters" --out templates/pokebw2/assets/pokemon/overworld --only <id>...`;
  - menu icons and footprints of the eight, from pokebw2:
    `python3 -I tools/pokebw2/import_species_extras.py ../pokebw2 ../NoomEngine --only <id>...`.

  A species added to the map's table or teams needs the same three commands.
- Not wired: the other characters' lines.

Remade with the converter and the opening's builder (`tools/pokebw2/build_opening_maps.gd -- woods`
wires only the guide, the woods and Route 104's doors on maps built before).

## The Black 2 / White 2 characters

`assets/bw2/characters/` has the characters in Tessera's sheet layout (`CHARACTER_SHEETS.md`), 32x32
frames: Nate and Rosa with walking and running rows, and Bianca, the two clerks, the Hiker, the Lass,
the Nurse, the rival, the Scientist and the Youngster walking, plus the Poké Ball. They are made from
NoomEngine's BW2 overworld sheets (whose rows go up, down, left, right) by
`tools/make_bw2_characters.gd -- <NoomEngine graphics/characters folder>`.

Any other person of the game (the Fisherman, the Baker, the Janitor, the preschoolers, the
Policeman...) comes straight from pokebw2 with
`python3 tools/pokebw2/import_field_people.py <out folder> <name> ... [--pokebw2 PATH]`: it reads
`res/field/actors/<name>/sprite.png` (a row of 7 frames: up stand and step, down stand and step, left
stand and two steps) and writes the sheet, the other step and the right side mirrored as the game's
sprite controller draws them. The names are the folders of `res/field/actors` (pokebw2's
`generated/obj_codes.txt` lists them); people with more frames (a parasol, a swimmer) are skipped.
Made from the same sprites, its Youngster and Lass are the same, pixel for pixel, as the ones above.

## Remaking them

The tiles and the manifests come from NoomEngine's conversion of the General tileset with Petalburg's
(the towns and Route 102) and with Rustboro's (Route 104): `assets/emerald/tilesets/general_petalburg/`
and `general_rustboro/`. In a project made from the template:

```
godot --headless -s res://tools/make_emerald_map2d.gd -- tileset <pokeemerald> general_petalburg
godot --headless -s res://tools/make_emerald_map2d.gd -- tileset <pokeemerald> general_rustboro
godot --headless -s res://tools/make_emerald_map2d.gd -- map <pokeemerald> PetalburgCity
godot --headless -s res://tools/make_emerald_map2d.gd -- map <pokeemerald> Route102
```

Any map that uses the General and Petalburg tilesets works (LittlerootTown, OldaleTown,
PetalburgCity...). Tessera makes the copy it plays itself the same way, with two more arguments: the
folder that holds the assets and the folder to write to (`res://templates/pokebw2` and
`res://tests/fixtures/pokebw2_maps`).

Doors of houses that were not converted (as in Petalburg City) lead nowhere: they are arrival points only.

**Granite Cave 1F** (`granite_cave_1f.tscn`, the General and Cave tilesets, `general_cave`) is a
cave to try what underground maps do: its kind is Underground, so the screen effects give it the
caves' darker tint instead of the hour's, and no cloud shadows. Its exits lead to maps that were not converted; reach it with
the debug menu's Go to map.
