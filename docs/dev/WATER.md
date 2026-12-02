# Water look

A map's water gets moving light and the characters' reflections over its tiles (`TWaterView`,
`addons/tessera_runtime/effects/water/`). The tiles are never moved, sampled nor replaced: the
effect is drawn over them, in whole game pixels and stepped in time (12 steps a second), so the
tile art and its own animation stay as they are. Off (`tessera/effects/water = false` in the
project settings) the map is drawn exactly as before.

- **Where the water is**: the cells whose behavior has `TBehavior.F_WATER` (`TMapGrid.is_water`),
  one pixel each in a mask texture (`TWaterView.mask_image`). A map with no water gets no view.
- **Where it is drawn**: the view is a child of the last piece of the lowest drawn layer that has a
  tile on water (Ground), so the layers above (Cover: shore edges, piers, rocks), the characters and
  Over cover it. `TMapNeighbors` attaches it when it hands a map's layers to `TMapStream` (the main
  map with its characters, the maps beside it with light only; a neighbour's view is given the map
  when the player crosses into it); a map with no connections gets it in `TesseraMap.build`.
  `TMapStream.cut` marks each piece with its layer's name (`cut_of`).
- **Light** (`water_surface.gdshader`): drifting light and shade bands (two scrolled layers of a
  64 px tileable noise made once in code), thin bright lines where two noise layers cross, twinkles
  (a cross of 1, 3 or 5 px on a 14 px grid) and a foam line a few pixels from the shore; all of it
  fades within 8 px of a cell that is not water. Strengths and colours are the material's parameters
  (`TWaterView.surface_material`).
- **Calm patches**: the tiles' own wave lines repeat the same on every cell, so drifting patches of
  the water's plain colour (`TWaterView.tile_color`: the most used colour of an open water tile,
  read once from the tile set) cover them in three steps of strength (`calm_strength`); the lines
  show in some places and fade in others. Nothing is drawn when the colour cannot be read.
- **Reflections** (`water_reflection.gdshader`): each character of the map with water up to two
  cells under it gets its own frame upside down under its feet (`TesseraActor.body_sprite`), shown
  only on water cells, tinted, fading away from the feet and rippling one pixel to each side. None
  while surfing. A character at a map's edge is not reflected on the next map's water.

Not B2W2's own water (3D, with its own textures): the maps here are Emerald's tiles, and this is
the nearest look on them. The app's map editor does not show it. Cost on a phone not measured.

Test: `tests/core/test_water_view.gd`. Pictures: TesseraTestKit `maps/water/shots.gd`.
