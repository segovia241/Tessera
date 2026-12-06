# Terraced mountains in Kuronia

How the snowy summit map (`maps/snow_summit.tscn`) was made, so another mountain can be made the same
way, by hand in the map editor or with the script. The art is in `Kuronia Resources/tilesets/`; the
scripts are in TesseraTestKit, `maps/snow/`.

For the rules every Kuronia map follows (organic shapes, a reason for every element, maps alive),
see [MAP_DESIGN.md](MAP_DESIGN.md).

## The pieces

One block of the tile sheet does all the rock: a **plateau** of 3 by 3 tiles (16 px each) with snow
on top and rock around it, and its 2 by 2 block of inner corners. In `snow_summit.png` the plateau
is at tile (0, 3) and the inner corners at (3, 3).

| Piece | Tile | Used where |
|---|---|---|
| Top-left, top, top-right | (0, 3) (1, 3) (2, 3) | The far end of a level, under the sky |
| Left, right | (0, 4) (2, 4) | A side face: the ground is lower to that side |
| Bottom-left, bottom, bottom-right | (0, 5) (1, 5) (2, 5) | A front face: the ground is lower below |
| Inner corners | (3, 3) (4, 3) | Only the cell diagonally below is lower |
| Stairs, 3 by 3 | (5, 3) to (7, 5) | Across the path, on the rows of two front faces |

A tile draws its rock **inside the higher cell**, along the side where the ground drops. The part
of the tile outside the rock is transparent, so the lower ground shows through.

## The layers

| Layer | What goes on it |
|---|---|
| Ground | Plain snow everywhere; the sky picture where there is no mountain |
| Cover | The plateau pieces, one per cell that has lower ground next to it |
| Over | The mist, drawn over the map and the characters |
| Collision | Walkable on the path, blocked everywhere else |

## The rule

Give every cell a level (0 on the path, one more for each step down the mountain). Then, for each
cell, look at its neighbours:

1. Lower to the west and below: bottom-left corner. Lower to the east and below: bottom-right.
2. Lower to the west only: left. To the east only: right. Below only: bottom.
3. None of those, but the cell diagonally below is lower: the inner corner on that side.
4. No lower neighbour: nothing on Cover; the snow of Ground shows.

That is all the drawing there is. What makes the mountain look right is how the levels are laid out.

## Laying out the levels

- **One level per cell outward.** Next to the path every cell is one level lower than the one
  before it, so each cell gets a side face and the side of the mountain reads as parallel strips of
  rock and snow.
- **Each edge zigzags.** An edge runs straight down the map and, at its own row, turns toward the
  path as a front face and goes on down two cells closer to it. Each edge turns two rows lower than
  the one inside it, so the turns step down and outward instead of lining up.
- **The path is three clear cells.** The high ground of the path is five cells wide: the rock is
  drawn inside the two outer ones, which leaves three of snow to walk on.
- **The stairs replace two front faces.** The first two edges are the summit's own, and their front
  faces cross the path. The stairs go on those rows, in the three clear cells, so the rock meets the
  stairs on both sides.
- **The far end steps down too.** Each level starts one row lower than the level inside it, and its
  first cell is a top corner. Do not put one straight top edge across every level: two levels that
  share their first row need a piece the block does not have.

## The sky, the mist and the colours

- The sky behind the mountain is a picture (`snow_summit_sky.png`, a pale gradient) used as the
  ground wherever a column has not started yet, and under each level's first cell, whose corner is
  transparent outside the rock.
- The mist (`snow_summit_mist.png`) goes on Over: the sky's own colour at each height, strongest
  down to the summit's first row and gone 136 px below it. It follows no outline: over the sky it
  cannot be seen, and it veils the far end of the mountain, the top tiles of every level included.
  A mist cut along the mountain's edge showed as a triangle. Both pictures are made by
  `build_fog.py`; they are gradients, not drawn by hand (PixelMath keeps no half-transparent
  pixels).
- The map's Colour tone is Snow (map properties): without it the screen effects' glow burns a map
  this white. The weather is Snow.

## By hand in the map editor

1. Add the sheet to the tile set (Tiles tab, add a tile sheet) and make the map.
2. Fill Ground with snow.
3. On Cover, draw the path's two side faces from the top of the map to the bottom, five cells apart.
4. Add the strips: one side face per cell outward, each starting one row lower with a top corner.
5. Turn each edge toward the path: a bottom corner, bottom pieces, then the inner corner where it
   meets the track it follows down.
6. Put the stairs across the path where the first two edges turn.
7. Paint the sky on Ground behind the far end, the mist on Over, and the collision.

## With the script

`make_summit.gd` does all of it with the editor's own classes; its constants are the layout:

| Constant | What it sets |
|---|---|
| `SIZE` | The map's size in cells |
| `SKY_ROWS` | The row above the summit's first one |
| `PATH`, `WALK` | The path's high ground and its three clear cells |
| `STAIRS` | The rows of the stairs |
| `FOOT`, `RUN` | The row where the first edge turns, and how many rows later each next one does |

```
~/Documents/GitHub/TesseraTestKit/maps/snow/snow_build.sh <project folder>     # the tile set
~/Documents/GitHub/TesseraTestKit/maps/snow/summit_build.sh <project folder>   # the map
```

Add `tone` after the folder to set the Snow tone (the project's copy of the engine must have it).
`shots.gd` takes pictures of the result and `play.gd` opens it to walk on.

## Where the art comes from

The plateau block and the snow forest pieces are cut from PokeDestiny's tile sheet
(`PixelMath/tilesets_prueba.png`), the rock turned from brown to grey in PixelMath. Its origin and
licence are not known: settle that before the game is published.
