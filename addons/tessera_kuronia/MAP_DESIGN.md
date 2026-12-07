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

### Mapping rules

The owner's rules for mapping correctly (2026-12-06), each with what went wrong in the trailer maps
before. A rule marked **(checked)** is tested by `check_maps.py` in the kit, or enforced while the
map is generated (`Map.obj` refuses the object); a map is finished only with `check_maps.py` at
`bad 0`, the walk test (`walk.sh`) without a FAIL, and its day and night pictures looked at.

1. **Layers and draw order.** Bottom to top:
   1. `Ground`: the base fill (grass, sand, water);
   2. `Ground2`, `Ground3`...: terrain over it (paths, sand on grass, the plaza's paving);
   3. `Shadow`: every shadow, over the ground and under everything else, so a shadow never darkens
      a character or an object standing in it;
   4. `Cover`, `Cover2`...: the parts of objects a character stands in front of (a trunk, a house's
      front wall, a lamp's foot), under the characters;
   5. `Over`, `Over2`...: the parts a character walks behind (crowns, roofs, lamp heads), over them.
   A group gets one more layer wherever things overlap, so a piece placed later never erases one
   placed before; a tile hidden under an opaque one is dropped. *Example: a player's head drawn over
   a house's eave, because the eave was on a layer under the characters.*
2. **Shadows are semi-transparent.** A shadow darkens the ground under it, never a flat grey
   patch. The source sheet (`LastTilesets.png`) lost its shadows' transparency: every shadow there is
   one opaque colour (palette index 4); the kit takes those pixels out of the tiles and draws them
   again, semi-transparent, from its shadow sheet (`shadows.py`). *Example: a pale blue-grey block
   along a house's front and side at night.*
3. **Every multi-tile object whole (checked).** Inside its map, never cut by a map's edge or the
   edge of a band of the generator, never on another prop or a tree. *Examples: the bottoms of a
   row of trees erased by a straight line where the meadow meets the town; a pink tree and a bush
   cut on the seam with the coast; a lamp post with no head at the top of the town; the log pile
   on the pink tree; crates on the baker's counter.*
4. **Collision on the base (checked in game).** An object blocks where it stands on the ground: a
   tree's trunk, a house's walls, a lamp's foot, a bench, a rock's base; what is only drawn above
   it (a roof's top, a crown, a lamp's head) is walked behind. Paths are always walkable; no
   invisible wall on open ground. *Example: the player standing inside a house's left wall and
   roof; empty forest cells that blocked.*
5. **Main paths at least 2 tiles wide (checked)** from the player's start to every door and
   connection.
6. **Doors, people and connections reachable (checked), nothing in front of a door (checked).**
   Every door's front cell and the cell before it stay free; every standing person or event can be
   talked to; every connection is reached on foot. *Example: a lamp post standing on a house's
   porch, in front of the door.*
7. **Props only where a real town or route would have them.** Lamps along streets, at a plaza's
   corners, at crossings and by doors, never among trees or in a row hugging a plaza (checked: a
   lamp's foot within 2 cells of a way and not among trees). A fountain in the middle of its plaza
   where the roads meet. Benches face a path or the fountain with open ground in front (checked).
   *Examples: lamps in the middle of a forest; a row of lamps along the plaza's side; a bench in
   the plaza facing nothing; a fountain pushed into a corner of the plaza.*
8. **Seamless ground across connections (checked).** Both maps show the same ground on the seam:
   the same grass, the path going on with the same tiles, the same width and on the same rows. A
   change of ground (dirt to sand, grass to snow) happens inside a map, away from the edge, with
   edge tiles. *Example: the town's orange dirt street meeting the coast's yellow sand path in a
   hard vertical line.*
9. **Tree groups overlap back to front.** Back trees first, front ones over them, each whole; the
   wood blocks only where a tree stands. *Example: a row of trees cut by a hard horizontal line, a
   dark grass block with a square edge.*
10. **Routes are long, wide and natural.** A route is several screens long in the travel direction
   (about 4-6 screens, 120+ tiles) and 2-3 screens wide in parts, so there is room to explore.
   - The path winds and changes width, forks, and opens side pockets (an item, a trainer) and
     small clearings. Never a straight corridor between tree walls.
   - Tree lines are irregular: groups of different sizes, gaps, lone trees. Tall grass in natural
     blobs; flowers, rocks and bushes in clusters, never spread evenly or on a grid.
   - The terrain varies: slopes or ledges, a stream or a pond, height changes where the art allows;
     every change of ground has its edge tiles.
   - One or two landmarks per route, built from existing art: a big old tree, a waterfall, a
     lookout over the sea, a ruined arch, a frozen lake, an oasis.
   - No man-made props in the wild without a reason: a sign at the entrance, a fence along a
     ledge, a bridge over a stream. No lamp posts on routes.
   - The checked rules still hold: a main way at least 2 tiles wide from end to end, every
     connection reachable, nothing cut at the edges.
   *Owner, 2026-12-06: routes must be long and wide, beautiful, eye-catching and very natural.*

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
- **Noon looks like the art as drawn.** The effects light the map; they do not repaint it. At noon
  in clear weather the colours stay those of the tiles (mean saturation within a few percent of the
  effects off, nothing clipping that the art does not clip). Mornings and afternoons are only gently
  warm, dusk warm but not orange, weathers change the mood without neon colours. Kuronia's values,
  in `effects/kuronia_screen_effects.tscn` (2026-12-06):

  | What | Value | Tessera's |
  |---|---|---|
  | saturation / contrast / brightness | 1.03 / 1.02 / 1.02 | 1.1 / 1.0 / 1.0 |
  | bloom strength / threshold | 0.45 / 0.84 | 1.2 / 0.66 |
  | vignette | 0.16 | 0.32 |
  | cloud shadows | 0.32 | 0.5 |
  | harsh sun lift / rays | 0.25 / 0.07 | 0.42 / 0.1 |
  | tint 7:00, 8:24, 10:05 | (0.98, 0.92, 0.89), (1, 0.97, 0.93), (1, 0.99, 0.97) | (1, 0.93, 0.89), white, white |
  | tint 12:00 | white | white |
  | tint 14:24, 16:48, 18:14 | (1, 0.99, 0.97), (1, 0.96, 0.91), (0.98, 0.88, 0.79) | white, white, (1, 0.93, 0.84) |
  | night, dawn 6:00, 19:26 | unchanged (the owner's darker night) | |
  | weather moods | own set: milder tints for sandstorm, rain, downpour, storm; snow bloom 0.7 (was 1.3), harsh sun bloom 0.6, saturation 0.92 | |

  The bloom was the main cause of the glare: it adds what passes the threshold channel by channel,
  so at 0.66 the red of a light path or a roof crossed it and the path turned orange. Measured on the
  four trailer maps against the effects off: noon went from +20 to +31 % mean saturation and 7 to
  56 % of pixels with a channel at 255, to +2 to +3 % and the art's own clipping.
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
| 2026-12-06 | "Recalibra los shaders por clima y por hora para que se vean bien... en el mapa a las 12:00 los colores están demasiado fuertes, daña la vista". | Rule "noon looks like the art as drawn"; Kuronia's own colour, bloom, clouds, day tints and weather moods. |
