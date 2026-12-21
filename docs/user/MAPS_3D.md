# 3D maps

A `TesseraMap3D` is a map that plays like any other and is seen in 3D, the way Black 2 and White 2
show their field: the ground, the trees and the buildings are 3D models, and the characters are
their usual pixel sprites standing on them, facing the camera.

Everything that works on a map works on a 3D map, because it is the same map underneath: the
player, other characters, warps, scripts, saving, and the Pokémon that follow the player.

## What a 3D map scene holds

| Node | What it is |
|---|---|
| The root, `TesseraMap3D` | The map. Its `terrain` says, for every cell, how high the ground is, whether it blocks and its behavior (tall grass, water). |
| `Models` (a `Node3D`) | The 3D models. One unit is one cell; B2W2's models measure a cell as 16 units, so the node is scaled to 1/16. |
| `Environment` | The colour behind the models. |
| `Player`, other characters | The same nodes as on a 2D map, placed at 16 pixels a cell. |
| `Warps` | The same warp nodes as on a 2D map. |

The characters and warps are placed as on a 2D map: the cell (10, 20) is at pixel (160, 320). While
the game runs they are drawn on the 3D ground instead, at the height the terrain gives that cell,
and climb slopes and stairs smoothly.

## The camera and the size of the sprites

The root's "Camera 3D" group has B2W2's values as defaults: a field of view of 40 degrees, looking
down 53.2 degrees, 14.8 cells from the player. `sprite_texel` is the size of a character's pixel
(0.875 makes a 32-pixel character 28 units tall, as in B2W2). With `sprite_pixel_perfect` on, the
field of view is adjusted a little so that every pixel of a character is the same whole number of
screen pixels; `sprite_scale` forces that number.

`ds_materials` draws the models as the DS did: sharp texels, no lighting other than the one painted
in the models.

## The maps of Black 2 / White 2 in the Pokémon template

Four maps taken from the game come with the template: Aspertia City (`maps/aspertia_city.tscn`), its
gate (`maps/aspertia_gate.tscn`), Route 19 (`maps/route_19.tscn`) and Floccesy Town
(`maps/floccesy_town.tscn`). The city, the gate and the route are joined by their warps. Collisions,
heights, tall grass and water are the game's own.

## The same map painted with a GridMap

`maps/aspertia_city_pieces.tscn` is Aspertia City again, with the same terrain, player and warps, but
its `Models` node holds two `GridMap` nodes instead of the game's models: `Terrain`, painted with the
game's own ground and walls cut cell by cell (4,770 different pieces), and `Props`, with every house,
sign and lamp as one item. Both use the library `tilesets/bw2_pieces_aspertia_city.res`, so the map can
be repainted cell by cell in Godot's editor. Seen from the game's camera it differs from the model map
in under 1 % of the pixels (the order of see-through fences).

## In the 3D view

- Tall grass plays its step effect over the character's feet; the template's effect is Emerald's.
- A balloon over a character (talking to the Pokémon that follows) is shown.
- Wild encounters, talking, surfing and playing online work as on a 2D map. The maps taken from the
  game have no encounter table of their own yet, and their ponds are closed by the game's own
  collisions, so Surf cannot be started on them.

## Not done yet

- Water has no reflections, and footprints (effects that lie flat and turn) are not drawn.
- Other players' name tags are not drawn.
- The map editor does not show or edit a 3D map.
- Doors of buildings whose inside is not in the template lead nowhere.
