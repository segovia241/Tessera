# Event scripts (.pks)

The scripting language of maps, NPCs and events: Poryscript's language in `.pks` files, compiled
and run inside Godot. It is a port of NoomEngine's `addons/nova_script` (the user's previous
engine); scripts written for it compile unchanged. Code: `addons/tessera_runtime/script/`. Tests:
`tests/script/test_pks_compiler.gd`, `test_script_vm.gd`, `test_script_map.gd`. Guides for game
makers: `docs/user/SCRIPTING.md`, `docs/user/SCRIPTING_REFERENCE.md`.

## Pipeline

```
town.pks --TPksCompiler--> pokeemerald script assembly --TPksProgram--> instructions --TScriptContext--> commands
```

| Folder / file | Class | Role |
|---|---|---|
| `compiler/t_pks_token.gd` | `TPksToken` | Token types (token/token.go) |
| `compiler/t_pks_lexer.gd` | `TPksLexer` | Lexer (lexer/lexer.go) |
| `compiler/t_pks_ast.gd` | `TPksAst` | Syntax tree (ast/ast.go) |
| `compiler/t_pks_parser.gd` | `TPksParser` | Parser (parser/parser.go) |
| `compiler/t_pks_font_config.gd` | `TPksFontConfig` | `format()` and text replacements (parser/formattext.go) |
| `compiler/t_pks_emitter.gd` | `TPksEmitter` | Assembly output (emitter/) |
| `compiler/t_pks_compiler.gd` | `TPksCompiler` | `compile(source, options) -> {ok, output, error}` |
| `config/command_config.json`, `font_config.json` | | Poryscript's own files (autovar commands, fonts) |
| `config/constants.json` | | pokeemerald constants (`MSGBOX_*`, `DIR_*`, `B_OUTCOME_*`...) |
| `config/movements.json` | | The movement names of pokeemerald (only the names are used) |
| `runtime/t_pks_program.gd` | `TPksProgram` | Assembly to instructions and labels; texts, movements, marts, map scripts |
| `runtime/t_script.gd` | `TScript` | Static facade: programs, registries, values, flags and variables |
| `runtime/t_script_context.gd` | `TScriptContext` | The VM: one running script |
| `runtime/t_script_commands.gd` | `TScriptCommands` | The commands the runtime implements |
| `runtime/t_script_stubs.gd` | `TScriptStubs` | Commands that wait for a system to register them |
| `runtime/t_script_movement.gd` | `TScriptMovement` | Movement steps of `applymovement` |
| `nodes/tessera_map_scripts.gd` | `TesseraMapScripts` | Runs the scripts of a map |
| `nodes/tessera_event.gd` | `TesseraEvent` | Gives a character its script |
| `nodes/tessera_script_trigger.gd` | `TesseraScriptTrigger` | Cells that start a script |
| `screens/t_screen_script.gd` (runtime) | `TScreenScript` | `openscreen`, `nameplayer`, `namebox`, `placename`; registered by the script boot |
| `LICENSE_poryscript.md` | | Poryscript's MIT license (the compiler is a port) |

## Compiler

A function-by-function port of Poryscript (Go) that NoomEngine made, converted here to Tessera's
rules (explicit types, no comments, `T` prefix). Its output is Poryscript's, text for text:
`test_pks_compiler` compiles the 253 inputs of Poryscript's own tests in three configurations (759
cases, `tests/fixtures/script/pks_reference.json`, produced by the Go binary) and compares output
and error messages. Error texts are Poryscript's (`line N: ...`); `TPksProgram.from_source` and
`TScript.load_program` prefix the file (`res://maps/town.pks: line 12: ...`).

Known differences from the Go program, all inherited: no column numbers, no width lint in
`format()`, and the font list in one error is compared as a set. The syntax tree has reference
cycles (a `break` points at its loop), so each compilation leaves a few objects alive until exit;
programs are compiled once and cached, so it does not grow during play.

To take a change of Poryscript, edit the matching function, regenerate the reference with
NoomEngine's `tools/script/pks_reference` and run the test.

## Runtime

- `TScriptContext.tick()` runs instructions until a command waits, the script ends, or 4000
  instructions have run in the tick (a loop without waits cannot freeze the game). Calls nest 20
  deep, as `gScriptStack`. Reaching data (`.string`) ends the script.
- A command is `func(ctx: TScriptContext, args: PackedStringArray) -> Variant`. It returns null
  (go on), a `Callable` returning bool (called every tick until true) or `TScriptContext.STOP`.
  Arguments arrive as text; each command reads them with `TScript.value` (numbers, constants,
  variables, expressions), `TScript.raw_value` (the same without reading variables),
  `TScriptCommands.text_of` (a text label) or `TScriptCommands.object_of` (a character).
- Errors at run time (`ctx.fail`) are warnings with file and line (`town.pks:14: ...`), kept in
  `ctx.error`; the script goes on with the next instruction.
- `immediate` contexts (map scripts on load) run to the end at once: waits are skipped and message,
  movement and sound commands do nothing.

### Adding a command

In the runtime (a command every game has): add a static function to `TScriptCommands`, list it in
the table of `register_all`, add a case to `test_script_vm` and a row to
`docs/user/SCRIPTING_REFERENCE.md`. If it leaves a result in `VAR_RESULT` and should work inside
`if (...)`, add it to `config/command_config.json`.

In a module or a game (items, party, battles): from its `tessera_boot.gd`,

```gdscript
static func boot() -> void:
	TScript.register("giveitem", TBagScript.give_item)
	TScript.register_special("HealPlayerParty", TPartyScript.heal)
```

`register` replaces a stub or a runtime command of the same name. Register static functions, not
lambdas: Godot 4.7 can free twice, at exit, a lambda of one script kept in a static variable of
another (seen in NoomEngine and again in this test suite, which unregisters its lambdas).
Movement steps are added with `TScriptMovement.register`, constants with
`TScript.register_constant`, variables backed by code with `TScript.register_var`.

The compiler needs no change for a new command: Poryscript does not know commands and passes them
through.

## Flags and variables

Kept in `TSave.state()` (`TGameState`), so they are saved with the game:

| Script name | Stored as |
|---|---|
| `FLAG_X` | `TGameState` flag `FLAG_X` |
| `FLAG_TEMP_X` | `TGameState` map flag (cleared by `TSave.map_started`) |
| `VAR_X` | `TGameState` variable `VAR_X`, 16 bits unsigned |
| `VAR_TEMP_X` | memory, cleared when a `TesseraMapScripts` starts |
| `VAR_RESULT` (`0x800D`), `VAR_0x8000`..`VAR_0x8015`, `VAR_FACING`, `VAR_LAST_TALKED` | memory |
| `0x4000`..`0x40FF` | `TGameState` variable `VAR_0x40XX` |
| `defeated(TRAINER_X)` | `TGameState` flag `trainer:TRAINER_X` |
| `STR_VAR_1`..`3` | `TMessage` text buffers, memory |
| `TEXT_X` (`setstringvar`, `bufferstringvar`, `{TEXT_X}`) | `TGameState` text `TEXT_X` |

A name defined in `TGameFlags` that the save never set reads as its default (`docs/dev/FLAGS.md`).

## Map integration

No change was made to `TesseraMap` or `TesseraActor`: the three nodes hook onto signals.

- `TesseraMapScripts` finds its map (the nearest `TesseraMap` above it) and waits for `map_ready`.
  Then it clears `VAR_TEMP_*`, collects the `TesseraEvent`s and `TesseraScriptTrigger`s under the
  map, takes off the map the characters whose `event_flag` is set, runs
  `MAP_SCRIPT_ON_TRANSITION` and `MAP_SCRIPT_ON_LOAD` at once, and keeps the rows of
  `MAP_SCRIPT_ON_FRAME_TABLE`. It ticks its contexts in `_physics_process` when the map's
  `auto_tick` is on (after the map's own tick, being below it in the tree); call `tick()` yourself
  otherwise.
- **Talking.** On `TesseraMap.actor_interacted`, when the target has an event with a script or a
  message, it begins a talk session (`map.begin_talk`); on `TTalk.started` it starts the script with
  the target and the session. It does not connect to `TesseraMap.talk_started`, so characters
  without an event still do not stop or turn. The session pauses the other characters and turns
  the target as `docs/dev/CORE.md` describes; `release` (or the end of the script) ends it.
- **Locking.** A context locks the local player's `TPlayerController` with itself as owner from
  its start until it is disposed, one tick after it ends, so the press that closed the last
  message cannot start the talk again. `lock`/`lockall` also pause the controllers of the other
  characters (only those not already paused), and `release` unpauses what the script paused.
- **Triggers.** On `TWorld.step_finished` of the local player, the first trigger covering the cell
  that can run starts its script, unless a warp is already travelling.
- **Frame table.** Each tick with no script running, no screen open, no travel and the player
  unlocked, the first row whose variable equals its value starts.
- A map whose events exist but that has no `TesseraMapScripts` gets one (added deferred by
  `TesseraEvent._ready`), with no script file: its events must name their file
  (`res://file.pks:Label`).
- A character added while the map runs (a follower) gives its `TesseraEvent` to the map's scripts
  itself (`TesseraMapScripts.add_event`), so talking to it works.
- `removeobject` unregisters the actor node from the map (`unregister_actor_node`), hides it and
  sets its flag; `addobject` registers it again where it stands.

## What differs from NoomEngine, and why

| NoomEngine | Tessera | Why |
|---|---|---|
| `NovaScript`, `PksScriptContext`, `PksCommands` | `TScript`, `TScriptContext`, `TScriptCommands` | English names, `T` prefix |
| `register_command(name, handler)` | `register(name, handler)` | The name the brief asked for |
| Commands for items, party, battles, shops, weather, seasons, camera built in | Stubs until a system registers them | The runtime must not know the Pokémon module |
| Flags in `PlayerData.flags` with `flag:`/`var:` prefixes | `TGameState` flags, map flags and variables | Tessera's save |
| The script is a task of `RpgMap` | A node (`TesseraMapScripts`) ticks contexts | No change to `TesseraMap` |
| `script_file` on the map, `script_label` / `local_id` / `event_flag` on `ObjectEvent` | The same fields on `TesseraMapScripts` and `TesseraEvent` (a child of the actor) | No change to `TesseraMap` or `TesseraActor` |
| `RpgCoordEvent` | `TesseraScriptTrigger` | English name |
| Movement actions are pokeemerald's 159 `MOVEMENT_ACTION_*` | Steps are carried out with `TMotion`; those without a counterpart do nothing | Tessera's grid has its own motions |
| A battle saves the script and resumes it after a scene change (`pending`) | Not ported | Battles belong to the module; a command can wait with a Callable while a battle screen is open |
| Texts in Spanish inside the addon ("Sí", "No", item messages) | `MESSAGE_YES`, `MESSAGE_NO` keys; script texts that are a translation key are translated | Tessera's translation rule |
| `msgbox` after Yes/No closes the box | Same | Kept so NoomEngine scripts behave the same |
| `WEATHER_*`, `SEASON_*` are read as numbers by the addon | Unknown names count as 0 with a warning until a module registers constants | They belong to systems outside the runtime |
| `VAR_MECANICA_*` map to battle mechanics | Ordinary variables; a module can back them with `register_var` | Same reason |
| `warp(MAP, X, Y)` through `RpgMapTravel.start_script_warp` | `TMapTravel.travel`, then the player is placed on the cell when the travel arrives | `TMapTravel` only knows named warps |
| `fadeoutbgm`/`fadeinbgm` through `RpgMusic` | A tween on the volume of `TMapMusic`'s player node | `TMapMusic` has no fade |

## Not done or not verified

- Multiplayer: scripts run on the peer that talks; what a script changes in the world (removed
  objects, forced steps) was not tested between peers.
- The event camera (`camera*`), emotes, field effects, weather, seasons and respawn points have no
  system yet: stubs.
- Triggers run after the map's warp check, not before as in pokeemerald (signal order).
- `waitmovement(0)` waits for every moving character, as in NoomEngine (pokeemerald waits for the
  last one moved).
- Resuming a script after a scene change (battles in another scene) is not ported.
- `.pks` files are read with `FileAccess`: an exported game must include them (export filter
  `*.pks`). An import plugin that compiles them at import time is not written.
