# Emerald maps

The pokebw2 template brings Littleroot Town (`maps/littleroot_town.tscn`) and Petalburg City
(`maps/petalburg_city.tscn`) converted from pokeemerald with their own 16 by 16 tiles. Play them from
Tessera: **Demos > Emerald maps in 2D**.

## How a converted map is built

```
PetalburgCity        (TesseraMap)
├── Border           (Node2D)         the layout's border.bin repeated around, in tessera_decoration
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
  the Collision layer, copied block by block from `map.bin` (`tilesets/collision_2d.tres`: column =
  elevation 0 to 15, row 0 passable, row 1 blocked).
- **Behavior goes on the lower tile only**: tall grass, water, ledges, ice and counters become the
  Tessera behaviors; the rest stay normal. Each tile also keeps its `metatile` number.
- **The border** is drawn around the map but never counts for collision.
- **Characters** come from the map's `object_events` with their Emerald sprites (16 by 32, made into
  Tessera's 3 by 4 sheets in `assets/emerald/characters/`), their movement type and range. Characters
  that Emerald hides at the start (`FLAG_HIDE_*`) are left out.
- **Signs** (`bg_events` of type sign) are invisible characters you can talk to.
- **Warps** (`warp_events`) are `TesseraWarp` named `warp_N`: doors (`MB_ANIMATED_DOOR`,
  `MB_NON_ANIMATED_DOOR`) are taken by walking into them, the rest by stepping on them. Interiors are
  not converted yet, so they are places to arrive only.
- **Animated tiles** (flowers, water edges, waterfalls) play their Emerald frames.
- **Camera Zoom** is 2: about 20 by 11 tiles on screen, close to the GBA's 15 by 10.

Not converted yet: interiors, connections to the neighbouring routes, coord events (triggers) and
hidden items.

## Remaking them

The tiles and the manifest come from NoomEngine's conversion of the General and Petalburg tilesets
(`assets/emerald/tilesets/general_petalburg/`). In a project made from the template:

```
godot --headless -s res://tools/make_emerald_map2d.gd -- tileset <pokeemerald>
godot --headless -s res://tools/make_emerald_map2d.gd -- map <pokeemerald> PetalburgCity
```

Any map that uses the General and Petalburg tilesets works (LittlerootTown, OldaleTown,
PetalburgCity...). Tessera makes the copy it plays itself the same way, with two more arguments: the
folder that holds the assets and the folder to write to (`res://templates/pokebw2` and
`res://app/modules/pokebw2/demo`).
