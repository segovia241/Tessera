# Water look

A map's water moves: waves that travel shift the water's own pixels, light and shade them, and the
characters are reflected on it (`TWaterView`, `addons/tessera_runtime/effects/water/`). It is drawn
over the tiles, in whole game pixels and stepped in time (20 steps a second); the tile set is never
changed. Off (`tessera/effects/water = false` in the project settings) the map is drawn exactly as
before.

- **What each cell is** comes from its behavior, painted in the map editor's Collision tab
  (Behaviors):
  - `water`: water. Next to a cell that is not water (any of its eight sides) it is an edge without
    being marked; past the map's end counts as water.
  - `water_edge` (`TBehavior.WATER_EDGE`): water, surfed the same, drawn as an edge. For a cell whose
    tile has rocks, a bank or foam although water surrounds it.
  - `shore` (`TBehavior.SHORE`): land the water laps at (a beach), walked as normal ground, its water
    pixels drawn as an edge. No reflections on it.
  They go to a mask texture, one pixel per cell (`TWaterView.mask_image`: red drawn, green edge,
  blue water). A map with none gets no view.
- **Open water and edges**: on open water every pixel moves. On an edge only the pixels whose colour
  is like the water's do (`water_match` against `TWaterView.tile_color`, the most used colour of an
  open water tile), and a pixel never takes the colour of one that is not water: sand, banks, rocks
  and the tiles' own foam stay still and sharp.
- **Movement** (`water_surface.gdshader`): a height field of two noise layers that travel; each
  pixel takes the colour of the one up to 4 px away along the field's slope (the picture drawn so far
  is read through a `BackBufferCopy` of the map's rectangle), so the tiles' wave lines bend and roll
  with the waves, and the same slope lights the side of a wave that faces the light and shades the
  other. `wave_strength` 0 leaves the tiles still. When the water's colour cannot be read nothing is
  moved and only light is added.
- **Where it is drawn**: the view is a child of the last piece of the lowest drawn layer that has a
  tile on water (Ground), so the layers above (Cover: shore edges, piers, rocks), the characters and
  Over cover it. `TMapNeighbors` attaches it when it hands a map's layers to `TMapStream` (the main
  map with its characters, the maps beside it with light only; a neighbour's view is given the map
  when the player crosses into it); a map with no connections gets it in `TesseraMap.build`.
  `TMapStream.cut` marks each piece with its layer's name (`cut_of`).
- **Light**: thin bright lines where two noise layers cross, twinkles (a cross of 1, 3 or 5 px on a
  14 px grid) and a foam line a few pixels from land. Strengths and colours are the material's
  parameters (`TWaterView.surface_material`).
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
