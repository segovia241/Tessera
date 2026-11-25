# 3D maps with GridMap (experimental)

A `TesseraMap3D` is a grid map drawn in 3D, like the overworld of the DS games: a 3D terrain made of
blocks, pixel-art characters that always face the camera, and a tilted camera that follows the player.
Movement, collisions, elevations and NPC movement are the same as on 2D maps, because both kinds of map
run the same grid world.

This is an early test. Doors, warps, talk sessions, networking and the save location do not work on 3D
maps yet.

## Building a map

1. Make a `TesseraMap3D` scene and add a `GridMap` child with a MeshLibrary.
2. Paint the terrain. One GridMap column (x, z) is one map cell, and the highest item in the column
   decides the cell:
   - An item as tall as the cell (a ground block) is floor: characters stand on its top.
   - A shorter item, like tall grass or flowers, is something characters stand in.
   - Each level above `floor_height` (1 by default, the top of a block on level 0) raises the
     elevation by one. Like in the 2D maps, characters cannot walk between different elevations, so a
     block one level up is a cliff.
   - Items with collision shapes in the MeshLibrary block every cell the shapes cover, so a 3 by 3 house
     blocks 3 by 3 cells.
   - An item named after a behavior gives its cell that behavior: `tall_grass`, `water`, `ice`,
     `ledge_down`...
3. Add `TesseraActor3D` nodes over the cells where characters start. Use the same 3 by 4 character
   sheets as 2D maps. Mark one as `is_player`, and give the others a BW2 move code (see
   [NPCS.md](NPCS.md)).
4. Adjust the camera on the map: `camera_fov`, `camera_pitch` and `camera_distance`.

## The sample map

The pokebw2 template has a sample map, `maps/gridmap_lab.tscn`, with its block library,
`tilesets/bw2_blocks.tres` (grass, path, flowers, water, raised ground, tall grass, a tree and a house).
`tools/demo/make_gridmap_lab.gd` generates both files and can be run again to remake them.
