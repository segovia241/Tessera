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
3. Add `TesseraActor3D` nodes over the cells where characters start. Use the same 3 by 4 character
   sheets as 2D maps. Mark one as `is_player`, and give the others a BW2 move code (see
   [NPCS.md](NPCS.md)).
4. The camera starts as the BW2 field camera (40° field of view, 53° tilt, 14.8 cells away). Change it
   on the map with `camera_fov`, `camera_pitch` and `camera_distance`.

Tiles are drawn with `addons/tessera_runtime/maps/t_tile_3d.gdshader`, the look of the DS: exact texels,
no lighting (the faces are shaded by vertex color), animated strips for water. Its `mapping` option
places the texture by the mesh UVs (in cells, 16 texels each), on the world floor (so a large ground
texture does not repeat on every cell) or on the world walls.

## The BW2 tiles of the pokebw2 template

The pokebw2 template has a tile library with BW2 resources, `tilesets/bw2_tiles3d.res` (327 items),
and a sample map that uses it, `maps/bw2_tiles_lab.tscn`:

- Ground: grass, tall grass, flowers, forest grass, mountain, dirt, sand, rock, several kinds of
  tiles, bridge and river. Each ground block has its wall and its cornice on the sides.
- Ground with edges: path, stone path, trail, tiles, lake and sea. Each has 47 items, one per edge
  piece, like the tiles of a 2D autotile set: the plain one and one per combination of edges and inner
  corners (`Path edge N E`, `Lake edge in SW`...). Pick the piece that matches the neighbours; the
  sample map chooses them with the usual 47-piece blob rules.
- Cliff wall (for the hidden levels of a tall cliff) and two kinds of stairs.
- Objects: trees, pines, bush, flowers, fence, rocks, sign, boulder, house wall and door, and the BW2
  models of Aspertia City: three houses, two doors, signs, mailbox, bench, planter, street lamp and
  two rocks.

The textures and models come from NoomEngine's Teselia tileset (`assets/bw2/tiles3d/` and
`assets/bw2/campo/`). They are BW2 resources, so they belong only to the pokebw2 module.
`tools/demo/make_bw2_tiles3d.gd` builds the library and the sample map; run it in a project made from
the pokebw2 template to remake both.
