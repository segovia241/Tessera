# Water and lava look

A map's water is not drawn by its tiles: `TWaterView` (`addons/tessera_runtime/effects/water/`)
covers every water cell with a surface made in a shader (a deep blue with lighter patches that drift
and white foam that travels over all of it) and reflects the characters on it. The water tiles under
it only say where the water is and, at the edges, which pixels are water. Whole game pixels, stepped
in time (20 steps a second). Off (`tessera/effects/water = false` in the project settings) the map
is drawn with its tiles as before.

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
- **Open water and edges**: an open water cell is covered whole. On an edge only the pixels of the
  tile whose colour is like the tiles' water are replaced (`water_match` against
  `TWaterView.tile_color`, the most used colour of an open water tile, or any of that tile's own
  colours, `TWaterView.tile_colors`, at most `MAX_TILE_COLORS`: a tile's waves and glints are
  water too, and before 2026-12-06 they stayed drawn and darkened on every edge cell, a grid of marks
  and straight-sided patches around piers and rocks; the picture drawn so far is
  read through a `BackBufferCopy` of the whole screen, taken only while the map is in view,
  `TWaterView.in_view`; a copy of the map's rectangle alone left parts of the screen out on maps
  larger than it, and the edges there read black: dark squares around piers and banks), keeping how dark the tile is there (a
  bank's shadow; not for the open tile's own colours, which are its waves, not a shadow): sand,
  banks, rocks and piers stay as their tiles draw them.
- **Which layer it is drawn over** (`TWaterView.top_layer`): the lowest layer with a tile on the
  water, or a later one whose tiles on the water's edges draw water as well (a beach laid over the
  water on its own layer, a rock whose foot is water), up to the first layer with a tile on open
  water (that stays above the surface). Before, the water such a layer drew stayed the tiles' own
  over the surface: light squares along beaches. The map editor's view still uses the lowest layer. When the tiles' colour
  cannot be read, edges fade toward the land instead.
- **The surface** (`water_surface.gdshader`): `deep_color` with patches of `mid_color` and
  `high_color` (a warped noise field that drifts); foam (`foam_color`) as the contour lines and the
  peaks of another warped field that travels, on part of the water only (`foam_amount`, a slow third
  field says where), sized by `foam_scale`; faint lighter traces where there is no foam; a foam line
  that laps at the land (`shore_foam`) and twinkles. On an edge the line follows the land as its
  tiles draw it (the nearest pixel that is not water, up to `SHORE_REACH` pixels, read from the
  picture); before it followed the cells' straight sides, straight lines along piers. All of it parameters of
  `TWaterView.surface_material`.
- **Surfing shadow**: a character on the water (`TActor.swimming`, or riding) gets a dark oval on
  the water under what it rides (`TWaterView.surf_shadow_of`; the character's own shadow is hidden
  while it surfs), as wide as its shadow on land (`TWaterView.surf_shadow_scale`, 1.0: pokebw2 keeps
  the actor's own 16x16 shadow under the surfing Pokémon, `fldeff_shadow.c`, never hidden for Surf). It
  was 2.4 times that (a 33x20 oval under a 32-pixel character, wider than the mount); now 14x8, mostly
  under the mount.
- **Foam lines** keep one thickness (`foam_width`, the distance to the field's contour divided by
  its slope) and thin out where the foam ends instead of breaking.
- **Lava** (`lava_surface.gdshader`): the same play with the behaviors `lava` (`TBehavior.LAVA`,
  flag `F_LAVA`; it sets no rule, block it with the collision) and `lava_edge`: a second view
  (`TLavaView`, `TWaterView.liquid = F_LAVA`) covers the lava cells with molten rock that creeps: a
  warped noise field cut in steps from `crust_color` through `deep_color` and `mid_color` to
  `hot_color` and `glow_color` where a second field says it is hottest, a bright rim by the rock and
  specks; `lava_scale`, `crust_amount`, `glow_strength`, `speed`. Edges as the water's, against the
  lava tiles' own colour. No reflections. The template has no lava map: it was looked at with Route
  104's water turned to lava by the capture script (`shots.gd ... lava`).
- **Reflections** (`water_reflection.gdshader`): each character of the map with water up to two
  cells under it gets its own frame upside down under its feet (`TesseraActor.body_sprite`), shown
  only on water cells, tinted, fading away from the feet and rippling one pixel to each side. None
  while surfing. A character at a map's edge is not reflected on the next map's water.

Not B2W2's own water (3D, with its own textures): the maps here are Emerald's tiles, and this is
the nearest look on them. Cost on a phone not measured.

**In the app's map editor** the water and the lava are drawn the same way (`TMapLiquidView`,
`app/map_editor/`): the cells are read as the game reads them (`TMapLiquidView.grid_of`: the tiles'
`behavior` custom data, then the Behavior layer), the same mask and the same shaders cover the map
right after the layer with the liquid's tiles, and `TMapView` draws the layers above, the events and
the cursor after it (`TMapView.Pass`). The shaders' `world_origin` and `world_scale` (0 and 1 in the
game) are the view's offset and zoom, so a map pixel is the shader's pixel at any zoom. It is built
again when the map is opened or painted (a behavior painted in the Collision tab shows at once) and
when a layer is shown or hidden; a liquid whose layer is hidden is not drawn. The toolbar's water
button ("Water and lava as in the game", `TEditorScreen.liquids_toggle`) turns it off: the tiles as
they are. No reflections or surfing shadow in the editor (no characters move there).

Tests: `tests/core/test_water_view.gd`, `tests/app/test_editor_liquids.gd` (the editor's). Pictures: TesseraTestKit
`maps/water/shots.gd`.

## Changing it

Everything that decides the look is a `uniform` at the top of a shader in
`addons/tessera_runtime/effects/water/`, with its default there. Change the default to change every
map; nothing else has to be touched. After a change, copy the file into the game project (a project
is a copy of the addon) and look at it there.

### Water (`water_surface.gdshader`)

| Parameter | Now | What it does |
|---|---|---|
| `deep_color`, `mid_color`, `high_color` | blues | The water's base and its two lighter patches. |
| `foam_color` | white | The foam, the shore's foam and the twinkles. |
| `foam_amount` | 0.2 | How much of the water has foam (0 none, 1 everywhere). |
| `foam_scale` | 170 | Size of the foam's shapes in pixels: larger is calmer, smaller is busier. |
| `foam_width` | 0.75 | Thickness of the foam's lines in pixels (2026-12-06: from 1.3, thinner; filled blots only where the lines are at their thickest). |
| `shore_foam` | 0.6 | The foam line that laps at land (0 none). |
| `sparkle_strength` | 0.35 | The twinkles (0 none). |
| `speed` | 0.5 | How fast everything moves. |
| `fps` | 20 | Steps a second: lower looks more like hand animation. |
| `water_match` | 0.955 | On edges, how alike a tile's pixel must be to the tiles' water to be replaced. Lower it when an edge tile keeps tile water showing; raise it when land gets covered. |

How much lighter patch there is: the two `step(0.5, patch_field)` / `step(0.68, patch_field)` lines
(lower numbers, more patch). Where filled blots of foam appear: `step(0.8, field)`, only where the foam is at its thickest. The foam's own
drift is in `foam_field` (the `t * ...` terms are its direction and pace).

### Lava (`lava_surface.gdshader`)

| Parameter | Now | What it does |
|---|---|---|
| `crust_color`, `deep_color`, `mid_color`, `hot_color`, `glow_color` | dark red to yellow | The lava's colours from coolest to hottest. |
| `crust_amount` | 0.3 | How much is dark crust. |
| `glow_strength` | 0.8 | How yellow the hottest parts get. |
| `lava_scale` | 64 | Size of its shapes in pixels. |
| `steps` | 14 | Shades between crust and glow: fewer shows bands, more is smoother. |
| `speed`, `fps` | 0.35, 12 | Pace and steps a second. |
| `liquid_match` | 0.955 | As `water_match`, against the lava tiles' colour. |

### Reflections and the surfing shadow

`water_reflection.gdshader`: `tint` (colour and how much of it), `strength` (how visible), `ripple`
(pixels it sways). How far down a reflection reaches: `TWaterView.REFLECTION_CELLS`. The surfing
shadow's colour: `TWaterView.SURF_SHADOW_COLOR`; its size, the `2.4` in `TWaterView._shade`.
The surfing shadow is only for characters with their `shadow` on (a wild Pokémon in the water has it
off: `TBw2WildActor` draws its own waterline). Each is a node of the view kept per character; when a character leaves the map or is freed (a wild
Pokémon that goes away) its copies are freed too (`TWaterView._drop_unseen`).

### One map different from the rest

Each view has its own material, so a map's script can change its water after the map is ready:

```gdscript
var water: TWaterView = TWaterView.of(scene_file_path)
if water != null:
	water.surface_material.set_shader_parameter(&"deep_color", Color(0.1, 0.45, 0.4))
	water.surface_material.set_shader_parameter(&"foam_amount", 0.1)
```

(`TWaterView.of` finds the water of a map with connections; the lava's view is the node
`TLavaView` beside it.)

### Where the water is

Paint behaviors in the map editor's Collision tab: `water`, `water_edge`, `shore`, `lava`,
`lava_edge` (above). The rules are `TWaterView.is_drawn` and `is_edge`. To turn all of it off:
`tessera/effects/water = false` in the project settings.

### Another liquid (a swamp, poison)

Follow the lava: a flag and two behaviors in `TBehavior` (`F_LAVA`, `LAVA`, `LAVA_EDGE`), their
label and colour in `TDataTiles`, a shader beside the others (copy `lava_surface.gdshader`: keep its
`mask`, `screen`, `cells`, `tile` and `liquid_color` and the part before the colours), and in
`TWaterView` a node name, the shader in `_build` and one more `_attach_liquid` call in `attach`.

### The noise

Both surfaces take their shapes from one texture made in code (`TWaterView.noise_texture`: 128 px,
tileable, three sizes of value noise per channel). Its `weights` say how much fine detail the shapes
have (more weight on the first, smoother shapes); changing it changes water and lava at once.

### Looking at a change

TesseraTestKit `maps/water/shots.gd`, in the test game, in a window:
`godot --fixed-fps 60 --path <test game> --resolution 1280x720 -s shots.gd -- <out> res://maps/route_104.tscn 30`
saves four pictures from a pier (30 frames apart) and two surfing; a fourth argument `lava` turns
that map's water into lava for the pictures. Then `tests/run.sh test_water_view`.
