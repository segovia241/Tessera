# Tessera architecture

Tessera (provisional name) is a grid RPG maker built with Godot 4.7. The app runs on desktop and mobile,
creates game projects, and those projects are plain Godot projects that open and edit normally in the
Godot editor.

## Rules for contributors

- Code, identifiers, file names and docs are in English.
- No comments in code. Explain behavior in `docs/dev/` instead. `##` doc comments are allowed only on
  public classes and exported properties that the Godot inspector shows to game makers.
- Static typing everywhere, always written out: `var x: int = 0`, `const SIZE: Vector2i = ...`, typed
  arrays and dictionaries, typed parameters and return types. No inferred declarations (`:=`). The
  project enforces it: `untyped_declaration` and `inferred_declaration` are errors in
  `project.godot`, for the addons too (`directory_rules`). New game projects get the same rules for
  `addons/tessera_runtime` from `templates/game_base/project.godot`, while other addons a game adds
  keep the Godot default.
- Every user-visible string is a translation key in the CSV of its area (`app.csv`, `runtime.csv`,
  the game's `game.csv`), with named `{placeholders}`; nothing translated travels over the network.
  Details and the validation test: `docs/dev/I18N.md`.
- Low runtime cost: no per-frame allocations in hot paths, no physics bodies for grid logic, packed
  arrays for map data, O(1) tile occupancy lookups.
- Renderer: GL Compatibility on every platform.
- Logic runs in fixed 60 Hz ticks (`_physics_process`), positions are integer pixels.
- Each system has a headless test `tests/<area>/test_*.gd` (picked up by `tests/run_all.sh`, which skips
  `tests/manual/`). Run only the
  tests of the system you changed, with `tests/run.sh <names>`. A test (a `TTest`) fails on a failed
  check, on any script error, and when `run()` does not finish within `time_limit` (120 s, or
  `TESSERA_TEST_TIME_LIMIT`).
- `tests/run.sh` runs tests with `--fixed-fps 60`: every frame advances one 60 Hz tick without
  waiting for real time, so a test that waits 400 frames takes a fraction of a second instead of
  7 s (same results; logic is tick-based). Tests that need the real clock (network latency, a
  second Godot process, timers measured in milliseconds) are listed in `realtime_tests` in
  `tests/run.sh`; `TESSERA_TEST_REALTIME=1` runs everything in real time. Capture scripts can
  pass `--fixed-fps 60` too.
- The test time limit (`time_limit`) counts real time, not game time: under `--fixed-fps` game time
  runs ahead of the clock while a worker thread (the battle simulator) computes.
- Battle tests: `tests/battle_quick.sh` runs the six that cover the battle after a change (session,
  scene, wild battle, mechanic effects, camera, sprites) in about 15 s; `--full` runs every test in
  `tests/pokebw2/battle/` (about 1.5 min); `--list` prints both lists.

## Layout

| Path | Purpose | Shipped in game projects |
|---|---|---|
| `addons/tessera_runtime/core/` | Pure grid logic (`RefCounted`, no nodes): directions, map grid, collision rules, actors, motion tables, world tick | yes |
| `addons/tessera_runtime/input/` | Virtual Switch-style controller every device feeds: `TPad` buttons, `TInputBindings` (device bindings, player overrides), `TGameInput` (game actions), and the input nodes `TesseraTouchPad`, `TInputSource`, `TActionInput` | yes |
| `addons/tessera_runtime/i18n/` | Runtime translations (`runtime.csv`: `keys,en,es`) and `TLocale` (language choice) | yes |
| `addons/tessera_runtime/net/sync/` | Multiplayer above the transport: `TNetSession`, `TNetWorldSync` (actor replication), `TNetCodec` | yes |
| `addons/tessera_runtime/net/transport/` | Transports and what they need: `TNetTransport`, ENet, WebRTC, the in-memory loopback, invite codes, signaling, port mappers | yes |
| `addons/tessera_runtime/maps/` | Map data resources: `TMapProperties` (.tres per map: name, music, weather, rules, connections), `TMapConnection`, `TMapMusic` (map music player), `TMapTravel` (fade, scene change, arrival at a warp, arrival events), `TWarp`/`TMapWarps` (the warps of a map), `TDataTiles` (the data tile set of the Collision and Behavior layers) | yes |
| `addons/tessera_runtime/followers/` | The line that walks behind a player: `TFollowers` (companion, module sources, surf, connections, remote players), `TFollowersSection` (save), `TFollowersScript` (`actorpair*` commands) | yes |
| `addons/tessera_runtime/save/` | Save slots: `TSave`, `TSaveSection`, `TGameState` (flags, vars, texts, play time, location), `TSaveFile` | yes |
| `addons/tessera_runtime/flags/` | Game flags: `TGameFlags` (definitions, defaults, sections over the save's values), `TDebugFlags` (debug menu "Flags") | yes |
| `addons/tessera_runtime/field/` | Field moves on the map: `TSurf` (start Surf, the module's asker, debug placement; `docs/dev/SURF.md`), `TPose` / `TFieldPose` / `TFieldPoseScript` (player poses, the picture over the head; `docs/dev/FIELD_ANIMATIONS.md`) | yes |
| `addons/tessera_runtime/nodes/` | Scene nodes that wrap the core: `TesseraMap`, `TesseraActor`, `TesseraPlayer`, `TesseraNetwork` | yes |
| `addons/tessera_runtime/screens/` | Game screens: `TGameScreen`, `TGameScreens` (stack and scene registry), `TGameBoot`, `TStartMenu`; one folder per screen | yes |
| `addons/tessera_runtime/settings/`, `audio/` | The player's options (`TSettings`) and the audio buses (`TAudio`) | yes |
| `addons/tessera_runtime/ui/` | In-game UI built from plain controls: runtime theme (`TRuntimeTheme`), `TesseraMultiplayerMenu`, `TesseraNameTags`, `TesseraControlsMenu` and its `TControllerDiagram` | yes |
| `addons/tessera_ui/` | UI component library and theme of the app (`components/`, `theme/`, `icons/`, `fonts/`, `t_ui.gd`) | no |
| `app/` | The Tessera application: project manager and editor shell | no |
| `app/screens/t_project_controls_screen.gd`, `app/services/t_project_input.gd` | Project controls page: default bindings, game actions and on-screen buttons written to the game's `project.godot` | no |
| `app/i18n/` | App translations (`app.csv`: `keys,en,es`) | no |
| `templates/game_base/` | Files copied into each new game project | is the project |
| `tests/` | Headless tests, grouped by area | no |
| `tools/` | Developer scripts: bundle builder, extension download, demo assets, theme, screenshots; module tools under `tools/pokebw2/` | no |
| `docs/user/` | Guides for game makers | no |
| `docs/dev/` | Guides for Tessera developers | no |

## Folder structure

```
addons/tessera_runtime/
  core/            pure grid logic, no nodes
  input/           TPad, TInputBindings, TGameInput, touch pad and input source nodes
  i18n/            runtime translations and TLocale
  net/sync/        session, world sync, codec
  net/transport/   transport base, ENet, WebRTC, loopback, invite codes, signaling, port mappers
  maps/            TMapProperties, TMapConnection, TMapMusic
  save/            TSave, TSaveSection, TGameState, TSaveFile
  flags/           TGameFlags, TDebugFlags
  field/           field moves: TSurf, TPose, TFieldPose, TFieldPoseScript
  nodes/           scene nodes: TesseraMap, TesseraActor, TesseraPlayer, TesseraNetwork
  ui/              in-game menus, name tags, controller diagram, runtime theme, HD world view
addons/tessera_pokebw2/  optional pokebw2 module runtime (maps/: TBw2MapProperties)
addons/tessera_ui/
  components/      app UI components (script + scene each)
  theme/           tokens, palette, theme builder and the generated themes
  icons/           TIcons
  fonts/           app font and its license
app/
  i18n/            app translations
  modules/         module registry and module base
  screens/         app screens
  services/        settings, project service, project input
templates/game_base/
  assets/characters/  player and NPC sprite sheets
  assets/tiles/       tile and collision images
  i18n/            the basic template's translations (game.csv)
  maps/            demo map
  tilesets/        TileSets
templates/pokebw2/   files added on top of game_base for Pokémon projects
tests/
  core/ input/ net/ save/ ui/ app/   test_*.gd of each area
  pokebw2/         tests of the pokebw2 module
  lib/             TTest, core fixtures, helper scripts run by tests
  fixtures/        test data
  manual/          opt-in tests that run_all.sh skips
tools/
  build/           bundle builder, webrtc-native download
  demo/            demo asset generator
  ui/              theme builder, screen capture
```

New files go in the folder of their system. Tests mirror the runtime and app areas
(`tests/<area>/test_*.gd`); `tests/run.sh <name>` finds a test by name in any of them.

## Modules

Tessera has a generic `rpg` module and an optional `pokebw2` module that depends on it. The module
is chosen at build time: there are two exports (with and without `pokebw2`), never a runtime toggle. Rules and extension points: `docs/dev/MODULES.md`. Planned work for the `pokebw2` module: `docs/dev/POKEBW2_ROADMAP.md`.

## Core contract

The three areas (core, ui/app, net) meet only through these names. Changing them requires updating
this file.

### `TDir` (`core/t_dir.gd`)
Constants `NONE = 0, DOWN = 1, UP = 2, LEFT = 3, RIGHT = 4`.
Static `vector(dir) -> Vector2i`, `opposite(dir) -> int`, `from_vector(v) -> int`, plus `is_valid`,
`clockwise`, `counterclockwise`, `toward(from, to)`, `from_letter("U")`.

### `TCollision` (`core/t_collision.gd`)
Bit flags returned by collision checks, all conditions combined with OR:
`NONE = 0, OUT_OF_RANGE = 1, BLOCKED = 2, ACTOR = 4, HEIGHT = 8, OUT_OF_BOUNDS = 16, BUSY = 32`
(`BUSY`: the actor is already in a motion). `primary(flags)` picks the one to react to, in the order
busy, out of range, out of bounds, blocked, height, actor.
Special results (values, not flags) start at `SPECIAL = 256`: `LEDGE_JUMP = 256`,
`LEAVE_WATER = 257`. Modules use ids from `CUSTOM_START = 512`.

### `TBehavior` (`core/t_behavior.gd`)
Registry of tile behaviors: `register(id, name, flags)`, `flags(id)`, `id_of(name)`, `name_of(id)`,
`from_value(int or String)`. Built-in ids 0..21 (normal, tall_grass, water, no_run, ice, ledge_*,
wall_*, force_*, counter); modules register ids from `CUSTOM_START = 64`. Unknown ids act as normal tiles.

### `TMotion` (`core/t_motion.gd`)
Motion ids, used as the `speed` argument of steps: `WALK_SLOW, WALK, RUN, FAST, CURRENT, FASTER,
FASTEST, JUMP, JUMP_FAR, JUMP_IN_PLACE, HOP, IN_PLACE_SLOW, IN_PLACE, IN_PLACE_FAST,
IN_PLACE_FASTER`. Static `length`, `cells`, `is_in_place`, `is_jump`; per tile size tables from
`for_tile_size(size)`.

### `TMapGrid` (`core/t_map_grid.gd`)
`rect` (cells, may start at a negative origin), `size`, `tile_size`, and per-cell packed data:
blocked flag, elevation (0 transition, 1..14 levels, 15 multi-level bridge), behavior id.
`is_inside(cell)`, `is_blocked(cell)`, `elevation_at(cell)`, `behavior_at(cell)`, `set_cell(...)`.
Built from a scene by `TesseraMap`, or by code in tests: graphic layers first, then the data
layers (`find_data_layers()`: `Collision`, `Behavior`, group `tessera_data`) painted with the
`TDataTiles` tile set, which override blocked, elevation and behavior per the tile's
`data_fields`. Details: `docs/dev/MAP_PROPERTIES.md`.

### `TActor` (`core/t_actor.gd`)
Grid state of one character: `id: int`, `cell`, `previous_cell`, `home_cell`, `facing`, `elevation`,
`size: Vector2i` (collision footprint growing right and up from `cell`, default 1x1), `walk_area`
(range around `home_cell` per axis, -1 = no limit), `solid`, `is_player` (true for the local
`TesseraPlayer` actor, for every actor `TNetWorldSync.set_local` is given and for every replicated
remote player; false for NPCs), `follower` (walks behind a leader, see `TFollow`), `ghost` (passes
through every actor and is passed through, `TWorld.passes_through`: another player when each plays
their own game), `swimming`, `controller`,
`components`, `is_moving()`, `pixel` (top-left of the anchor cell plus motion offset),
`jump_offset`, current `motion`, `motion_frame`, `motion_from`, `motion_to`. Occupies `cell` and
`previous_cell` while a step is in progress.

### Surf (`field/t_surf.gd`, `TesseraActor`)
`TSurf` (static): `set_asker(callable)` / `asker()` (a module's `asker.call(player)` runs when
interact finds nobody and the player faces surfable water), `water_ahead(world, actor) -> Vector2i`,
`faces_water`, `on_interact(player)`, `start(player) -> bool` (coroutine: mount on the water,
`WAIT_TICKS`, the `HOP`), `is_busy`, `place_on_water`, `place_on_land`, `nearest(world, actor,
water)`. The surfing state is `TActor.swimming` (replicated by the network); every `TesseraActor`
reports a change of it through `set_surfing(on)` / `surfing_changed` and draws it: exports
`surf_sheet` (empty: the `<sheet>_surf.png` beside the sheet, `surf_sheet_beside`) and `surf_mount`
(empty: static `default_surf_mount`, which modules set), `resolved_surf_sheet()`,
`resolved_surf_mount()`, `is_riding()`, `surf_bob_pixels()`, `show_surf_mount_at(cell)`,
`clear_surf_mount()`, `is_surf_mount_shown()`. Poses: `set_pose_frame(texture, frame, frame_size,
lift)`, `clear_pose()`, `is_posing()`, `pose_frame()`, `pose_lift()`; a picture over the head:
`show_overhead(texture, start, rise, rise_ticks)`, `clear_overhead()` (`TFieldPose` plays registered
`TPose`s, `docs/dev/FIELD_ANIMATIONS.md`). `TSave` keeps `swimming` across save and Continue. `TesseraNetwork.wear(path)` (and `--look=`) dresses
the local player in a sheet and sends it as the appearance. Details: `docs/dev/SURF.md`.

### `TController` (`core/t_controller.gd`), `TActorComponent` (`core/t_actor_component.gd`)
`TController.update(world, actor)` runs once per tick before the actor's motion advances.
`TPlayerController` (held direction + run flag in, steps out) and `TNpcController` (data-driven
movement types) extend it. `TPlayerController` ignores input while `is_locked()`: the plain `locked`
flag, or any owner holding `lock(owner)` until `unlock(owner)` (`is_locked_by(owner)`), so menus
and cutscenes lock independently. An actor without a controller only moves through `try_step` /
`force_step`: that is how remote (replicated) actors work. Components add per-actor data and
hooks (`tick`, `on_step_started`, `on_step_finished`) without subclassing `TActor`.

`TFollow` (`core/t_follow.gd`, component `TFollow.NAME`): B2W2's `MOVE_CODE_FOLLOW_PLAYER`. Each
tick it records the leader's new cell and steps onto the one the leader left at the leader's speed
(`step_motion`: run becomes `FAST`, one speed faster two steps behind), jumps two straight cells,
appears on a far cell. `leader`, `enabled`, `hidden`, `suspended` (kept on the leader's cell,
hidden), `start(leader)`, `reset()`. Details: `docs/dev/FOLLOWERS.md`.

### `TWorld` (`core/t_world.gd`)
Owns one `TMapGrid` and its actors. `add_actor(actor)`, `remove_actor(id)`, `get_actor(id)`,
`check_move(actor, dir) -> int` (TCollision flags), `try_step(actor, dir, speed) -> int` (validates
any motion with `check_step` and starts it when the result is `NONE`), `force_step(actor, dir, speed)`
(for replicated steps already validated by the authority; a motion still in progress is completed
instantly first), `tick()` (advances every actor one 60 Hz frame).
Also: `check_step(actor, dir, speed)` (the authority's validation), `resolve_move(actor, dir)` (flags
or a special result), `register_move_resolver(callable)`, `face(actor, dir)`, `bump(...)`,
`cancel_motion(actor)`, `place_actor(actor, cell)`, `actor_at(cell, elevation = -1, ignore = null)`
(an actor whose current footprint covers `cell`: a non-player first, otherwise a player),
`jumper_landing_at(cell, elevation = -1, ignore = null)` (the actor whose far jump will land on
`cell` and has not shifted there yet; collision treats that cell as occupied), `interact(actor)` (the
facing cell, or the cell behind it when the facing cell is a `counter`; the interacting actor is
skipped, so a player standing on another player's cell still finds the actor it faces),
`interaction_cell(actor)` and `find_interaction_target(actor)` (the same lookup without the
signal), `get_talks() -> TTalk` (the world's talk sessions, created on first use).
`order_after(actor, leader)` moves `actor` right after `leader` in the tick order (followers step on
the leader's tick; call it outside `tick()`). An actor whose `follower` is set never blocks a player
or another follower (`passes_through`), whatever `players_pass_through` says.
`players_pass_through: bool = true`: when on, an actor with `is_player` ignores other `is_player`
actors for actor collision (current and previous cells, footprints, far-jump landing reservations);
player-NPC and NPC-NPC collisions never change. `passes_through(a, b)` tells whether that applies
to a pair. `PLAYERS_PASS_THROUGH_SETTING` = `"tessera/multiplayer/players_pass_through"` (bool,
true when missing), read by static `project_players_pass_through()`; `TesseraMap.build` copies it
into its world, and a multiplayer session overrides every world it runs with the host's value.
Occupancy is a `Dictionary` keyed by cell, updated when steps start and end; it holds every actor,
solid or not (only solid ones are obstacles; a non-solid mover is still stopped by solid ones), so
`actor_at` and `interact` find non-solid actors too. A cell can list several players at once; each
actor only ever removes itself from a cell.
Signals: `step_started(actor, from_cell, dir, speed)` (every motion, including turns and bumps in
place), `step_finished(actor)`, `bumped(actor, dir, flags)`, `turned(actor, dir)`,
`cell_entered(actor, cell, behavior)`, `interacted(actor, target, cell)`, `actor_added(actor)`,
`actor_removed(actor)`.

Details and rationale: `docs/dev/CORE.md`.

### Talks (`core/t_talk.gd`, `core/t_talk_session.gd`, `core/t_talk_target.gd`)
`TTalk.begin(talker, target, peer = 0) -> TTalkSession` (null for a player, the talker itself or
an actor outside the world; the same session again for the same target) locks the talker's
`TPlayerController` (`lock(session)`), pauses controllers (every non-player actor when
`pause_all`, the offline default, else only the target; controllers already paused by others stay
paused), waits for the target's current step to end, turns it with `TWorld.face` to the opposite
of the talker's facing unless `TTalkTarget.turns(target)` is false, then emits `started(session)`.
`end(session)` resumes what it paused, unlocks and emits `ended(session)`; it also runs when the
talker or target leaves the world. Also `end_all()`, `face_talker(session)`, `session_for(talker)`,
`is_talking(actor)`, `is_held(actor)`, `sessions()`. Network clients: `set_remote(handler)` makes
`begin` / `end` call `handler(session, begin: bool)` instead of pausing or turning, and the
authority's answer arrives as `confirm(session)` or `refuse(session)`. `TTalkSession`: `talker`,
`target`, `cell`, `peer` (0 = this peer), `state` (`WAITING`, `ACTIVE`, `ENDED`), `refused`,
`remote`, `held`. `TTalkTarget` (component `TTalkTarget.NAME = &"talk"`): `turns_to_talker`
(default true; no component means true). `TesseraMap`: signals `talk_started(session, talker_node,
target_node)` and `talk_ended(...)` (only sessions with `peer == 0`), `talks`, `begin_talk(talker,
target)`, `end_talk(session)`, `talk_session_for(node)`, `handles_talk()` (something listens to
`talk_started`). `TesseraPlayer.talk_on_interact` (default true): an interact press that finds a
non-player begins a talk when `handles_talk()`. Online the authority runs every talk and only the
target pauses. Details: `docs/dev/CORE.md` (Talk sessions), `docs/dev/NETWORKING.md` (Talks).

### Input (`input/`)
Every device feeds one fixed virtual controller; games read game actions, never devices.

- `TPad` (static): button ids `A, B, X, Y, L, R, ZL, ZR, PLUS, MINUS, LSTICK_CLICK, RSTICK_CLICK,
  DPAD_UP, DPAD_DOWN, DPAD_LEFT, DPAD_RIGHT, LSTICK_UP, LSTICK_DOWN, LSTICK_LEFT, LSTICK_RIGHT,
  RSTICK_UP, RSTICK_DOWN, RSTICK_LEFT, RSTICK_RIGHT` (0..23), `COUNT = 24`. Home and Capture are
  left out on purpose: they are system buttons on a Switch. `action(id) -> StringName` (`pad_a`,
  `pad_zl`, `pad_plus`, `pad_dpad_up`, `pad_lstick_up`, ...), `label(id) -> String` ("A", "ZL", "+",
  "−", translated "L stick ↑"), `from_action(name) -> int` (-1 if unknown), `is_stick(id)`; also
  `is_valid`, `is_dpad`, `constant_name`, `from_label(text)` (label, constant name, action name or id).
- `TInputBindings` (`RefCounted`, `shared() -> TInputBindings`, which loads the player's file and
  calls `ensure_actions()`): kinds `KEYBOARD = 0` (keys and mouse buttons), `JOYPAD = 1`; `SLOTS = 2`
  per kind; `signal changed`; `ensure_actions()` (creates the 24 `pad_*` actions with built-in
  defaults when the project lacks them, sets deadzones, applies overrides); `events(id, kind) ->
  Array[InputEvent]` (bound slots in order, 0..2 entries); `bind(id, kind, event, slot := 0)` (the
  event is normalized; a slot past the end appends; an event already in another slot of the same
  button moves); `unbind(id, kind, slot)` (later slots move up); `conflicts(event) ->
  PackedInt32Array`; `reset(id)`, `reset_all()`; `load_user() -> bool`, `save_user() -> Error`
  (`user_path`, default `user://tessera_input.cfg`); `static event_text(event) -> String`;
  `joypad_layout` = `NINTENDO = 0` (default) or `POSITIONAL_XBOX = 1`. Extras: `default_events`,
  `is_overridden`, static `kind_of`, `canonical`, `encode`, `decode`. `bind` does not resolve
  conflicts: the caller decides (unbind the other button or keep both).
- `TGameInput` (static): `buttons(game_action) -> PackedInt32Array`, `is_pressed`, `is_just_pressed`,
  `is_just_released`, `register(game_action, default_buttons)`, `actions() -> PackedStringArray`;
  extras `strength`, `is_event_pressed(game_action, event)` (for `_input` handlers),
  `default_buttons`, `parse_buttons`, `reload()`. Built-ins: `move_up/down/left/right` (d-pad and
  left stick), `interact` (A), `cancel` (B), `run` (B held), `menu` (X), `pause` (+),
  `multiplayer_menu` (−). Project override: `tessera/input/game_actions/<name>` = array of labels or ids.
- `TesseraTouchPad` presses the same `pad_*` actions with `InputEventAction` (stick strength
  computed like a gamepad axis past the action deadzone); `TActionInput` and `TesseraPlayer` read
  `TGameInput`. Size: `touch_scale: float` (`SIZE_SCALES` = 0.75 / 1 / 1.35 for S / M / L,
  `set_size_preset(index)`, `scale_for_size(index)`); `visible_buttons` defaults to the project
  setting `tessera/input/touch/visible_buttons` (`project_buttons()`, bit mask or button list). Details: `docs/dev/CORE.md` (Input), player guide `docs/user/CONTROLS.md`.

### Display
Godot's own stretch draws the game: `display/window/size/viewport_*` (640x360 in the template),
`window/stretch/mode`, `aspect="keep"`, `scale_mode="integer"` and, on phones and tablets,
`window/stretch/scale_mode.mobile="fractional"` (fills the screen's height). The mode is chosen when
the project is made (`TCreateProjectDialog`, `TProjectService.DrawMode`, written by
`write_draw_mode`): `canvas_items` (HD, the template's and the default) draws at the window's
resolution with the layout still in base pixels; `viewport` (Pixel) draws one picture at the base
resolution and stretches it. Screens render in `TesseraScreenHost`'s `SubViewport`; in HD it renders
`resolution_scale` times bigger (`resolution_scale_for(window)`, the window's stretch scale) with
`size_2d_override` at the base size, so their layout does not change. Tessera never changes the
stretch at run time. The touch pad is the autoload `TesseraTouchControls` (`input/touch_controls.tscn`,
`TesseraTouchLayer`), sized in game pixels.

### `TLocale` (`i18n/t_locale.gd`)
Static, no signals. `available() -> PackedStringArray` (languages of the loaded translations, i.e.
the CSV columns, `en` first), `current() -> String` (the saved choice, `""` = system),
`active() -> String` (the language in use), `set_locale(code)` (`""` = system; applies and saves to
`user_path`, default `user://tessera_locale.cfg`), `load_user()` (saved choice, else the system
language, else `en`), `load_once()`, `language_name(code) -> String` (native name from
`LOCALE_NATIVE_NAME`; `""` gives the translated "System"). Switching emits
`NOTIFICATION_TRANSLATION_CHANGED` through `TranslationServer.set_locale`. Games load it from
`TesseraMap._ready()` (`load_once`), the app from `TesseraApp._ready()`. Details: `docs/dev/I18N.md`.

### Map properties (`maps/`)
`TesseraMap.properties: TMapProperties` (a .tres; `get_properties()` returns a shared default when
empty). Fields follow the porymap map header: place name key, show name, kind, floor, music and
volume, weather, dark, allow running, connections (`TMapConnection`: side as `TDir`, offset, map),
custom. `build()` applies `allow_running` to players (`TesseraPlayer.map_allows_running`); when the
map is in the tree it calls `TSave.map_started` and `TMapMusic.play_for`. Off-tree builds (network
previews) do neither. Modules extend `TMapProperties` for their own fields (one file per map) and
may override `resolve_music()`. Also place icon, place display mode, banner scene, weather fade,
screen effects, followers, sound effects (NoomEngine's map fields, mapping in
`docs/dev/MAP_PROPERTIES.md`). A map in the tree calls `TMapTravel.enter(map, entry)` after
`map_ready` (`TMapTravel.Entry`: `START`, `WARP`, `CONNECTION`, `CONTINUE`;
`TMapTravel.events().map_entered`); `TPlaceName` shows the place name banner from it and modules
hook their own arrivals (seasons). Details: `docs/user/MAP_PROPERTIES.md`, `docs/dev/MODULES.md`,
`docs/dev/PLACE_NAME.md`.

### Save (`save/`)
Static `TSave`, no autoload. Systems register a `TSaveSection` (`id`, `version`, `reset`, `write`,
`read`, `migrate`, `summary`); `TGameState` (`tessera.state`) is always registered. Sections no
system claims are kept and written back, so module saves load in builds without the module.
`TesseraMap.build()` calls `TSave.map_started(map)` before `map_ready` (clears map flags, applies a
pending Continue location). Details: `docs/dev/SAVE.md`.

### Game flags (`flags/`)
`TGameFlags` (static) describes values of `TGameState` by their script names: kinds `SWITCH`
(flag), `NUMBER` and `CHOICE` (variable), `TEXT` (text); `define_switch`, `define_number`,
`define_choice`, `define_text`, `define_section`; a default per definition that the project setting
`tessera/flags/<name>` overrides and that `TGameState` returns while the save has no value of its
own; `flag`, `number`, `text`, `value`, `set_value`, `reset`; `events()` (`changed(name, value)`,
`reloaded`). Runtime flag `FLAG_SYS_B_DASH` (running, on); modules add theirs from their boot
scripts. `TDebugFlags` is the debug menu entry. Details: `docs/dev/FLAGS.md`.

### Game shell (`screens/`, `settings/`, `audio/`, `ui/tessera_screen_host.gd`)
Game screens are scenes designed at 640x360 and shown through `TesseraScreenHost`, which scales
and centres them in any window. `TGameScreen` is their base, `TGameScreens` the stack and the
registry of the scene each screen id opens (`tessera/screens/<id>` overrides it per game).
`TGameBoot.ensure()` calls the `tessera_boot.gd` of every area and module, and their
`tessera_late_boot.gd`, which the loading screen compiles on a loader thread (`TGameBoot.load_late`)
(GAME_SHELL.md). `TStartMenu` holds the
entries of the in-game menu, `TSavePreviews` what a save shows before loading, `TSettings` the
player's options and `TAudio` the buses. `TGameQuit` (`quit/`, a node the runtime's boot puts on the
root) closes the game in order: it takes over the window's close and the back button
(`auto_accept_quit` off), emits `closing` (battles stop their simulator thread, the network waits for
its UPnP threads), leaves online sessions, pauses the tree, stops every sound and quits
`SETTLE_FRAMES` (3) frames later, so nothing is reported still in use at exit; games call
`TGameQuit.request_quit()` instead of `SceneTree.quit()`. Names and rules: `docs/dev/GAME_SHELL.md`.

## Multiplayer model

Every peer runs the same `TWorld`. Remote players are ordinary `TActor`s with `is_player`, so they
collide with NPCs under the same rules as everyone, and with each other unless
`players_pass_through` is on (the default), in which case players walk through players. The host's
value is authoritative: it travels in the handshake and every peer applies it to the worlds it
runs. One peer is the authority (the host). A local player checks
the move locally, starts it, and sends a step intent; the authority validates it against its own
world and broadcasts the accepted step, or tells the sender to roll back. Only step events travel the
network, not per-frame positions. Talks to NPCs go through the authority too: a client asks
(`MSG_TALK`), the authority pauses and turns the NPC on its world (the turn replicates like any
other) and answers ready or refused (`MSG_TALK_STATE`). Details in `docs/dev/NETWORKING.md`.

The app and games reach multiplayer through `TesseraNetwork` (`nodes/tessera_network.gd`), a node
in the map scene: `host_enet(port)`, `join_enet(address)`, `host_webrtc()`, `create_invite()`,
`join_webrtc()`, `submit_code(code)`, `leave()`, `local_peer_id() -> int`,
`player_display_name(peer_id) -> String`, `player_appearance_of(peer_id) -> String`,
`players_pass_through() -> bool` (the session's value while online, else
`configured_players_pass_through()`), exported `players_pass_through_mode`
(`TesseraNetwork.PassThrough`: `PROJECT_SETTING` (default, reads the project setting), `ON`, `OFF`;
what this peer sends when it hosts), exported
`player_name` and `player_appearance` (a `res://` sprite sheet path, empty = default), with signals
`status_changed`, `session_started` (once the local player is in the shared map),
`session_ended`, `session_failed` (connection, handshake, map refused by the host, or no map state
in time), `player_joined(peer_id, player_name)`, `player_left`,
`remote_player_spawned(peer_id, node)`, `remote_player_despawned`, `invite_code_ready`,
`upnp_finished`. The strings these signals carry are translated text; `last_reason` holds the
language-independent key of the last ending or failure (`TNetSession.REASON_LEFT`, ...). Names and appearances are sanitized on every peer (`TNetSession.sanitize_name`,
`sanitize_appearance`); remote nodes wear their player's appearance when it loads as a
`Texture2D`, else `remote_sheet`. The host only loads maps for clients from this map and the exported `shared_maps`. Arrivals from another map land on entry points: `Node2D` markers in the group `tessera_entry`. Remote player nodes are bound to existing actors with
`TesseraMap.attach_actor_node(node, actor)` / `detach_actor_node(node)`.

Multiplayer must work over the internet, not only on a LAN. Transports sit behind one interface:

- `ENet direct`: LAN or internet by public IP; the host maps its port with UPnP automatically when the
  router allows it. No server needed.
- `WebRTC`: NAT traversal with public STUN servers; the offer/answer is exchanged as a shareable
  invite code (copy/paste or system share) so no server is needed yet. Requires the `webrtc-native`
  GDExtension on desktop and mobile; the transport reports itself unavailable without it.
- Later: a signaling/matchmaking server replaces the manual invite code exchange and a TURN relay
  covers strict NATs. Both plug in as transports or signaling providers without touching game sync.

## 3D maps

`TesseraMap3D` (`addons/tessera_runtime/nodes/tessera_map_3d.gd`) extends `TesseraMap`, so the world,
the actors, the warps, `TMapTravel`, the scripts and `TFollowers` run on it unchanged. It differs in
two places:

- `build_grid()` makes the `TMapGrid` from a `TModelTerrain3D` (`addons/tessera_runtime/maps3d/`): one
  entry per cell with its height, whether it blocks and its behavior. Every cell is on the map's
  default elevation; heights are only for drawing, as in Black 2 / White 2, where the collision is
  flat.
- `build()` hides the map's 2D drawing and adds a `TMapView3D`, which each frame copies every
  `Sprite2D` a `TesseraActor` draws (sheet frame, surf mount, balloons) to a quad drawn by
  `t_actor_3d.gdshader`: a billboard anchored at the character's feet, snapped to screen pixels, with
  its depth taken from an upright plane so that it sorts with the models. The shadow
  (`TesseraActor.is_shadow`) is laid flat on the ground. The view's camera follows the first player
  with B2W2's field of view, pitch and distance.

The models are drawn with `TModelMaterial3D` (unshaded, nearest texels, vertex colors, the texture
wrap modes of the original, which glTF import loses and the terrain's `wraps` keeps).

`tools/maps/import_bw2_model_maps.py` writes the template's B2W2 maps from NoomEngine's extracted
data (`data/mapas3d/<zone>.json`, `graphics/bw2_campo`): pokebw2's terrain planes give the heights,
its tile types the collisions (flag 0x1), water (flag 0x2) and tall grass (classes 0x4 and 0x6).

The view also shows the step effects that stand on a cell (`TStepEffectSprite` without `turn`) and
whatever a child of a character draws in code, when that node has `view_picture()` (the balloon,
`TBw2WildEmote`). Figures are kept by instance id, since characters are freed by others (a network
player leaving).

`tools/maps/slice_bw2_map_pieces.py` cuts a zone's models along the cell grid into deduplicated
pieces (it reads the layout of `tools/maps/extract_bw2_tile_layout.py`), and
`tools/maps/make_bw2_piece_map.gd`, run inside a game project, makes the MeshLibrary and the
`<zone>_pieces.tscn` map: the model map's scene with two GridMaps under `Models`. Collisions and
heights stay the terrain's, so both maps play the same.

The screen effects are drawn over the screen in 2D. Their cloud shadows must lie on the ground, so
`TesseraScreenEffects` asks the map (`TesseraMap.has_ground_view`, `ground_view`): a 3D map answers
with the projective map from a screen pixel to the ground at the player's level (`TMapView3D.ground_view`,
the camera's ray through the pixel met with that level), which the shader uses instead of the 2D
camera's offset. The night lights of lamps and windows still use the 2D place.

Tests: `tests/run.sh test_map_3d test_followers_3d`. Not reproduced: effects that turn with the walker
(footprints), water reflections, name tags; the map editor does not open these maps.
