# Designing a Kuronia map

How the trailer maps (meadow, coast, town, crags) were designed, and the rules the owner has given
while reviewing them, so the next map starts where these ended. Each rule says why. New remarks of
the owner go in the feedback log at the end, with their date, and become rules here when they apply
to every map.

The maps are made with the scripts of TesseraTestKit, `trailer/maps/` (its README says how to run
them); the same rules hold for a map drawn by hand in the map editor.

## The rules

### Shapes

- **Nothing on a grid.** Edges of forests, sand, water and grass are irregular: bays and points,
  never a straight line or a rectangle. Paths bend and change width; trees and rocks come in
  clusters of different sizes, never in rows or evenly spaced. A map that looks laid out with a
  ruler reads as unfinished.
- **Diagonals, not staircases.** Where an edge turns at 45 degrees use the bevel tiles
  (`art/tiles/sand_bevels.png` for sand on grass), so the edge runs on instead of stepping in
  squares. The ground under an edge tile is the outer ground (grass under the sand's edge), or the
  inner one shows through as square corners.
- **No big empty areas in view.** At any place the camera can stand, the 640x360 screen must not
  show a large patch of plain ground. Fill it with something that has a reason to be there (next
  rule), not with scattered decoration.

### Layers and shadows

- **Shadows are see-through.** A shadow darkens the ground under it; it is never a flat grey
  patch. The source sheet (`LastTilesets.png`) lost its shadows' transparency: every shadow there is
  one opaque colour (palette index 4). The kit takes those pixels out of the tiles and draws them
  again, semi-transparent, from a shadow sheet of its own (`shadows.py`, `tiles.SHADOW_RGBA`).
- **Each thing on its layer**, bottom to top:
  1. `Ground`: the base fill (grass, sand, water);
  2. `Ground2`, `Ground3`: terrain over it (paths, sand on grass, the plaza's paving);
  3. `Shadow`: every shadow, over the ground and under everything else, so a shadow never darkens
     a character or an object standing in it;
  4. `Cover`, `Cover2`...: the parts of objects a character stands in front of (a tree's trunk, a
     house's front wall, a lamp's foot), drawn under the characters;
  5. `Over`, `Over2`...: the parts a character walks behind (tree tops, roofs, lamp heads), drawn
     over the characters.
  A group gets one more layer wherever things overlap, so a piece placed later never erases one
  placed before; a tile hidden under an opaque one is dropped.
- **Overlapping trees**: back trees first, front trees over them; each tree is whole.

### Whole objects, clear routes

- **Nothing is cut.** Every object (tree, house, lamp) is whole inside its map: an edge of the map,
  where another map or the border picture starts, never cuts one. A lamp with no head or the
  bottom half of a tree at a map's edge is a bug.
- **Nothing overlaps.** Props never stand on each other or on a tree; only trees overlap trees.
- **Seamless joins.** Across a connection the two maps show the same ground: the same grass, the
  path going on with the same tiles and the same width, no object cut by the line between them.
- **Doors stay free.** Nothing stands on a door, in front of it or on the path to it: lanterns and
  planters go beside the door's path, not on the porch.
- **Collisions follow the picture.** An object blocks where its base stands on the ground (a
  tree's trunk, a house's walls, a lamp's foot, a bench's legs); what is only drawn above it (a
  roof's top, a lamp's head, a crown) is walked behind. Paths are always walkable.
- **Routes.** Every entrance, door, person and connection is reached on foot from the player's
  start, by ways at least 2 tiles wide on the main paths (`check_maps.py`).
- **Lamps along ways, not in woods**: by the path, at a crossing or a door, never in a row
  hugging a plaza or among trees.
- **Benches face something** (the fountain, the view), with room in front of them.

### Every element has a reason

- **No decoration for its own sake.** Before placing a thing, say why it is there. Things that
  answer that question:
  - mushrooms, bushes and clover in the shade at the edge of a wood;
  - clover, grass tufts and pebbles beside a path, where feet do not wear them away;
  - flowers in a few patches of one kind in the sun, as they grow, not a mix sprinkled everywhere;
  - rocks below the cliff they fell from, bigger ones nearer to it;
  - stumps where somebody cuts wood, next to that person's logs.

  A flower bed in the middle of a field, a big rock nobody explains, stumps on a beach: take them
  out.
- **Props belong together.** A thing comes with the things it needs:
  - a shop counter with crates and a bin;
  - a woodcutter's house with its log pile and firewood;
  - a garden with a fence, its flowers and pumpkins;
  - a fisherman with a barrel and a crate at the foot of the pier, and boats moored beside it;
  - a dig at a cave mouth with crates, a barrel and a lantern.
- **Benches face what people look at** (the fountain), placed where someone would sit.
- **Lights where people would put them**: at the doors (a lantern by each door), at the plaza's
  corners, at crossings, at both ends of a pier, at a camp. Never a lamp in the middle of a field.
  Every lamp adds a light, so the night shows them.
- **Worn paths.** Paths go where people walk: from every door to the street, from the town to the
  route, to the pier, to the cave. A door with no path to it looks like nobody uses it.

### Maps are alive

- **People with routines.** Every map has residents, and each one has a reason to be there and
  something to do:
  - **standing:** the baker at her counter, the fisherman at the end of the pier;
  - **looking around:** the woodcutter, a trainer waiting by the tall grass;
  - **walking a route:** the janitor sweeping the street, a walker on the beach, the policeman's
    round;
  - **wandering:** children playing.

  Each says something that fits who they are. Their texts are keys of `i18n/kuronia.csv`
  (`KURONIA_NPC_<MAP>_<NAME>`), never written in the map.
- **By hour.** People come and go with the time. Who is out only by day is named `Day_...`, only at
  night `Night_...`. At night the town is in its houses (lit windows) and the policeman walks the
  main street. Somebody always on duty (the fisherman, a gentleman's walk) has no prefix.
- **Pokémon.** Companions with their trainer (the children's Lillipup), wild ones living their life
  (Pidove pecking on the plaza), wild ones in their place:
  - water Pokémon in the water, never on land;
  - grass Pokémon in the tall grass;
  - rock Pokémon among the rocks.
- **Animated details.** Fountain water, chimney smoke on lived-in houses (smoke from a house says
  someone is home, by day and by night), water surfaces. They are tile animations (below), so they
  cost nothing to place.
- **Details must read at night too.** The night darkens everything by the same amount, so a pale
  detail with dark shades on a light ground (smoke on grass) disappears. Give it light values: no
  dark shades, a white edge on top. Do not light it (the owner chose the chimney smoke without a
  light: `SMOKE_LIGHT` stays `None` in `town.py`).
- **Animated details stay attached to their source.** Smoke starts at the chimney's mouth in every
  frame (a small wisp there, the puffs close together), never as a puff floating above it.

### Look of the effects and the night

- **Step effects come from the tile itself.** The grass that covers the feet is the lower part of
  the same grass tile the player stands on, cut over the feet, plus a few blades that pop when
  stepped on. Ripples and footprints take the colours of the water and the sand of the tileset.
  Keep them subtle.
- **Kuronia's night is darker** than the template's: `effects/kuronia_screen_effects.tscn`, set by
  the module as `tessera/effects/scene`. Check every map at night: the lamps and windows must carry
  the picture.
- **Art 1:1, nothing invented.** Every tile is from Kuronia's sheets or drawn in PixelMath with a
  palette taken from them. Never a cave's inside or a volcano that the sheets do not have.

## The method

1. **Story first.** Write who lives here and what happens where, in a few lines: the families and
   their trades, where people meet, who passes through, which Pokémon live here and where. In the
   kit this is the map script's docstring.
2. **Layout.** Place the big things from the story: houses around the meeting place, the pier where
   the water is deep, the dig at the cave. Then the terrain with organic shapes: woods along the
   edges, water, sand, cliffs.
3. **Paths.** Join what the story joins: doors to the street, the street to the map's exits, worn
   where most people walk (wider, with junctions).
4. **Props.** Give each place its things (the props that belong together), and lights at doors,
   corners, crossings and ends.
5. **Life.** Residents with their routines and hours, Pokémon, animated details.
6. **Ground detail last**, only where it has a reason (shade, path sides, sunny patches).
7. **Day and night check** (the checklist below), then pictures for the owner.

## The tools

| Tool | What it does |
|---|---|
| `nature.py` | Organic shapes: `blob`, `lumpy`, `edge_band` (ragged borders), `path` (winding, varying width), `forest` (woods with ragged edges), `clusters` and `scatter` (groups, blue-noise spacing), `tidy` (no one-cell slivers), `emptiest` (the biggest empty patch, to find holes) |
| `decor.py` | `lived`: ground detail only where it has a reason (shade, path sides, flower patches); `near` (the cells within a reach of others) |
| `tiles.py` | `Map`: layers, objects with their blocked cells, `autotile` (with `bevels`), `npc` (a person or Pokémon with movement, hours and a message key), `render` (a preview) |
| `check_scenes.py` | The trailer scenes' cells: the player and the shots on walkable ground, wild Pokémon in grass or water, nobody on a person |
| `check_talk.gd` | Every character's message in Spanish and English; counts keys missing from the CSV |
| `tools/pokebw2/import_field_people.py` (repository) | People of pokebw2 as character sheets (fisherman, baker, janitor, children, policeman...) |
| `art/tiles/sand_bevels.png` | The 45 degree corners of sand on grass |
| `extra_tiles.py`, `animate_tiles.gd` | Animated tiles: the frames of a cell in a row of an extra sheet, played as a tile animation (fountain jet, `art/tiles/chimney_smoke.png`) |

## Before showing a map

- [ ] Every framing the camera can have, at full size, by day **and** at night. Not a reduced
      preview: an empty patch, a cut edge or a person on the water only shows at full size.
- [ ] No big empty area in any framing (`nature.emptiest`, then by eye).
- [ ] Nobody stands on water, on an object or half on a pier's edge; nobody walks into the player's
      start; walking areas stay on their ground (children on the sand, not at the waterline).
- [ ] Every element passes "why is it here?"; nothing in rows, nothing on a grid.
- [ ] Lights at doors, corners, crossings and ends, and they show at night.
- [ ] Day-only and night-only people come and go (`Day_`, `Night_`).
- [ ] Messages are CSV keys, shown translated (`check_talk.gd`, no missing keys).
- [ ] Wild Pokémon appear in their place (`check_scenes.py`).
- [ ] Animated tiles move (a sheet of frames of the fountain, the smoke).
- [ ] Before and after pictures side by side when the map is a new version of one shown before.

## Feedback log

Each remark of the owner, with its date, in their words where they were given.

| Date | Remark | What it changed |
|---|---|---|
| 2026-12-06 | The maps looked laid out on a grid. | Organic edges, bends, clusters, no rows (`nature.py`). |
| 2026-12-06 | Big empty areas in view. | Search for empty patches; fill with things that have a reason. |
| 2026-12-06 | Sand meeting grass in square steps. | 45 degree bevel tiles; grass under the sand's edge. |
| 2026-12-06 | Water Pokémon must be in the water. | Spawn checks by behaviour (`check_scenes.py`). |
| 2026-12-06 | "Vamos a usar los tiles originales (del tileset que estamos usando) y partiendo de esos hacer mejor efecto, o sea sólo deberías recortar un poco y poco más de efecto y ya bastaría". | Step effects cut from the grass tile itself, with a few blades. |
| 2026-12-06 | Darker night for Kuronia, only Kuronia. | `kuronia_screen_effects.tscn` and the `tessera/effects/scene` setting. |
| 2026-12-06 | "Lo veo muy vacío y poco vivo, los mapas deben ser vivos y no colocar elementos por colocar, cada elemento debe tener lógica". | A story per map, residents with routines by hour, props that belong together, lights where people put them, worn paths; decoration without a reason removed. |
| 2026-12-06 | Chimney smoke yes; no mailboxes; the neighbours' texts into the game's CSV; the night stays as it is. | Smoke on lived-in houses; messages as `KURONIA_NPC_*` keys. |
| 2026-12-06 | "Ya estás mejorando, documenta cómo hacer mapas así de buenos". | This page. |
| 2026-12-06 | Smoke on the 4 houses and the chimney piece OK; smoke "más visible de noche". | Lighter smoke (no dark shades, a white edge); rule "details must read at night too". |
| 2026-12-06 | No light on the smoke; lighter smoke only. The puff looked detached from the chimney. | `SMOKE_LIGHT = None`; a wisp at the chimney's mouth in every frame and puffs closer together. |
| 2026-12-06 | Shadows drawn as an opaque grey (under a house's front, along its wall) must be real shadows, see-through. | Shadows taken out of the tiles and drawn on a `Shadow` layer, semi-transparent (`shadows.py`); rule "shadows are see-through". |
| 2026-12-06 | Check that ground, details, objects, what the player walks behind and shadows are each on a sensible layer, in the right order. | The layer scheme above; layers grow instead of overwriting; hidden tiles dropped. |
| 2026-12-06 | Trees and big objects broken (cut pieces, wrong overlaps); a seam where two maps join with different ground and a tree cut on it; a lamp with no head; trees cut by a straight line at a map's edge. | Objects only whole inside the map, never on each other (`Map.obj` refuses); joins checked by `check_maps.py`. |
| 2026-12-06 | Collisions that make no sense; props with no reason (the fountain, a bench facing nothing, lamps in a row by the plaza and in the woods, a lamp in front of a porch, the log pile on a tree); hard to get around. | Rules "collisions follow the picture", "doors stay free", "lamps along ways", "benches face something", "routes" (2 tiles wide). |
