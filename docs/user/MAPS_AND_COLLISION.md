# Maps and collision

A map is a normal Godot scene. You paint it with tiles, and the tiles themselves say where characters
can walk. Open `maps/start_map.tscn` in a new project to see every feature below in use.

## How a map scene is built

```
DemoMap            (TesseraMap)
├── Ground         (TileMapLayer)   the tiles you paint
├── Collision      (TileMapLayer)   data layer: walls and heights per cell, hidden in game
├── Behavior       (TileMapLayer)   data layer: special tiles per cell, hidden in game
├── Actors         (Node2D, Y Sort Enabled on)
│   ├── Player     (TesseraPlayer)
│   └── Wanderer   (TesseraActor)
└── UI             (CanvasLayer)
    └── TouchPad   (TesseraTouchPad)  on-screen controls on phones and tablets
```

You can add more TileMapLayers (for example a second layer for flowers or paths). All layers that
are drawn under the characters count. Layers you set to **Z Index 1** or higher (treetops, roofs,
anything drawn over characters) are decoration only and never change where people can walk. So are
layers in the group `tessera_decoration`, such as a border drawn around the map like the one of
Pokémon Emerald: it is seen around the edges but is not part of the map. The camera reaches as far as
anything is drawn, plus **Camera Margin** cells: a border drawn as one repeating `Sprite2D` (as the
Emerald maps do) costs nothing to draw, and Camera Margin lets the camera show it.

Every map uses one grid size, taken from the TileSet's tile size (16 px in the template).

**Camera Zoom** on the map (1 to 4) brings the camera closer by a whole number, so pixels stay sharp:
at the template's 640x360, zoom 1 shows 40 by 22 tiles of 16 px and zoom 2 shows 20 by 11, about what
Pokémon Emerald shows.

## Painting walls, heights and special tiles

Open your TileSet (for example `tilesets/base_tiles.tres`) and look at **Custom Data Layers**. A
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

## The data layers: Collision and Behavior

Sometimes one particular cell needs an exception: an invisible wall, a gap you can walk through, a
different height, a ledge or ice on a tile that is not like that everywhere. Paint it on a **data
layer**. A map has two, both painted with the data tile set `tilesets/collision_tiles.tres`, whose
tiles say what they mean instead of looking like the map:

- **Collision**: in the TileSet panel at the bottom, the first atlas. Top row: walkable, with the
  elevation as the number (0 to 15). Bottom row, red with a cross: blocked, at that elevation.
- **Behavior**: the second atlas. One tile per special tile, with a colour and a short label:
  `NORM` (normal, removes a behavior), `GRAS` tall grass, `WATR` water, `NO RUN`, `ICE`, `LDG` and an
  arrow for ledges, `WL` and arrows (yellow bars on the blocked edges) for thin walls, `FRC` and an
  arrow for force tiles, `CNTR` counter. Add-ons such as the Pokémon module add their own tiles.

Select the layer in the scene tree, pick the tile in the TileSet panel and paint. Whatever you paint
on a data layer wins over the normal tiles of that cell: the Collision layer sets blocked and the
elevation (0 included), the Behavior layer sets the behavior (`normal` included). A collision tile
never changes the behavior and a behavior tile never changes walls or heights, so one cell can
have both, one on each layer. Both layers are hidden when the game runs; turn on **Show Collision
In Game** on the map to see them while playing.

Why two layers: a layer holds one tile per cell, and a cell often needs both a height and a
behavior (water at elevation 1, a ledge at level 3). One layer would need a tile for every
combination, hundreds of them.

To check your work, select the map's root node and turn on **Show Collision Overlay**: it draws what
the game will use, from every layer together: blocked cells red with a cross, behaviors in their
tile colour with their label, and elevations that differ from the map's default as yellow numbers.

If your project has an older `collision_tiles.tres` (two rows of numbers, no behaviors), it keeps
working. To get the new one, run `tools/maps/make_data_tiles.gd` from the Tessera folder (see
`docs/dev/MAP_PROPERTIES.md`); the collision tiles are in the same places, so painted maps do not
change.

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

Recipe for a ledge on a cliff drawn with ordinary tiles: paint `LDG ↓` on the Behavior layer along
the edge.

Recipe for a bridge over water: the bridge tiles have elevation 15 and behavior `water`; the ground
at both ends of the bridge has elevation 4. Walkers cross on top, swimmers pass underneath.

## Behaviors

Paint them on the Behavior layer, or type the name in a tile's `behavior` field in the TileSet so
every cell with that tile has it:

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
| `water_edge`, `shore`, `lava`, `lava_edge` | How water and lava are drawn (see the water page) |
| `dry_grass` | Tall grass for every rule (random battles, hiding in it), with its own step effect (dry, yellow grass) |
| `sand` | No effect on walking; a step effect can leave footprints on it |
| `deep_snow` | Characters sink in it, walk at half speed and leave footprints that fade (see Soft ground) |
| `mud` | Characters sink a little, walk slower and a ripple spreads at each step (see Soft ground) |
| `deep_sand` | Characters sink to the ankles and leave tracks that fade (see Soft ground) |

Unknown names are treated as normal tiles, so maps keep working if an add-on that defined them is
removed.

### Soft ground: deep snow, mud and deep sand

Paint `deep_snow`, `mud` or `deep_sand` (labels `DEEP SNOW`, `MUD`, `DEEP SAND`) on the Behavior
layer over the snow, swamp or dune tiles. Everyone who walks there gets the effect: the player,
the characters of the map and the followers. Pokémon that fly, float or swim on the map do not sink.

How each one looks is a resource you can change. Copy
`addons/tessera_runtime/field/soft_ground/soft_grounds.tres` to `res://data/soft_grounds.tres` and
open it in Godot's inspector: the game uses that file when it exists. Each entry (`TSoftGround`) has:

- **Behavior**: the name painted on the map. Add an entry to give another behavior a soft look.
- **Sinking**: `Sink Depth` (pixels of the character hidden, counted from the bottom of its frame),
  `Sink Lowers` (it is also drawn that much lower, so it really sinks; off: only the feet are hidden,
  as in a bush), `Sink Edge` (pixels over the cut that fade, a softer line).
- **Walking**: `Speed Factor`, 1 is normal speed, 0.5 half. A step into or out of the ground takes
  the slower of the two cells. Jumps are never slowed.
- **Footprints**: `Footprints` on or off, `Footprint Sheet` (16x16 marks, one row each for walking
  down, up, left and right when `Footprint Directions` is on; off: one mark drawn for walking down,
  turned), `Footprint Color` (a tint; without a sheet, the colour of a simple pair of prints made for
  you), `Footprint Seconds` (how long a mark stays) and `Footprint Fade` (how long it takes to fade
  out). The mark is left on the cell the character walks off.
- **Splash**: `Splash Sheet` (frames in a row; empty: no splash), `Splash Frame Size`,
  `Splash Frames`, `Splash Seconds` (per frame), `Splash Front` (over the feet instead of under the
  character), `Splash Offset` (pixels it is moved), `Splash On Arrival` (it waits until the character
  is on the cell).

The defaults: deep snow hides 10 pixels with a soft edge, half speed, Black 2 / White 2's snow
footprints for 0.53 s, fading in 0.53 s; mud hides 6 pixels, 3/4 speed, Black 2 / White 2's swamp
ripple (4 frames of 0.1 s) round the feet; deep sand hides 7 pixels like Black 2 / White 2's, normal
speed, its sand tracks. The step effects of the Effects tab still play on these cells too, if you
give them one.

## Characters

Add a **TesseraActor** under `Actors` for each character and a **TesseraPlayer** for the player.
Place them anywhere: they snap to the grid. Set **Sheet** to a character sheet in Tessera's layout
(`CHARACTER_SHEETS.md`): square frames in 3 columns (standing, one foot, the other foot) and 4 rows
(down, up, left, right), plus 4 more rows in the same order for running.

Inspector options:

| Option | Meaning |
|---|---|
| Facing | Direction at the start |
| Footprint | Size in cells, for large characters or objects (grows right and up from the cell it stands on) |
| Elevation | Starting level; -1 takes it from the map |
| Solid | Off lets others walk through it (it still cannot walk through solid characters) |
| Shadow | A soft oval on the ground under the character, as in Black 2 and White 2; it stays down while the character jumps |
| Actor Id | A fixed number for scripts; 0 picks one automatically |
| Movement | What it does on its own (see below) |
| Walk Area | How far from its starting cell it may go, horizontally and vertically; -1 is no limit, 0 locks that axis |
| Directions | Which directions Look around and Wander may use |
| Bump | Wander walks into walls and characters, stopping only at the Walk Area edge |
| Route | Letters U, D, L, R. For Route, the steps to walk in a loop. For Back and forth, the first letter is the direction it starts walking |
| Clockwise | Turning direction for Rotate |
| Patrol | The route Patrol walks |
| Speed | Walk slow, walk or run |

The inspector shows only the options the chosen Movement uses.

Movement kinds (Face, Look around, Wander, Back and forth, Rotate, Swing, Patrol, Route) follow
Pokémon Black 2 and White 2's NPC movement, with the same timings. See [NPCS.md](NPCS.md) for what
each one does and how to set it up.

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
cell)` for anything it finds. A character behind a `counter` tile is reached across it.

For a conversation, connect the map's `talk_started(session, player, character)` signal instead.
When the player talks to a character, the game does what Pokémon Black 2 and White 2 do:

1. The player stops and cannot move or open another talk.
2. The other characters stop moving. A character that was in the middle of a step finishes that
   step first.
3. The character turns to face the player, then `talk_started` fires. Show your dialogue there.
4. When the dialogue is over, call `end_talk(session)` on the map. Everybody moves again and
   `talk_ended` fires. Until you call it, the player stays frozen.

```gdscript
func _ready() -> void:
	$Map.talk_started.connect(_on_talk_started)


func _on_talk_started(session: TTalkSession, player: TesseraActor, character: TesseraActor) -> void:
	await show_my_dialogue(character)
	$Map.end_talk(session)
```

If nothing is connected to `talk_started`, pressing interact only emits `actor_interacted`, and
nobody stops or turns, as with a character that has nothing to say. Turn off **Talk On Interact**
on the player to start talks yourself with `begin_talk(player_actor, character_actor)`.

Some characters must not turn when spoken to (a sleeping man, a statue, someone looking through
a window). Give them a `TTalkTarget` with `turns_to_talker` off
(`character.actor.add_component(TTalkTarget.NAME, TTalkTarget.new(false))`): they still stop but
keep their facing. Talking to another player starts no conversation, only `actor_interacted`.

In multiplayer, the host decides: only the character being talked to stops (the others keep
walking for everyone else), every player sees it turn, and two players can talk to the same
character at once. It then faces whoever spoke last and starts moving again when both talks have
ended. Each player's dialogue is shown only on that player's screen.

## Going to another map

Add a `TesseraWarp` on the cell that leads out:

- **Kind**: `STEP` is taken by finishing a step on its cells (stairs, mats, the edge of a town). `DOOR`
  sits on a blocked cell and is taken by walking into it, as doors are in Pokémon Emerald.
- **Target Map** and **Target Warp**: the scene it leads to and the name of the warp node the player
  comes in at there. A warp without a target map is only a place to arrive.
- **Size** makes it cover more cells to the right and down, for a wide exit; the player comes in by
  the same column or row.
- **Arrival Facing**: the way the player faces when coming in. They appear one cell that way from the
  warp, so walking back takes them out again.
- **Back** returns to the map and warp the player came from, like the dynamic warps of Pokémon
  Emerald, and uses its own target when the player did not come from another map.

The screen fades to black, the scene changes and it fades back in (`TMapTravel`). The map emits
`warp_entered(warp)` just before.

## Connected maps

Towns and routes join without a fade, as in Pokémon Emerald: in the map's **Properties**, add a
`TMapConnection` to **Connections** for each neighbour:

- **Side**: the edge of this map it is on (`UP`, `DOWN`, `LEFT`, `RIGHT`).
- **Offset**: how many cells the neighbour is shifted along that edge (right for `UP`/`DOWN`, down for
  `LEFT`/`RIGHT`), the same number as in pokeemerald's `connections`.
- **Map**: the neighbour's scene. Give it a connection back on the opposite side with the opposite
  offset.

While you play, the neighbours are loaded and prepared in the background and drawn beside the map,
where the border would be. Walking off an edge onto a free cell of a neighbour switches to it at once,
keeping the step, the facing and running; the camera never jumps. When the neighbour has another
place name, its name banner comes down (see `MAP_PROPERTIES.md`). How it stays smooth:

- The drawn layers of the current map and its neighbours live in one node that outlives the map scenes
  (`TMapStream`, under the root). Godot rebuilds a TileMapLayer's drawing whenever it enters the tree,
  so they are added once, a band of rows per frame, and never moved again; crossing only shifts them.
- The neighbour's scene, its grid and its stripped instance are made on a worker thread before you
  reach the edge (`TMapNeighbors`), so the crossing frame only swaps scenes.
- The last few maps stay drawn but hidden, so walking back and forth costs nothing.

Measured on the Emerald maps (Petalburg to Routes 102 and 104, walking and running, 1280x720): the crossing
frame takes 13 to 18 ms where a normal frame takes 7 ms, and no frame before or after goes over that.
Warps, doors and the save work as in any other map; the map you are on is the one that is saved.
