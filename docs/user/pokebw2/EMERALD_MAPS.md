# Emerald maps

The pokebw2 template brings Littleroot Town (`maps/littleroot_town.tscn`), Petalburg City
(`maps/petalburg_city.tscn`) and the two routes that join it, Route 102 to the east
(`maps/route_102.tscn`) and Route 104 to the west (`maps/route_104.tscn`), converted from pokeemerald
with their own 16 by 16 tiles. The town and the routes are connected: you walk from one to the other
without a fade (see "Connected maps" in `MAPS_AND_COLLISION.md`). Play them from Tessera:
**Demos > Emerald maps in 2D**.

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
- **Characters** come from the map's `object_events` with their movement type and range, drawn with the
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

## The Black 2 / White 2 characters

`assets/bw2/characters/` has the characters in Tessera's sheet layout (`CHARACTER_SHEETS.md`), 32x32
frames: Nate and Rosa with walking and running rows, and Bianca, the two clerks, the Hiker, the Lass,
the Nurse, the rival, the Scientist and the Youngster walking, plus the Poké Ball. They are made from
NoomEngine's BW2 overworld sheets (whose rows go up, down, left, right) by
`tools/make_bw2_characters.gd -- <NoomEngine graphics/characters folder>`.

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
`res://app/modules/pokebw2/demo`).

In Petalburg City the door of the house beside the big west pond leads to the test map
(`docs/user/TEST_MAP.md`), and every Emerald map lists the test map in its shared maps. Converting the
maps again drops both: run `tools/maps/make_test_map.gd` afterwards in Tessera to put them back.
