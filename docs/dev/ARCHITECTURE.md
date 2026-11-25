# Tessera architecture

Tessera (provisional name) is a grid RPG maker built with Godot 4.7. The app runs on desktop and mobile,
creates game projects, and those projects are plain Godot projects that open and edit normally in the
Godot editor.

## Rules for contributors

- Code, identifiers, file names and docs are in English.
- No comments in code. Explain behavior in `docs/dev/` instead. `##` doc comments are allowed only on
  public classes and exported properties that the Godot inspector shows to game makers.
- Static typing everywhere (`var x: int`, typed arrays, return types).
- Low runtime cost: no per-frame allocations in hot paths, no physics bodies for grid logic, packed
  arrays for map data, O(1) tile occupancy lookups.
- Renderer: GL Compatibility on every platform.
- Logic runs in fixed 60 Hz ticks (`_physics_process`), positions are integer pixels.
- Each system has a headless test in `tests/` registered in `tests/run_all.sh`. Run only the tests of
  the system you changed.

## Layout

| Path | Purpose | Shipped in game projects |
|---|---|---|
| `addons/tessera_runtime/core/` | Pure grid logic (`RefCounted`, no nodes): directions, map grid, collision rules, actors, motion tables, world tick | yes |
| `addons/tessera_runtime/nodes/` | Scene nodes that wrap the core: `TesseraMap`, `TesseraActor`, `TesseraPlayer`, input | yes |
| `addons/tessera_runtime/net/` | Multiplayer: transports, session, actor replication | yes |
| `addons/tessera_ui/` | UI component library and theme of the app | no |
| `app/` | The Tessera application: project manager and editor shell | no |
| `templates/game_base/` | Files copied into each new game project | is the project |
| `tests/` | Headless tests | no |
| `docs/user/` | Guides for game makers | no |
| `docs/dev/` | Guides for Tessera developers | no |

## Modules

Tessera has a generic `rpg` module and an optional `pokebw2` module that depends on it. The module
is chosen at build time: there are two exports (with and without `pokebw2`), never a runtime toggle. Rules and extension points: `docs/dev/MODULES.md`.

## Core contract

The three areas (core, ui/app, net) meet only through these names. Changing them requires updating
this file.

### `TDir` (`core/t_dir.gd`)
Constants `NONE = 0, DOWN = 1, UP = 2, LEFT = 3, RIGHT = 4` (the order of pokeemerald's `DIR_*`).
Static `vector(dir) -> Vector2i`, `opposite(dir) -> int`, `from_vector(v) -> int`.

### `TCollision` (`core/t_collision.gd`)
Bit flags returned by collision checks, modeled on B2W2's `ActorRouteCollCheckCore`, evaluated with
pokeemerald's priorities:
`NONE = 0, OUT_OF_RANGE = 1, BLOCKED = 2, ACTOR = 4, HEIGHT = 8, OUT_OF_BOUNDS = 16`.
Special results that the player controller turns into actions: `LEDGE_JUMP`, and room for more
(`STOP_SURF`, ...) as separate constants above the flag range.

### `TMapGrid` (`core/t_map_grid.gd`)
Size, tile size, and per-cell packed data: collision (passable/blocked), elevation (0 transition,
1..14 levels, 15 multi-level bridge), behavior id (ledges, directional blocks, water, grass...).
`is_inside(cell)`, `is_blocked(cell)`, `elevation_at(cell)`, `behavior_at(cell)`.
Built from a scene by `TesseraMap`, or by code in tests.

### `TActor` (`core/t_actor.gd`)
Grid state of one character: `id: int`, `cell`, `previous_cell`, `facing`, `elevation`,
`size: Vector2i` (collision footprint, default 1x1), `walk_area` (range around `home_cell`, -1 = no
limit), `is_moving()`, pixel position, current motion. Occupies `cell` and `previous_cell` while a step
is in progress.

### `TWorld` (`core/t_world.gd`)
Owns one `TMapGrid` and its actors. `add_actor(actor)`, `remove_actor(id)`, `get_actor(id)`,
`check_move(actor, dir) -> int` (TCollision flags), `try_step(actor, dir, speed) -> int` (starts the
step when the result is `NONE`), `force_step(actor, dir, speed)` (for replicated steps already
validated by the authority), `tick()` (advances every actor one 60 Hz frame).
Occupancy is a `Dictionary` keyed by cell, updated when steps start and end.
Signals: `step_started(actor, from_cell, dir, speed)`, `step_finished(actor)`, `bumped(actor, dir, flags)`.

## Multiplayer model

Every peer runs the same `TWorld`. Remote players are ordinary `TActor`s, so collisions between
players use the same rules as NPCs. One peer is the authority (the host). A local player checks
the move locally, starts it, and sends a step intent; the authority validates it against its own
world and broadcasts the accepted step, or tells the sender to roll back. Only step events travel the
network, not per-frame positions. Details in `docs/dev/NETWORKING.md`.

Multiplayer must work over the internet, not only on a LAN. Transports sit behind one interface:

- `ENet direct`: LAN or internet by public IP; the host maps its port with UPnP automatically when the
  router allows it. No server needed.
- `WebRTC`: NAT traversal with public STUN servers; the offer/answer is exchanged as a shareable
  invite code (copy/paste or system share) so no server is needed yet. Requires the `webrtc-native`
  GDExtension on desktop and mobile; the transport reports itself unavailable without it.
- Later: a signaling/matchmaking server replaces the manual invite code exchange and a TURN relay
  covers strict NATs. Both plug in as transports or signaling providers without touching game sync.
