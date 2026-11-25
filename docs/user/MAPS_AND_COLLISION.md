# Maps and collision

A map is a normal Godot scene. You paint it with tiles, and the tiles themselves say where characters
can walk. Open `maps/demo_map.tscn` in a new project to see every feature below in use.

## How a map scene is built

```
DemoMap            (TesseraMap)
├── Ground         (TileMapLayer)   the tiles you paint
├── Collision      (TileMapLayer)   optional per-cell overrides, hidden in game
├── Actors         (Node2D, Y Sort Enabled on)
│   ├── Player     (TesseraPlayer)
│   └── Wanderer   (TesseraActor)
└── UI             (CanvasLayer)
    └── TouchPad   (TesseraTouchPad)  on-screen controls on phones and tablets
```

You can add more TileMapLayers (for example a second layer for flowers or paths). All layers that
are drawn under the characters count. Layers you set to **Z Index 1** or higher (treetops, roofs,
anything drawn over characters) are decoration only and never change where people can walk.

Every map uses one grid size, taken from the TileSet's tile size (16 px in the template).

## Painting walls, heights and special tiles

Open your TileSet (for example `tilesets/demo_tiles.tres`) and look at **Custom Data Layers**. A
Tessera TileSet has three:

| Name | Type | Meaning |
|---|---|---|
| `blocked` | bool | Nobody can step on this tile |
| `elevation` | int | The tile's height level (see below) |
| `behavior` | String | A special rule, like `water` or `ledge_down` |

To set them, open the **TileSet** panel at the bottom of the editor, choose **Paint**, pick the
property (for example `blocked`), set the value and click the tiles in the atlas. Every map painted
with those tiles updates at once.

If several layers have a tile on the same cell: a cell is blocked if any layer says so; elevation and
behavior come from the highest layer that defines them. On these layers an elevation of 0 and the
behavior `normal` (or an empty behavior) count as "not defined", because a tile you never painted
reads as 0 and empty: a flower layer over a level 4 platform keeps it at level 4. To make a transition
cell (stairs, elevation 0), paint it on the Collision layer.

## The Collision layer

Sometimes one particular cell needs an exception: an invisible wall, a gap you can walk through, a
different height. Paint it on the `Collision` layer with `tilesets/collision_tiles.tres`:

- top row: walkable, with the elevation shown by the number (0 to 15);
- bottom row (red with a cross): blocked.

Whatever you paint there replaces the blocked flag and the elevation of the normal tiles on that cell,
including elevation 0. It cannot change a behavior: the collision tiles have none, so water, ledges and
other behaviors painted on the normal layers stay. The layer is hidden when the game runs.

To check your work, select the map's root node and turn on **Show Collision Overlay**: blocked cells
turn red, cells with a behavior turn blue, and cells whose elevation differs from the map's default
show the number.

## Elevation: platforms, stairs and bridges

Elevation lets you build cliffs, raised platforms and bridges without walls everywhere.

- **3** is normal ground (you can change the map default in the inspector of the map's root node).
- Higher numbers are higher levels. A character standing on level 4 cannot step onto level 3 and the
  other way round, so a platform's edge holds people in without being a wall.
- **0** is a transition tile (stairs, ladders, slopes). From a 0 tile you can step onto any level,
  and anything can step onto it.
- **15** is a bridge. A character on a bridge keeps the level it came from: people walking over the
  bridge (on level 4, say) and people below it (on level 3) pass each other without bumping.

Recipe for a raised platform: paint its top with elevation 4, its front face as `blocked`, and one
stair cell where people should climb with the 0 tile of the Collision layer (elevation 0 painted on
normal tiles counts as unset, see above).

Recipe for a bridge over water: the bridge tiles have elevation 15 and behavior `water`; the ground
at both ends of the bridge has elevation 4. Walkers cross on top, swimmers pass underneath.

## Behaviors

Type the name in the tile's `behavior` field:

| Name | Effect |
|---|---|
| `tall_grass` | No effect on walking. Scripts and add-ons can react to it (random battles, rustling) |
| `water` | Only characters that are swimming can enter |
| `no_run` | The player cannot run while standing here (good for indoors) |
| `ice` | The player keeps sliding in the same direction until something stops them; from the tile where a slide stopped they walk normally |
| `ledge_down`, `ledge_up`, `ledge_left`, `ledge_right` | A one-way drop: the player hops over it in that direction, nobody can walk onto it otherwise |
| `wall_up`, `wall_down`, `wall_left`, `wall_right` | A thin wall on that side of the tile, like a fence. You can stand on the tile but not cross that edge |
| `wall_up_left`, `wall_up_right`, `wall_down_left`, `wall_down_right` | Thin walls on two sides (corners) |
| `force_up`, `force_down`, `force_left`, `force_right` | Moves the player along in that direction, like a conveyor |
| `counter` | A shop counter: nobody can walk onto it, and talking across it reaches the character behind |

Unknown names are treated as normal tiles, so maps keep working if an add-on that defined them is
removed.

## Characters

Add a **TesseraActor** under `Actors` for each character and a **TesseraPlayer** for the player.
Place them anywhere: they snap to the grid. Set **Sheet** to a character image with 3 columns and
4 rows:

- rows, from top: facing down, up, left, right;
- columns: standing, step with one foot, step with the other foot.

Any frame size works (the template uses 16x16).

Inspector options:

| Option | Meaning |
|---|---|
| Facing | Direction at the start |
| Footprint | Size in cells, for large characters or objects (grows right and up from the cell it stands on) |
| Elevation | Starting level; -1 takes it from the map |
| Solid | Off lets others walk through it (it still cannot walk through solid characters) |
| Actor Id | A fixed number for scripts; 0 picks one automatically |
| Movement | What it does on its own (see below) |
| Walk Area | How far from its starting cell it may go, horizontally and vertically; -1 is no limit |
| Directions | Which directions Look around and Wander may use |
| Route | Letters U, D, L, R. For Route, the steps to walk in a loop. For Back and forth, the first letter is the direction it starts walking |
| Clockwise | Turning direction for Rotate |
| Speed | Walk slow, walk or run |

Movement kinds:

- **Face**: stands still.
- **Look around**: stands still and looks in random directions every half second to two seconds.
- **Wander**: walks around randomly inside its Walk Area.
- **Back and forth**: walks away from its starting cell until the edge of its Walk Area, comes back,
  and repeats. Set a Walk Area on that axis.
- **Rotate**: turns in place every 0.8 seconds.
- **Route**: walks the steps in Route in a loop, waiting if someone is in the way.

Random movement depends on the map's **World Seed**, so it is the same every time you play and the
same for every player in a multiplayer game.

## The player

TesseraPlayer moves with the d-pad or the left stick (arrow keys or WASD), runs while holding B (Z),
and talks or interacts with A (X or Enter). These are the `move_*`, `run` and `interact` game
actions; keyboards, gamepads and the on-screen touch pad all work. See `CONTROLS.md` to change them.

- A quick tap on a new direction only turns the player around; holding it walks.
- Holding run while pressing a new direction runs off at once, without the turn.
- Walking into a wall plays a slow bump in place.
- Walking toward a ledge in its direction hops over it.
- Turn off **Can Run** to forbid running everywhere.
- **Camera Follow** adds a camera that follows the player and stops at the edges of the map.

On phones and tablets, the TouchPad shows an on-screen controller: by default a d-pad on the left,
A, B and X on the right, and − and +. Choose the controls it shows with **Visible Buttons** (see
`CONTROLS.md`). It hides itself on computers without a touch screen (turn on **Show Without
Touchscreen** to test it with the mouse).

## Talking to characters

When the player presses interact facing someone, the map emits `actor_interacted(actor, target,
cell)`. Connect it from the map's root node to start a dialogue or event.
