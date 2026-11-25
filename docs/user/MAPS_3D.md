# 3D maps with GridMap (experimental)

A `TesseraMap3D` is a grid map drawn in 3D, like the overworld of the DS games: a 3D terrain made of
blocks, pixel-art characters that always face the camera, and a tilted camera that follows the player.
Movement, collisions, elevations and NPC movement are the same as on 2D maps, because both kinds of map
run the same grid world.

This is an early test. Doors, warps, talk sessions, networking and the save location do not work on 3D
maps yet.

## Building a map

1. Make a `TesseraMap3D` scene and add a `GridMap` child with a MeshLibrary. Set the GridMap cell size
   to 1 and turn off `cell_center_y`.
2. Paint the terrain tile by tile. One GridMap column (x, z) is one map cell:
   - **Ground** is the highest item in the column without collision shapes. An item as tall as the cell
     is floor: characters stand on its top. A shorter item, like a layer of tall grass, is something
     characters stand in.
   - Each level above `floor_height` (1 by default, the top of a block on level 0) raises the elevation
     by one. Like in the 2D maps, characters cannot walk between different elevations, so a block one
     level up is a cliff.
   - **Obstacles** are items with collision shapes. They block every cell their shapes cover (a 3 by 3
     house blocks 3 by 3 cells) and leave the ground under them as it was. Put them one level above the
     ground they stand on.
   - **Tags** go in square brackets in the item name: `Lake [water]`, `Stairs [ramp]`. A behavior name
     (`tall_grass`, `water`, `ice`, `ledge_down`...) gives the cell that behavior. `ramp` makes the cell
     a slope that joins its level with the level above; put it one level above the ground, next to the
     higher ground. An item named exactly like a behavior, without brackets, also works.
   - **Collision**: an optional second GridMap named `Collision` overrides the terrain, like the
     Collision layer of 2D maps. Any item in a column blocks the cell, and an item tagged `free` clears
     it (a porch in front of a door, for example). It is hidden while the game runs. The pokebw2
     template has a library for it, `tilesets/collision_3d.tres` (Blocked and Free).
   - Obstacles block the cells whose centers are inside their collision shapes.
   - **Ponds**: ground items tagged `pond` (`Pond [water pond]`) are covered by pond water, one mesh made
     by the map with a round shore, a dirt bank up to the ground, waves, foam and, in game, the
     reflection of the scene (`TPondWater3D`, `TWaterReflection3D`). The pond tiles are still painted one
     by one; the water follows them in the game and in the editor. The library's `tessera_pond` metadata
     gives the grass texture of the shore (`ground`), the shore `radius` and the `reflection` amount.
3. Add `TesseraActor3D` nodes over the cells where characters start. Use the same 3 by 4 character
   sheets as 2D maps. Mark one as `is_player`, and give the others a BW2 move code (see
   [NPCS.md](NPCS.md)).
4. The camera starts as the BW2 field camera (40° field of view, 53° tilt, 14.8 cells away). Change it
   on the map with `camera_fov`, `camera_pitch` and `camera_distance`.
5. `resolution` chooses how the map is drawn: `WINDOW` (the default) at the full window resolution
   with antialiasing, or `GAME` at the project's own resolution (640x360 in the template), scaled up
   unfiltered.
6. Characters are BW2 size: one pixel of their sheet is `sprite_texel` sixteenths of a cell (0.875).
   With `sprite_pixel_perfect` on, the field of view narrows a little so each sheet pixel covers a
   whole number of screen pixels; `sprite_scale` fixes that number instead of taking the closest one.

## Going from one map to another

Add a `TesseraWarp3D` node on the cell that leads out, like a character:

- `target_map` is the map scene it leads to and `target_warp` the name of the warp node the player
  comes in at there. A warp without a target map is only a place to arrive.
- `size` makes it cover more cells to the east and south, for a wide exit. The player comes in by the
  same column or row they went out by.
- `arrival_facing` is the way the player faces when coming in. They appear one cell that way from the
  warp, so walking back takes them out again.

When the player finishes a step on a warp, the map emits `warp_entered` and the game travels: the
screen fades to black, the scene changes and it fades back in (`TMapTravel`). Villa Raíz and Ruta 101
are joined this way, by the north exit of the town and the south exit of the route.

## From a 2D map to a 3D map

A map can be laid out in 2D, which is quick, and turned into 3D later without losing its events or how
it plays. `TMapConverter3D` takes a `TesseraMap` and gives a `TesseraMap3D`:

- Terrain: each cell's 2D tile picks its 3D tile through a rule file (`TTileRules3D`, JSON). A tile is
  named by a custom data layer of the 2D tileset (`data`, such as `metatile`) or by its atlas cell.
  `tiles` maps tile names to a `ground` key and optional `object`/`objects` placed `at` an offset,
  `behaviors` gives a ground for a 2D behavior (tall grass, water), `default` covers the rest and
  `cells` fixes single cells. Cells go at the level of their 2D elevation.
- Collision, elevation and behavior stay exactly as in 2D: where the 3D pieces would differ, the
  converter writes an item in the 3D "Collision" GridMap that sets the 2D values back (its tags:
  `free`, `elevation:N` and a behavior name). `mismatches` lists any cell that still differs; it is
  empty when the conversion worked.
- Events: characters keep every setting (`TesseraActor3D.SETTINGS`, the same as `TesseraActor`), the
  player stays the player, warps keep their targets, and UI layers, menus and the touch pad are
  copied. The map keeps its properties and seed.

From the command line: `godot --headless -s res://tools/maps/convert_2d_to_3d.gd -- <2D scene> <rules
json> <3D tile library> <3D scene>`. It fails when any cell differs.

2D and 3D maps can lead into each other: `TesseraWarp` (2D) and `TesseraWarp3D` (3D) both travel with
`TMapTravel`. A warp with `back` on returns to the map and warp the player came from, like the
dynamic warps of pokeemerald, and uses its own target when the player did not come from another map.

The pokebw2 template shows it with Littleroot Town: `maps/villa_raiz_2d.tscn` is the Emerald layout in
2D with the Emerald tiles (16 by 16, from `assets/emerald/tilesets/general_petalburg`), its characters,
signs, doors and the exit to Ruta 101; `maps/villa_raiz_from_2d.tscn` is the same map converted with
`tilesets/emerald_to_bw2.json`. Ruta 101's south exit leads back to whichever one the player came from.
`tools/demo/make_emerald_map2d.gd` builds the 2D tileset and map from pokeemerald.

## Tilesets, libraries and terrain

A tile library is not drawn by hand: it is built from a tileset, which is data.

- `TTileset3D` is the tileset: a folder of PNG textures, a folder of models and the list of tiles made
  from them (ground, ramps and objects, each with a `key`). It is written as a JSON file, so tiles are
  added by editing text. The fields are listed at the top of
  `addons/tessera_runtime/maps/t_tileset_3d.gd`.
- `TTileLibrary3D.build(tileset)` makes the `MeshLibrary`: one item per tile, 47 per tile with a
  `border` and 46 more per tile with `steps`. `TTileMesh3D` makes each piece's mesh. Tags in the tile
  name (`[water]`, `[ramp]`, `[pond]`...) stay in the item names, which is what the map reads.
- `TTerrain3D` is the terrain of a map before it becomes GridMap cells: `paint(cell, key, level)`,
  `fill`, `set_level`, `set_ramp`, `set_object`, `block` and `allow`, and then `apply(grid_map,
  collision_map)`, which chooses the piece of every cell from its neighbors. Map generators use it,
  and so will the editor brush.

The pieces are still ordinary GridMap items: a map painted by hand in the Godot editor works the same.

Tiles are drawn with `addons/tessera_runtime/maps/t_tile_3d.gdshader` (and its two-sided variant for
crossed sprites), the look of the DS: exact texels, no lighting, animated strips for water. Like BW2, all
faces are white: the shading is painted in the textures. Ground seen from below is not drawn, so the
water reflection only shows models and sky. Models use `t_model_3d.gdshader` (and its variants for
transparency and two sides), the DS material of NoomEngine: the model's vertex colors (its baked light),
the wrap mode of each texture from the .glb (repeat, mirror or clamp) and its transparency. Its `mapping` option
places the texture by the mesh UVs (in cells, 16 texels each), on the world floor (so a large ground
texture does not repeat on every cell) or on the world walls.

## The BW2 tiles of the pokebw2 template

The pokebw2 template has a tileset with BW2 resources, `tilesets/bw2_tiles3d.json`, and the library
built from it, `tilesets/bw2_tiles3d.res` (560 items):

- Ground: grass, tall grass, flowers, forest grass, mountain, dirt, sand, rock, several kinds of
  tiles, bridge and river. Each ground block has its wall and its cornice on the sides.
- Ground with edges: path, stone path, trail, tiles, lake and sea. Each has 47 items, one per edge
  piece, like the tiles of a 2D autotile set: the plain one and one per combination of edges and inner
  corners (`Path edge N E`, `Lake edge in SW`...). The library lists them in its metadata
  (`TTileLibrary3D.AUTOTILE`: for each tile, the 47 item ids in the order of `TAutotile47`), and
  `TTileLibrary3D.ITEMS` maps every tile key to its item id.
- Steps: grass, tall grass, flowers, forest grass and mountain also have 46 step pieces each, for
  ground one level above a neighbour, made like the low steps of BW2 in NoomEngine: the top ends 10 units
  before the edge, a grass lip drops 4 and a bank slopes down to the foot at the edge of the cell, with
  the outer corners cut and the inner corners closed in diagonal. Like edges, the piece follows which
  neighbours are lower (`TTileLibrary3D.STEPS` metadata, in `TAutotile47` order).
- Pond (sunk sand under the pond water), cliff wall (for the hidden levels of a tall cliff), stairs,
  tile stairs, and grass and path slopes.
- Objects: trees, pines, bush, flowers, fence, rocks, sign, boulder, house wall and door, and the BW2
  models: the Aspertia tree, three houses, two doors, signs, mailbox, bench, planter, street lamp and
  two rocks.

`TAutotile47` (`addons/tessera_runtime/maps/t_autotile_47.gd`) picks the piece of a cell from its eight
neighbours with the usual 47-piece blob rules.

## Littleroot Town and Route 101

`maps/villa_raiz.tscn` and `maps/ruta_101.tscn` are the first town and route of Pokémon Emerald remade
with the look of BW2, the same way NoomEngine makes them (its `build_mapa_villa_raiz.gd` and
`build_mapa_ruta_101.gd` are the reference). The layout comes from the pokeemerald layouts
(`data/layouts/LittlerootTown/map.bin` and `Route101/map.bin`, 20 × 20 blocks) cell by cell, with a
forest of 6 cells around it:

- Littleroot Town: grass and the Emerald flowers, each 2 × 2 tree as an Aspertia tree, the two
  blue roof houses and the lab (the brick house) with their doors on the Emerald door cells and a free
  porch in front, mailboxes and signs, and the three neighbours. Added for BW2: dirt roads, a pond, a
  flower garden, benches, lamps and rocks, and the forest on a step one level up, open to the north.
- Route 101: tall grass, trees, the sign and the two trainers where Emerald has them. The big ledge is
  real relief: everything north of it is one level up, reached by a grass slope on the east. The short
  ledge in the south is a blocked mountain hill, and the light grass clearings are ponds.

Differences with NoomEngine: steps of two levels or more use the one-level step with a cliff wall
under it (NoomEngine draws a lip and a straight wall); there are no messages on signs or
place name banner yet; the characters are the BW2 sheets of Nate, the lass, the hiker and the
youngster.

## Remaking the library and the maps

In a project made from the pokebw2 template:

1. `godot --headless -s res://tools/make_bw2_tiles3d.gd` builds `tilesets/bw2_tiles3d.res` and
   `tilesets/collision_3d.tres` from `tilesets/bw2_tiles3d.json`, `assets/bw2/tiles3d/` and
   `assets/bw2/campo/`. To add a tile, add it to the JSON and run this again.
2. `godot --headless -s res://tools/make_emerald_bw2_maps.gd -- characters <dir>` converts BW2 walking
   sheets (NoomEngine's `graphics/characters/bw2/`) to Tessera sheets in `assets/bw2/characters/`.
3. `godot --headless -s res://tools/make_emerald_bw2_maps.gd -- maps <pokeemerald>` builds the two
   maps from the pokeemerald layouts.

Both tools also take the folders to read from and write to, which is how Tessera makes the copy of
the demo it plays itself (`app/modules/pokebw2/demo/`), using the template's assets in place:

```
godot --headless --path . -s res://tools/demo/make_bw2_tiles3d.gd -- res://templates/pokebw2 res://app/modules/pokebw2/demo/tilesets
godot --headless --path . -s res://tools/demo/make_emerald_bw2_maps.gd -- maps <pokeemerald> res://templates/pokebw2 res://app/modules/pokebw2/demo
```

The tileset JSON names its texture and model folders relative to that root (`assets/bw2/tiles3d`), so
one JSON serves both. Inside Tessera, `templates/pokebw2/maps` and `templates/pokebw2/tilesets` carry a
`.gdignore` (their paths only work in a game project); the assets are imported by Tessera and used by
the demo copy. The `.gdignore` files are never copied into a game project.

Every map has a `UI` layer with a `TesseraTouchPad`, shown on touch screens, so it can be played on a
phone.

The textures, models and sheets come from NoomEngine's template. They are BW2 resources, so they belong
only to the pokebw2 module.
