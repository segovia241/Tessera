# pokebw2 roadmap

## Introduction

**Goal.** Make the optional `pokebw2` module able to build Pokémon fangames whose rules match Pokémon Black 2 / White 2. That covers the field, encounters, battle, data and menus. The generic `rpg` module gets every system a non-Pokémon RPG also needs: maps, warps, events, scripts, messages, menus and saving.

**Scope.** BW2 mechanics, as the decompilation at `../pokebw2` shows them, rebuilt in GDScript on Tessera's grid core. Tessera is a 2D tile engine, but BW2's field is 3D: map models, height chunks and a 3D camera. Field fidelity therefore means grid rules, timings, odds and formulas, not rendering.

**Legal note.** Tessera and its `pokebw2` module ship **no Nintendo / Game Freak / Creatures assets or copyrighted data**: no sprites, models, music, cries, text, species/move/item tables, trainer parties, maps or scripts. The module provides systems, data formats, editors and importers. Game makers bring their own data and art. Formulas and rules are reimplemented from reading the decomp, not copied as data. Two other projects are not sources for shipped content:
- `../pokebw2/res/` holds JSON extracted from the ROM. Read its schemas for record shapes; never copy its data.
- NoomEngine's template ships BW2-extracted graphics and Showdown dex data. Port only its logic, rewritten.

**How to read the list.**
- Task IDs are `M<milestone>-<n>` (gameplay), `E-<n>` (editor/app) and `X-<n>` (cross-cutting).
- Tags:
  - `rpg`: generic, goes under `addons/tessera_runtime/` or `app/`.
  - `bw2`: the `pokebw2` module, under `addons/tessera_pokebw2/`, `app/modules/pokebw2/` or `templates/pokebw2/`.
- Priority:
  - `MUST`: needed for a basic fangame.
  - `NICE`: expected in a full game.
  - `EXTRA`: BW2-specific content most fangames can skip.
- Every task has these fields:
  - **bw2**: pokebw2 source (overlay/file/function).
  - **Nova**: NoomEngine counterpart, if any.
  - **deps**: tasks it needs first.
  - **area**: `core`, `nodes`, `net`, `ui`, `app`, `data/tools` or `test`.
  - **size**: S (≤2 days), M (≤1 week), L (≤3 weeks), XL (more).
  - **test**: acceptance criteria and how fidelity is checked.
- Paths: pokebw2 paths are relative to `../pokebw2/`, Nova paths to `../NoomEngine/` (`tpl/` = `_templates/project_base/`).
- "location not found" means I did not find a source for it.

## Milestones

| Milestone | Goal | Playable result | Main tasks |
|---|---|---|---|
| M0 Foundations | Module skeleton, game state, data formats, RNG, fidelity harness | The `rpg` demo runs from a Pokémon-template project; isolation test green | M0-01..06 |
| M1 Walk between maps and talk | Generic RPG world loop | Town + route + interior: doors, connections, NPCs with dialogue and choices, signs, cutscene camera, music, save and continue | M1-01..15 |
| M2 Catch and fight | Pokémon data, single battles, wild encounters | Get a starter, walk in grass, fight and catch wild Pokémon, level up, heal at a Center, black out | M2-01..21 |
| M3 Trainers, items and a gym | The town loop | Trainers that spot you, bag, marts, PC, Pokédex, summary, evolution, field moves, a gym badge | M3-01..21 |
| M4 A complete adventure | Full battle coverage and world systems | A full-length game: doubles, all moves/abilities/items, weather, seasons, day/night, fishing, daycare, Fly, Hall of Fame, credits | M4-01..21 |
| M5 Link play | Pokémon features over Tessera multiplayer | Link battles and trades between players, lobby, replays | M5-01..08 |
| M6 BW2 extras | BW2-specific facilities and side content | Hidden Grottoes, Medals, Join Avenue, PWT, Subway, Musical, etc., each optional | M6-01..15 |

---

## M0 Foundations

- [ ] **M0-01 pokebw2 module skeleton** `bw2` `MUST` (2026-11-29: folders `addons/tessera_pokebw2`, `app/modules/pokebw2`, `templates/pokebw2` and `tests/app/test_modules_isolation.gd` exist; the two app export presets do not, `export_presets.cfg` has only Android): create the module folders, export presets and an empty app module.
  - bw2: none · Nova: `scripts/nova_project_manager.gd`, `_templates/` (template archive) · deps: none · area: app, data/tools · size: S
  - test: `tests/app/test_modules_isolation.gd` (planned in MODULES.md) scans `rpg` sources for `pokebw2` references; both exports (`Tessera RPG`, `Tessera RPG + pokebw2`) build; deleting the module folders leaves `rpg` tests green.
- [x] **M0-02 Game state store** (done: flags, vars and map flags in `TGameState`; script-local `VAR_0x8000`-`VAR_0x8015`, `VAR_RESULT`, `FLAG_TEMP_*`/`VAR_TEMP_*` in `TScript`) `rpg` `MUST`: flags, saved vars, per-script temporary work and per-map temporary flags.
  - bw2: `src/system/event_work.c`, `include/save/event_work.h`; work IDs `0x4000+` saved, `0x8000+` script-local (`docs/scripts.md`); `generated/flags.txt`, `generated/vars.txt` · Nova: `addons/nova_rpg/game/game_flags.gd`, `player_data.gd` · deps: none · area: core · size: S
  - test: set/get/clear; names map to ids; temporary flags reset on map load; serialize roundtrip.
- [ ] **M0-03 Data registry and record formats** `rpg` (+`bw2` schemas) `MUST` (2026-11-29: registries per system only: `TItems`, Showdown's `BattleDex`, `TBw2SpeciesData`; no shared registry with JSON/CSV loaders and schema validation): typed Godot `Resource` classes with stable string ids (`&"potion"`), a registry keyed by id, and loaders for JSON and CSV.
  - bw2: record shapes in `res/moves/move.schema.json`, `res/items/item.schema.json`, `res/pokemon/species.schema.json`, `res/trainers/...`, `res/field/encounters/encounters.schema.json`, `res/field/zones/zone.schema.json`, `res/field/events/events.schema.json` (read schemas only) · Nova: `addons/nova_battle/data/battle_dex*.gd`, `battle_dex_schema.gd` · deps: none · area: core, data/tools · size: M
  - test: JSON schema validation per record type; unknown fields warn; ids are stable across reorder; data loads lazily (see X-03).
- [ ] **M0-04 Deterministic RNG library** `rpg` `MUST` (2026-11-29: the NitroSDK LCG exists only inside `TBw2EncounterRandom`; battles use Showdown's `BattlePRNG`; no shared `TRandom`, no Mersenne Twister): `TRandom` streams with BW2's two generators.
  - The NitroSDK LCG: `x = x*0x5D588B656C078965 + 0x269EC3` (64-bit); output `x>>32`, or `((x>>32)*max)>>32`.
  - The Mersenne Twister.
  - bw2: `lib/nitro/include/nitro/math.h` (`MATH_InitRand32`, `MATH_Rand32`), `src/system/gfl_use.c` (`GFL_RandomLC`, `GFL_RandomLCAlt`, `GFL_RandomInit`, `GFL_RandomMT`), `include/gfl/random.h` (`GFL_RandomMTRange`) · Nova: `addons/nova_battle/sim/battle_prng.gd` (Showdown "gen5" LCG), `addons/nova_rpg/rpg_random.gd` (emerald LCG) · deps: none · area: core · size: S
  - test: golden sequences for given seeds (computed from the header formulas); 64-bit wraparound correct in GDScript ints; no allocation per call.
- [ ] **M0-05 Fidelity test harness** `bw2` `MUST` (2026-11-29: seeded vectors only for encounters, `tests/pokebw2/test_wild_encounters.gd`; no golden-vector harness or clang generator): `tests/pokebw2/` with numeric golden vectors.
  - Inputs are synthetic (no game data).
  - A dev-only generator compiles pure decomp functions with host clang (e.g. `src/ov167/btl_calc.c` `CalcBaseDamage`, `GetBoostFromStatStage`, `BtlCalc_ApplyAccuracyStage`) and writes vectors.
  - bw2: `src/ov167/btl_calc.c`, `src/system/poke_tool.c` · Nova: `tests/` (compares against Showdown) · deps: M0-04 · area: test, data/tools · size: M
  - test: harness runs headless via `tests/run.sh`; vectors are plain numbers; the generator lives outside the shipped tree (see Q10).
- [x] **M0-06 Extension registries `rpg` needs for modules** (done: `TScript.register`/`register_stub`, `TStartMenu.register`, `TSave.register_section`, `TTitleMenu.register`, `TGameScreens.register`, `TBehavior.register`, `TDebugMenu.register`, `TItemUse.register`; map properties extended by `TBw2MapProperties`; field events by `TBw2FieldEvents`) `rpg` `MUST`: registries for script commands, start-menu entries, save sections, field-event providers (encounters, trainer sight), map-property keys and battle-start hooks.
  - bw2: `src/ov036/fieldmap_event.c` (`FieldEventProvider_Grid`); script plugins (`docs/scripts.md`, `SCRIPT_PLUGIN_TABLE` in ov012) · Nova: `NovaScript.register_screen` · deps: none · area: core, nodes · size: M
  - test: a fixture module registers one of each; `rpg` code never names `pokebw2`; documented in ARCHITECTURE.md.

## M1 Walk between maps and talk

- [x] **M1-01 Map registry and map changes** (done: `TMapTravel`; `tests/core/test_map_travel.gd`, `tests/net/test_net_map_change.gd`) `rpg` `MUST`: load and unload map scenes while keeping player state, spawn at an entry, fade out and in, and lock input during the change.
  - bw2: `src/ov035/event_mapchange.c` (`EventMapChange_CreateGrid`, `EventMapChangeCore_Create`), `src/ov036/field_transition.c`, `src/ov036/field_fade.c` · Nova: `addons/nova_rpg/rpg_map_travel.gd` · deps: M0-02 · area: nodes, core · size: M
  - test: change map keeps party/flags; arrival cell and facing exact; no leaked nodes after 100 changes; works with `TesseraNetwork` rooms (existing `tessera_entry`, `shared_maps`).
- [ ] **M1-02 Warps and doors** `rpg` `MUST` (2026-11-29: doors, stairs and arrow warps work, `TWarp`, `TMapWarps`, `TesseraWarp`, `tests/core/test_stair_warps.gd`, `test_arrow_warps.gd`; fades use pokeemerald's timing, not `event_entrance_effect.c`): a warp event names a destination map and warp index.
  - Kinds: door (open animation, step in, fade), step-on (stairs, mats, holes), and exit-by-direction.
  - bw2: zone `warps` (`docs/data.md` "Zone events", 20 bytes each), `EventMapChangeWarp_CreateFromEntity`, `src/ov036/event_entrance_effect.c`, `src/ov012/building_enter_effect.c`, `src/ov036/entrance_camera.c` · Nova: `addons/nova_rpg/rpg_warp.gd`, `tests/test_warps3d_bw2.gd` · deps: M1-01, M1-04 · area: nodes, core · size: M
  - test: every warp round-trips to its pair; door sequence frame counts follow `event_entrance_effect.c`; the host validates the destination (allow-list exists).
- [ ] **M1-03 Seamless overworld** `rpg` `MUST` (2026-11-29: pokeemerald-style connections stream without a fade, `TMapNeighbors`, `TMapStream`, `TMapConnection`, `tests/app/test_map_connections.gd`; place name, weather and followers follow the crossing; no BW2 map matrix or chunks): neighbouring maps stream in without a fade. The zone changes as you walk: music, place name, encounter table, weather.
  - BW2 uses one map matrix of chunks with zones inside, not emerald-style connections. Recommend a chunked world plus connections as the editor-facing form.
  - bw2: `src/ov012/map_matrix.c`, `src/ov012/zone_change.c`, `src/system/zonedata.c`, `res/field/matrices` format (`docs/data.md` "Map matrices") · Nova: `addons/nova_rpg/rpg_map_connection.gd` · deps: M1-01 · area: core, nodes, net · size: L
  - test: crossing a seam triggers exactly one zone change; collision and occupancy work across the seam; peers in adjacent zones see each other; frame time stable while streaming (X-03).
- [ ] **M1-04 Map event data model** `rpg` `MUST` (2026-11-29: NPCs with a spawn flag `TesseraEvent.event_flag`, coord triggers `TesseraScriptTrigger`, map scripts `TesseraMapScripts`; signs with a facing condition not found; triggers run after the warp check, not before): the per-map event types.
  - Background events (signs, with a facing condition).
  - NPC records: model, movement type, event type, spawn flag, script.
  - Triggers: coord events with a var/value condition.
  - Map scripts: on load, on enter, on frame, conditional on vars.
  - bw2: `docs/data.md` "Zone events" (bg 20 B, NPC 36 B, warp 20 B, trigger 22 B), `include/field/zone.h`, `src/ov012/eventdata_system.c`, `src/ov036/fieldmap_event.c` (`FieldEventProvider_Grid`, `CheckTriggerScrEvent`, `CheckReserveEventScriptCall`) · Nova: `addons/nova_rpg/rpg_coord_event.gd`, `object_event.gd`, `main/Tool/editor_mapas/nucleo/eventos/` · deps: M0-02, M0-06 · area: core, nodes · size: M
  - test: per-step check order matches `FieldEventProvider_Grid` (reserved script, then talk, then trigger, ...: read the function and encode it); NPCs with a set spawn flag don't spawn; map scripts run in table order.
- [ ] **M1-05 Script VM and language** `rpg` `MUST` (2026-11-29: Poryscript `.pks` compiler `TPksLexer`/`TPksParser`/`TPksCompiler` and the `TScript` VM with a command registry, `tests/script/test_pks_compiler.gd`, `test_script_vm.gd`; missing: resuming a script after a scene change, a per-tick instruction budget, an import plugin for `.pks`): a compiled script format and VM.
  - Several VMs at once (supervisor), a compare stack and jumps, and waits counted in 60 Hz ticks.
  - The authoring language is decided in Q3.
  - bw2: `src/system/vm.c` (`VM_Run`), `src/ov012/script_sys.c` (`EventScriptCall_Create`, `FieldScriptSupervisor_Update`, `FieldScriptSupervisor_AddVM`), `src/ov012/scrcmd_vm.c`, `scrcmd_work.c`, `script_work.c`; `docs/scripts.md` "Field scripts" (`VMStackPush`, `VMStackCmp`, `VMJumpIf`) · Nova: `addons/nova_script/` (`compiler/pks_*.gd`, `runtime/nova_script.gd`, `pks_commands.gd`, ~90 commands; `docs/SCRIPTING.md`) · deps: M0-02, M0-06 · area: core, data/tools · size: L
  - test: compiler errors carry file and line; deterministic tick counts; modules register commands (BW2 plugins from ID 1000); a script cannot run away (instruction budget per tick).
- [x] **M1-06 Base script commands** (done: `TScriptCommands`, about 86 handlers; movement `TScriptMovement`; camera `TCutsceneCamera`; the module replaces the stubs of `TScriptStubs`: `givemon`, battles, `pokemart`, `setrespawn`, `emote`, cries) `rpg` `MUST`: the core command set.
  - Flags/vars, call/goto, wait, lock/release (uses `TPlayerController.lock(owner)`), face, movement scripts (actor command lists), add/remove/show/hide object, warp, fade, music/SE/fanfare, special call.
  - bw2: `src/ov036/scrcmd_field_actor.c`, `src/ov012/scrcmd_actor_move.c`, `src/ov036/field_actor_acmd.c`, `scrcmd_fade.c`, `scrcmd_mapchange.c`, `scrcmd_sound.c`, `scrcmd_misc.c`, `scrcmd_field.c` (all ov036) · Nova: `pks_commands.gd`, `docs/SCRIPTING_REFERENCIA.md` · deps: M1-05 · area: core, nodes · size: L
  - test: movement commands use `TMotion` speeds and emit `step_started` (so they replicate); each command has a headless test.
- [ ] **M1-07 Message box** `rpg` `MUST` (2026-11-29: `TMessage` with styles, `TBw2MessageStyle`, text speed, placeholders, `tests/script/test_message_box.gd`; missing: the tail toward the speaker, auto-scroll, a sign frame of its own): talk window with a tail toward the speaker, plus sign/info styles.
  - Text speed setting, wait-for-button and scroll codes, named placeholders, A/B/touch to advance, HD and pixel modes.
  - bw2: `src/ov036/talkmsgwin.c` (`TalkMsgWinSys_Create`, `TalkMsgWin_Open`), `src/ov036/field_msgbg.c`, `src/system/printsys.c`, `src/system/text_speed.c`, `src/system/wordset.c`, `src/ov036/scrcmd_msg.c`; control codes in `docs/data.md` "Text" (`{be01}` waits and scrolls) · Nova: `addons/nova_rpg/rpg_message_box.gd`, `mensajes/estilo_mensaje_bw2.gd`, `docs/MENSAJES.md` · deps: M1-05 · area: ui · size: M
  - test: characters per tick for each text speed equal `text_speed.c`; text comes only from `game.csv` keys; fits at phone width; no per-frame allocation while printing.
- [ ] **M1-08 Choice menus** `rpg` `MUST` (2026-11-29: `yesnobox`, `multichoice`, `multichoicedefault` with `TMessageChoice`; no number picker for scripts, only the shop's `TBw2QuantityScreen`): yes/no, multichoice list, number picker; B cancels where allowed.
  - bw2: `src/ov139/yesno_menu.c`, `src/ov036/scrcmd_menu.c`, `src/system/bmp_menulist.c` · Nova: `addons/nova_script/runtime/pks_choice_box.gd` · deps: M1-07 · area: ui · size: S
  - test: keyboard, pad and touch; result lands in a script var; cursor memory per menu if configured.
- [ ] **M1-09 Signs and interactables** `rpg` `MUST` (2026-11-29: talking and reach through `TTalk`/`TWorld.interact`, `tests/core/test_interaction.gd`; reading a sign only from its allowed facing not found): background events read only from the allowed facing; objects with no sprite; uses the existing `counter` reach-over.
  - bw2: bg_events `direction` / `condition` fields (`docs/data.md` "Zone events") · Nova: none · deps: M1-04, M1-07 · area: core, nodes · size: S
  - test: a sign facing up cannot be read from the side; interaction reach equals `TWorld.interact`.
- [ ] **M1-10 Cutscene camera and emotes** `rpg` `MUST` (2026-11-29: `TCutsceneCamera` takes the camera, glides to a cell, gives it back and shakes, `camerashake`; `emote` comes from the module, `TBw2WildEmote`; which bubbles exist not checked): camera detach / pan to cell / return / shake, and emote bubbles (!, ?, ...).
  - bw2: `src/ov036/scrcmd_camera.c`, `field_camera.c`, `fieldmap_tcb_camera_zoom.c`, `fldeff_emotion_bubble.c` · Nova: `addons/nova_rpg/rpg_event_camera.gd`, `rpg_field_camera.gd`, `docs/FIELD_CAMERA.md` · deps: M1-06 · area: nodes · size: M
  - test: pan duration in ticks as scripted; camera returns exactly to the player; works in HD SubViewport.
- [ ] **M1-11 Map music and sound** `rpg` `MUST` (2026-11-29: music per map with pause, `TMapMusic`, and volume buses, `TAudio`; no BGM stack push/pop, cross-fade or fanfare that pauses the BGM): BGM per map (with variants), push/pop, cross-fade, fanfares that pause BGM, SE, and volume buses.
  - bw2: zone header `bgm` (per season possible, `zone.schema.json`), `src/system/field_sound.c`, `field_sound_system.c`, `snd_bgm_stack.c`, `bgm_info.c`, `src/ov036/scrcmd_sound.c` · Nova: `addons/nova_rpg/rpg_music.gd`, `rpg_music_track.gd` · deps: M1-01 · area: nodes · size: M
  - test: entering a zone with the same BGM does not restart it; fanfare resumes BGM at the same position.
- [x] **M1-12 Place-name popup** (done: `docs/dev/PLACE_NAME.md`; `TPlaceName`, `TBw2PlaceNamePopup`, `tests/ui/test_place_name.gd`, `tests/pokebw2/test_bw2_place_name.gd`) `rpg` `NICE`: banner on zone entry, interrupted by another zone change.
  - bw2: `src/ov036/field_place_name.c`, `place_name_letter.c` · Nova: `addons/nova_rpg/rpg_map_name_popup.gd`, `docs/NOMBRE_LUGAR.md` · deps: M1-03 · area: ui · size: S
  - test: shows once per zone change; translated name from the game CSV.
- [x] **M1-13 Save and load v1** (done: `TSave`, sections, backup, migration, kept module data, Continue location; save screen `TSaveScreen` with `TSavePreviews`, `tests/ui/test_save_screen.gd`; saving on app pause is not BW2 and not done) `rpg` `MUST`: one or more slots; sections registered by systems (M0-06); flags/vars, map, cell, facing, playtime; "Continue".
  - bw2: `src/system/save_control.c` (`SaveControl_StartSave`, `SaveControl_ContinueSave`), `save_table.c`, `src/ov012/event_save.c`, `src/ov087/report.c`, `src/system/playtime.c` · Nova: `tpl/scripts/system/game_state.gd`, `tpl/scripts/ui/save/save_screen.gd` · deps: M0-02, X-01 · area: core, ui · size: M
  - test: roundtrip; loading an older version fixture migrates; a truncated file falls back to the backup; save on mobile app pause.
- [x] **M1-14 Title, new game, continue** (done: `docs/dev/TITLE.md`; `TTitleScreen`, `TTitleMenu`, the module's intro `TBw2IntroScreen`, `tests/ui/test_title.gd`, `test_title_menu.gd`) `rpg` `MUST`: title screen, Continue / New Game / Options menu, game-defined new-game script.
  - bw2: `src/ov162/title.c`, `startmenu.c`, `game_start.c`, `src/ov279/new_game.c` · Nova: `tpl/scripts/system/title_screen.gd`, `start_menu/` · deps: M1-13 · area: ui · size: S
  - test: Continue hidden without a save; New Game runs the project's start script.
- [x] **M1-15 Events in multiplayer** `rpg` `MUST` (2026-11-30: each player plays their own game, `TesseraNetwork.separate_games`: characters, events, items and trainers are each game's own and the other players are ghosts, `TActor.ghost`, checked against the map only by the host; `tests/net/test_net_ghosts.gd`. The shared world stays as an option): decide which state belongs to a player and which to the shared world.
  - Story flags are per player, world objects can be per world.
  - The host locks an NPC while someone talks to it.
  - NPC script movement is driven by the host (scripted turns are already replicated).
  - Warps are validated by the host.
  - bw2: none (BW2 field is single-player; `src/ov036/field_comm_actor.c` shows remote players only) · Nova: none · deps: M1-04..06 · area: net · size: M
  - test: two loopback peers talk to the same NPC (second waits or is refused); a client cannot force a warp the host rejects; a new channel id ≥ 32 for event messages.

## M2 Catch and fight

- [ ] **M2-01 Species data** `bw2` `MUST` (2026-11-29: species come from Showdown's gen 9 dex, `BattleDex`/`BattleSpecies`, plus `TBw2SpeciesData`; no BW2 personal records, schema or importer; forms use the base species' catch rate and experience): base stats, types, abilities (two plus hidden), gender ratio, growth rate, EV yield, catch rate, base exp, egg groups, forms, level-up learnset, TM/tutor compatibility, evolutions, egg moves.
  - bw2: `src/system/poke_personal.c` (`PML_PersonalGetParam`, `PML_PersonalFetchBW2`, `PML_LearnsetLvUpLoad`), `res/pokemon/species.schema.json` (0x4C record + 4 archives) · Nova: `addons/nova_battle/data/battle_species.gd`, `battle_dex.gd` · deps: M0-03 · area: data/tools, core · size: M
  - test: schema validates; importer round-trips a synthetic species; forms resolve like `PML_PersonalGetDatID`.
- [x] **M2-02 Pokémon instance** (done: `docs/dev/pokebw2/PARTY.md`; `TPokemon`; the golden vectors for shiny, gender and nature were not found) `bw2` `MUST`: box and party forms.
  - PID, trainer IDs, IVs, EVs, nature, ability slot (and hidden), gender, shiny, friendship, moves/PP/PP-ups, held item, status, met data, ball, nickname flag, egg flag.
  - bw2: `src/system/poke_tool.c` (`PML_CreatePkm`, `PokeParty_CreatePkm`, `PML_UtilPIDIsRare`, `getGenderValue`, `getPkmAbilSlotNumber`, `PML_UtilPkmSetDefaultMoves`), `src/system/pml_met_data.c`, `poke_friendship.c` · Nova: `addons/nova_rpg/game/party_pokemon.gd` · deps: M2-01, M0-04 · area: core · size: L
  - test: golden vectors for shiny, gender and nature from given PIDs/IDs; default moves equal the last four level-up moves ≤ level.
- [x] **M2-03 Stats and growth** (done: `TPokemonGrowth`, `party/data/growth_rates.json`; the 1..100 vectors were not found) `bw2` `MUST`: stat formula, nature ×1.1/×0.9, six exp groups, level from exp.
  - bw2: `src/system/poke_tool.c` (`PokeParty_RecalcStatsCore`, `isStatAdjustedForNature`, `getExpForPkm`) · Nova: `game/growth_rate.gd`, `exp_rules.gd` · deps: M2-02 · area: core · size: S
  - test: golden vectors over levels 1..100 and all natures (formula compiled from decomp).
- [ ] **M2-04 Moves and type chart** `bw2` `MUST` (2026-11-29: moves and types are Showdown's gen 9, Fairy included; no Gen 5 chart and no option for it, Q2): move record (type, category, power, accuracy, PP, priority, target, flags, effect, inflicted condition and chance, stat changes) and an 18-type chart without Fairy (Gen 5).
  - bw2: `res/moves/move.schema.json` (0x24 bytes, `PML_MoveGetParamCore`), `src/system/move_tool.c`, `src/ov167/poke_type_pair.c`, `btl_calc.c` (`GetTypeEffectiveness`, `BtlCalc_GetTypePairEffectiveness`) · Nova: `addons/nova_battle/data/battle_move.gd`, `battle_type.gd` · deps: M0-03 · area: core, data/tools · size: M
  - test: chart multipliers match `GetTypeEffectivenessMultiplier` for every pair; whether there is a Fairy column is configurable (Q2).
- [x] **M2-05 Party container** (done: `TParty`, `TPartySection`, `TPokemonBoxes`, `tests/pokebw2/party/`) `bw2` `MUST`: six slots, reorder, first able Pokémon, heal all.
  - bw2: `src/system/pokeparty.c`, `poke_recover.c` · Nova: `player_data.gd` · deps: M2-02 · area: core · size: S
  - test: unit tests; save section roundtrip.
- [x] **M2-06 Battle architecture** (done: `docs/dev/pokebw2/BATTLE.md`; `TBattleSession`, `TBattleClient`, `TBattleBackend`, `TBattleRequest`, `TBattleRecord`, `TBattleNet`; the backend is the Showdown port `TShowdownEngine`, not BW2's server) `bw2` `MUST`: battle setup record, a server that owns rules and RNG, clients per side that choose actions, adapters that carry messages. BW2's own split maps directly onto Tessera's host authority.
  - bw2: `src/system/btl_setup.c`, `src/ov167/btl_main.c` (seeds `BtlCalc_Init`), `btl_server.c`, `btl_client.c`, `btl_adapter.c`, `btl_server_cmd.c`, `btl_net.c` · Nova: `addons/nova_battle/sim/` (Showdown port, protocol text lines) · deps: M0-04, M2-02, M2-04 · area: core · size: L
  - test: a battle runs headless with scripted inputs; same seed + inputs gives the same command stream; the server has no UI dependency.
- [ ] **M2-07 Battle server, singles** `bw2` `MUST` (2026-11-29: the whole turn loop runs in the Showdown port, gen 9 rules, `docs/dev/pokebw2/BATTLE_PORT.md`, 524/524 battles equal to Showdown; escape is BW2's, `TBw2Escape`; BW2's own order, damage, crit and accuracy formulas from `btl_server_flow.c` are not ported): the full turn loop.
  - Action order (priority, then speed, then random tie).
  - Move execution, accuracy and evasion stages, crit stages, damage, PP, status, faint, switching, flee, end-of-turn.
  - bw2: `src/ov167/btl_server_flow.c` (`ActionOrder_Build`, `ActionOrder_Sort`, `ActionOrder_MakeKey`, `ServerEvent_CalcDamage` → `CalcBaseDamage`, `ServerControl_DamageListCore`, `ClampDamageToHP`), `btl_calc.c` (`GetBoostFromStatStage`, `BtlCalc_ApplyAccuracyStage`, `BtlCalc_RollCritical`, `TypeEffectivenessPowerMod`, `WeatherPowerMod`, `BtlCalc_RandomRange`, `BattleRandom`), `btl_pokeparam.c`, `btl_field.c` · Nova: Showdown sim (`addons/nova_battle/sim/ps/`) · deps: M2-06 · area: core · size: XL
  - test: damage, crit, accuracy and order vectors compiled from the decomp; a 200-battle seeded regression; RNG call count per turn equals BW2's where it matters (the damage roll is drawn after the crit roll; check the order in `ServerEvent_CalcDamage`).
- [ ] **M2-08 Battle event/handler system and first effects** `bw2` `MUST` (2026-11-29: every move, ability, item and condition has a handler through Showdown's dex, `battle/showdown/dex/`, with gen 9 rules; BW2's handlers and their registration order are not ported): BW2's event-driven handlers.
  - Moves, abilities, items, side, position and field all hook server events.
  - First pass: major status, stat stages, ~40 common move effects, ~30 common abilities.
  - bw2: `src/ov167/battle_event.c`, `handler_common.c`, `move_handlers.c`, `ability_handlers.c`, `item_handlers.c`, `btl_handler_work.c`; `src/ov169/side_handlers.c`, `pos_handlers.c`, `field_handlers.c`, `condition_effects.c` · Nova: `addons/nova_battle/effects/` · deps: M2-07 · area: core · size: L
  - test: handler priority/order equals the decomp's registration order; each implemented effect has a scripted-battle test.
- [x] **M2-09 Battle UI** (done: `TBattleCommandMenu`, `TBattleMoveMenu`, `TBattleHpBox`, `TBattleMessageBox`, `TBattlePartyMenu`, `TBattleBagMenu`, `TBattleTargetMenu`) `bw2` `MUST`: command menu (Fight/Bag/Pokémon/Run), move select with type and PP, HP and EXP bars, messages, party switch, battle bag. HD and pixel; touch-first layout (BW2 commands are on the touch screen).
  - bw2: `src/ov168/btlv_input.c`, `btlv_gauge.c`, `src/system/hp_gauge.c`, `src/ov167/btl_string.c`, `btlv_scu.c`, `src/ov287/b_plist_*.c`, `src/ov286/b_bag_*.c` · Nova: `tpl/scripts/battle/*` (`battle_hud.gd`, `battle_databox.gd`, `battle_move_button.gd`) · deps: M2-06 · area: ui · size: L
  - test: HP bar drain speed equals `hp_gauge.c`; usable at 360 dp width; all strings are keys with `{placeholders}`.
- [x] **M2-10 Battle presentation, minimal** (done: `TBattleScene`, `TBattleBackdrop`, sprites, battle camera, move animations `TBw2MoveAnimation`, `docs/dev/pokebw2/MOVE_ANIMATIONS.md`, `BATTLE_CAMERA.md`) `bw2` `MUST`: backdrop, sprites, send-out, faint, hit flash, simple per-category move animation (the full animation VM is M4-19).
  - bw2: `src/ov168/btlv_effect.c`, `btlv_mcss.c`, `btlv_stage.c`, `btlv_field.c` · Nova: `addons/nova_battle/stage/` (`battle_stage.gd`, `bw2_effect_player.gd`, `battle_trainer_sprite.gd`) · deps: M2-09 · area: ui, nodes · size: L
  - test: runs at 60 fps on the mobile budget (X-03); the battle can be skipped or sped up.
- [x] **M2-11 Wild encounter checks** (done: `docs/dev/WILD_ENCOUNTERS.md`; tall grass, dark grass, Surf, cave floors; seeded vectors against the C) `bw2` `MUST`: per-step rate climb, roll, reset on terrain change.
  - Uses `ENCOUNT_RATE_CONFIGS[12]` `{step, every, max, steps}` and `GFL_RandomLC(100) <= rate`.
  - Also: party-ability modifiers and repel by level.
  - bw2: `src/ov036/field_encount.c` (`EncSys_UpdateEncountRate`, `EncSys_CheckRNGEncounter`, `FieldEncount_DecideTypeByTerrain`, `EventWildBattleCall_CreateRandom`), `src/ov036/enc_pokeset.c` (`FieldEncount_CalcEncountRate`, `SetupEncountFlagsByPartyPokeAbil`, `FieldEncount_CheckLevelRepelled`) · Nova: `addons/nova_rpg/encounters/rpg_encounters.gd`, `docs/WILD_ENCOUNTERS.md` · deps: M2-02, M0-04, TBehavior `F_GRASS` · area: core · size: M
  - test: per-seed step-by-step outcome equals vectors; a Monte-Carlo rate per config row within ±1 % of the analytic value.
- [x] **M2-12 Wild Pokémon generation and tables** (done: `docs/dev/WILD_ENCOUNTERS.md`; `TBw2EncounterTable`, pokebw2 and pokeemerald importers; no Pass Powers, swarms or trainer ID yet) `bw2` `MUST`: slot by odds (12 grass slots; 5 water/fishing slots; Lucky Encounter rows), level in range, PID, held item.
  - Table format: grass, dark grass, shaking grass, surf, rippling surf, fishing, rippling fishing; all-year or four seasons; version variants.
  - bw2: `src/ov036/enc_pokeset.c` (`GetEncountSlotByProbability`, `ENCOUNT_SLOT_RANDOMIZE_FUNCS`, `ENCOUNTRATE_RND5T2`, `FieldEncount_GenWildPokeParam`, `FieldEncount_GenPID`, `FieldEncount_SetRandomHeldItem`, `FieldEncount_CreateWildPkm`); `res/field/encounters/encounters.schema.json` · Nova: `encounters/encounter_table.gd` · deps: M2-11 · area: core, data/tools · size: M
  - test: slot histogram matches odds; a "variant" key generalizes black2/white2.
- [x] **M2-13 Encounter transition** (done: `TBw2EncounterTransition`; the water ripple ported, grass and cave approximated in 2D; the battle music waits for the battle side) `bw2` `MUST` (simple fade) / `NICE` (BW2 effects): flash, wipe by terrain/trainer type, battle BGM starts at the encounter.
  - bw2: `src/ov036/enceff.c`, `enceff_data.c`; ov148–154 (`encounter_effect_*`) · Nova: `tpl/scripts/encounter/encounter_transition.gd`, `docs/ENCOUNTER.md` · deps: M2-11 · area: ui · size: M
  - test: transition length in ticks fixed; no input during transition.
- [ ] **M2-14 Capture** `bw2` `MUST` (2026-11-29: `TBw2Capture` follows `CheckBallCapture` and the ball, dark grass and critical capture functions in fx32, `docs/dev/pokebw2/WILD_BATTLE.md`; Pokédex registration is missing, so the Repeat Ball, critical capture and dark grass see an empty Pokédex; 2026-12-06: `TBw2Pokedex` records it and the Repeat Ball and critical capture read it, dark grass not yet, `docs/dev/pokebw2/CHALLENGE.md`): ball modifiers (incl. dark grass), status bonus, shake checks, critical capture, then nickname, party or box, Pokédex.
  - bw2: `src/ov167/btl_server_flow_sub.c` (`CheckBallCapture`, `GetBallCaptureMod`, `GetDarkGrassCaptureMod`, `CheckCriticalCapture`) · Nova: `addons/nova_rpg/game/capture_calc.gd` (ported from these) · deps: M2-07 · area: core, ui · size: M
  - test: shake count vectors for HP/status/ball/rate/seed combinations; fixed-point (`fx32`) rounding identical.
- [x] **M2-15 Exp, EVs, level up, learn moves** (done: `TBw2Experience` from `AddExpAndEVs`/`CalcBaseExpGain`, `TBw2LevelUpWindow`, `TBw2MoveLearning`; EV caps are Tessera's 252/510, B2W2 uses 255/510) `bw2` `MUST`: Gen 5 level-scaled exp, Exp. Share, EV gain, level-up learnset, "forget a move?" flow.
  - bw2: `src/ov167/btl_server_flow_sub.c` (`AddExpAndEVs`, `ScaleExpGainedByLevel`, `AddEVs`), `btl_calc.c` (`CalcBaseExpGain`) · Nova: `game/exp_rules.gd`, `tpl/scripts/system/aprender_movimiento.gd`, `docs/EXPERIENCE.md` · deps: M2-03, M2-07 · area: core, ui · size: M
  - test: exp vectors across level differences; EV cap rules; evolution check queued after battle (M3-13).
- [x] **M2-16 Field party screen** (done: `docs/dev/pokebw2/PARTY.md`; `TPartyScreen`, `TPartyMenu`, summary `TSummaryScreen`) `bw2` `MUST`: list with HP/status, reorder, held items, open summary (M3-11).
  - bw2: `src/ov165/pokelist.c`, `plist_*.c` · Nova: `tpl/scripts/ui/party/`, `docs/EQUIPO.md` · deps: M2-05 · area: ui · size: M
  - test: touch drag and pad; HD/pixel.
- [x] **M2-17 Pokémon Center heal and blackout** (done: `TBw2PokemonCenter`, `TBw2HealMachine`, `TBw2HealPoint`; lost money from `BtlCalc_GetLostMoney`, blackout texts from `BattleClient_ExitWildBattleLose`) `bw2` `MUST`: nurse script with the ball machine, heal all, set respawn; on loss, money penalty, black screen text, warp to the respawn point.
  - bw2: `src/ov033/event_pokemon_center.c` (`EventPokeCenHeal_Create`), `src/system/poke_recover.c`, `src/ov012/event_battle_lose.c`, `src/ov295/battle_lose_message.c`, `src/ov012/respawn_zone.c` · Nova: `tpl/scripts/system/blackout.gd`, `tpl/scripts/maps/pokecenter.pks`, `docs/PERDER_CENTRO.md` · deps: M2-05, M1-06 · area: core, nodes · size: M
  - test: money loss formula from `event_battle_lose.c`; respawn updated only by heal; works after a script battle.
- [ ] **M2-18 Give Pokémon and starter choice** `bw2` `MUST` (2026-11-29: `givemon`, `getpartysize` and `teachmove` in `TBw2PartyScript`; the starter selection screen, `choosestarter`, is still a stub): script commands give/check Pokémon; starter selection screen.
  - bw2: `src/ov012/scrcmd_pokemon.c`, `src/ov036/scrcmd_pokemon_fld.c`, `src/ov316/psel.c` · Nova: `tpl/scripts/system/inicial/`, `docs/ELEGIR_INICIAL.md` · deps: M2-02, M1-06 · area: core, ui · size: S
  - test: gift goes to the box when the party is full; IVs/PID generated through `TRandom`.
- [x] **M2-19 Wild AI** (done: `TBw2WildAI`, singles as `TrAI_ChooseMove` with no flags: a random usable move; wild doubles pick a random target, not the flag 0x80 script) `bw2` `MUST`: wild Pokémon choose moves the BW2 way (wild setup's AI flags, or random usable move).
  - bw2: `src/ov170/tr_ai.c`, `btl_setup.c` (wild setup AI flags) · Nova: Showdown random AI · deps: M2-07 · area: core · size: S
  - test: choice distribution equals the decomp for wild setups.
- [ ] **M2-20 Battles in multiplayer, local mode** `rpg`+`bw2` `MUST` (2026-11-29: not started; the battle runs on the player's own peer but there is no busy state for other peers): while a player battles, their actor is locked and shown busy to others. Wild battles run on the player's own peer (Q8).
  - bw2: none · Nova: none · deps: M2-06 · area: net · size: S
  - test: other peers cannot push or interact with a battling player; leaving mid-battle restores state.
- [ ] **M2-21 Save v2: party, boxes stub, money, Pokédex seen/caught** `bw2` `MUST` (2026-11-29: party, boxes, bag and money are saved; the Pokédex seen/caught is not; 2026-12-06: section `pokebw2.pokedex`, `docs/dev/pokebw2/CHALLENGE.md`): save sections registered by the module.
  - bw2: `src/system/save_table.c`, `pokeparty.c`, `pokedex_savedata.c` · Nova: `game_state.gd` · deps: M1-13, M2-05 · area: core · size: S
  - test: migration from v1 fixture.

## M3 Trainers, items and a gym

- [ ] **M3-01 Trainer data** `bw2` `MUST`: trainer class (prize base, BGM, sprite), party (species, level, IV "difficulty", moves, item, ability, form), AI flags, battle type, items to use, intro/defeat texts.
  - bw2: `docs/data.md` "Trainers" (`res/trainers/data`, archives `a/0/9/1`, `a/0/9/2`), `src/system/tr_tool.c`, `include/battle/trainer_data.h`, `generated/trainer_classes.txt` · Nova: `addons/nova_rpg/game/trainer_data.gd`, `tpl/data/trainers`, `trainer_classes.json` · deps: M2-02 · area: core, data/tools · size: M
  - test: party creation (PID/IVs from trainer id and difficulty) matches the `tr_tool.c` vectors.
- [ ] **M3-02 Trainer sight and approach** `bw2` `MUST`: event types (look one way, all directions, look around, spin...), line of sight up to range, "!" bubble, walk up, double-trainer pairs, eye BGM.
  - bw2: `src/ov036/event_trainer_eye.c` (`EventTrainerEye_CheckAll`, `EventTrainerEyeSub_GetPlayerDistance`, `EventTrainerEye_Create`, `GetNPCTrainerID`), `src/ov036/field_actor_evtype.c`, `generated/actor_event_types.txt` · Nova: unmerged branch `claude-entrenadores-gimnasio` (`seguimiento_claude/RAMAS_PENDIENTES.md`) · deps: M1-04, M3-01, M1-10 · area: core, nodes · size: M
  - test: sight is blocked exactly where `GetPlayerDistance` blocks; spin/look-around timings in ticks; in multiplayer the host decides who was seen first.
- [ ] **M3-03 Trainer battle commands** `bw2` `MUST`: single/double trainer battle, defeated flag, prize money, win/lose texts, "no battle if defeated", forced lose-able battles.
  - bw2: `src/ov036/scrcmd_trainer.c`, `src/ov012/trainer_script.c`, `src/ov036/scrcmd_fld_battle.c`, `src/system/btl_setup.c` (`BtlSetup_SetTrainerLocal` in `field_encount.c`) · Nova: `trainerbattle_*` commands in `pks_commands.gd` · deps: M3-01, M2-07 · area: core · size: M
  - test: prize = class base × last Pokémon level (verify in decomp); defeated flags saved per player.
- [ ] **M3-04 Trainer AI** `bw2` `MUST`: 14 AI flag scripts scored per move; reimplement the behaviour, don't ship Game Freak's scripts.
  - bw2: `src/ov170/tr_ai.c`, `include/constants/tr_ai.h`, `res/trainers/ai/NN_name.s` (`docs/scripts.md` "Trainer AI") · Nova: Showdown AI · deps: M2-08 · area: core · size: L
  - test: for fixed battle states and seeds, the chosen move equals vectors generated from the decomp AI; AI flags are editable per trainer.
- [ ] **M3-05 Items and bag** `bw2` `MUST`: item record (price is stored in tens), pockets, sort, register to Y.
  - bw2: `res/items/item.schema.json` (`ItemData`, 36 bytes, `include/pml/item.h`), `include/constants/bag.h`, `src/system/myitem_savedata.c`, `bag_param.c`, `pml_item.c`, `src/ov142/itemmenu.c`, `src/ov036/shortcut_menu.c` · Nova: `game/player_bag.gd`, `game_item.gd`, `tpl/scripts/ui/bag/`, `docs/BAG.md` · deps: M0-03 · area: core, ui · size: M
  - test: pocket capacities and item max counts equal `myitem_savedata.c`; bag save roundtrip.
- [ ] **M3-06 Field item use** `bw2` `MUST`: healing, status cures, PP restore, Repel (steps), Escape Rope, evolution stones, TMs, Rare Candy; party target picker.
  - bw2: `src/ov012/itemuse_event.c`, `src/system/pml_item.c` (`ItemParams` effects), `poke_recover.c` · Nova: `game/item_effects.gd` · deps: M3-05, M2-16 · area: core, ui · size: M
  - test: each effect class applies the record's amounts; "no effect" cases don't consume the item.
- [ ] **M3-07 Battle items** `bw2` `MUST`: battle bag pockets, balls, X items, held-item handlers (common subset; full list is M4-03).
  - bw2: `src/ov286/b_bag_*.c`, `include/battle/b_bag_item.h`, `src/ov167/item_handlers.c`, `btl_item.h` · Nova: `game/battle_bag_bridge.gd` · deps: M2-08, M3-05 · area: core, ui · size: M
  - test: Oran/Sitrus trigger thresholds; ball list filtered in trainer battles.
- [ ] **M3-08 Ground and hidden items** `bw2` `MUST`: item ball NPCs with a flag; hidden items found with A.
  - bw2: `src/ov012/hidden_item.c`, `src/ov036/scrcmd_item.c` · Nova: `finditem` command (MVP.md item 11) · deps: M3-05, M1-04 · area: core · size: S
  - test: picked items stay gone after save/load; bag-full message.
- [ ] **M3-09 Poké Mart** `bw2` `MUST`: buy/sell (sell = half), fixed marts and a badge-scaled mart, TM lists.
  - bw2: `src/ov036/scrcmd_shop.c` (`ShopUI_LoadPokeMartItems`), `res/field/shops/shops.json` shape (`badge_marts`, `marts`, `special_marts`) · Nova: `tpl/scripts/ui/shop/shop_screen.gd` · deps: M3-05 · area: core, ui · size: M
  - test: prices from item data ×10; badge mart grows with badge count; money capped at the max.
- [ ] **M3-10 Money, badges, trainer card** `bw2` `MUST`: player profile (name, ID, money, playtime, badges, Pokédex), badge set/check commands, trainer card screen.
  - bw2: `src/system/mystatus.c`, `trainer_card_savedata.c`, `src/ov186/trainer_card.c`, `badge_view.c` · Nova: unmerged branch `claude-entrenadores-gimnasio` · deps: M1-13 · area: core, ui · size: M
  - test: badge flags drive the mart and gates; card shows translated labels.
- [ ] **M3-11 Summary screen** `bw2` `MUST`: info, stats (with nature marks), moves (details, reorder), memo/origin, ribbons later.
  - bw2: `src/ov207/p_status.c`, `p_sta_sys.c`, `p_sta_info.c`, `p_sta_skill.c`, `p_sta_ribbon.c` · Nova: `tpl/scripts/ui/summary/` (22 files), `docs/FICHA_POKEMON.md` · deps: M2-02 · area: ui · size: L
  - test: opens from party, PC and capture; "forget move" mode used by M2-15.
- [ ] **M3-12 PC storage** `bw2` `MUST`: boxes (24 × 30 in BW2; configurable), move/withdraw/deposit/release, box names and wallpapers, search.
  - bw2: `src/system/box_savedata.c`, `src/ov255/box2*.c`, `box_search.c`, `src/ov033/event_pc.c` · Nova: `tpl/scripts/storage/`, `game/pc_storage.gd`, `docs/STORAGE.md` · deps: M2-02 · area: core, ui · size: L
  - test: cannot deposit the last able Pokémon; drag-and-drop on touch; save size stays reasonable (X-01).
- [ ] **M3-13 Evolution** `bw2` `MUST`: methods (level, item, trade, friendship, held item + time, move known, party species, gender, location, season parameter), B to cancel, Everstone, learn-on-evolve, scene.
  - bw2: `src/system/evolution_check.c` (`CheckEvolveSpecies(..., season, ...)`), `src/ov284/evolution_demo*.c` · Nova: `addons/nova_rpg/evolution/`, `tpl/scripts/evolution/evolution_scene.gd`, `docs/EVOLUTION.md` · deps: M2-15 · area: core, ui · size: M
  - test: one fixture per method; the order of checks equals `CheckEvolveSpecies`.
- [ ] **M3-14 Pokédex** `bw2` `MUST` (data) / `NICE` (full UI): seen/caught per species and form, regional and national lists, entry page, search; habitat list `EXTRA`.
  - bw2: `src/system/pokedex_savedata.c`, `src/ov296`–`ov304` (`pokedex_info`, `pokedex_registration`, `pokedex_detail_*`, `pokedex_list_*`, `pokedex_search_*`, `pokedex_habitat`, `pokedex_area_list`), `PML_PersonalLoadRegionalDexTable` · Nova: `addons/nova_rpg/pokedex/`, `tpl/scripts/pokedex/pokedex_screen.gd`, `docs/POKEDEX.md` · deps: M2-14 · area: core, ui · size: L
  - test: registration on see/catch/evolve/trade; counts on the trainer card.
- [ ] **M3-15 TMs, HMs, tutors, move relearner** `bw2` `MUST` (TM/HM) / `NICE` (tutors, relearner).
  - bw2: `src/system/poke_tool.c` (`canPkmLearnTM`, `PML_UtilCheckMoveTutorPaid`), `src/ov012/move_tutor.c`, `src/ov258/move_tutor_main.c`, `src/system/pml_hm_check.c` · Nova: `teachmove` command · deps: M2-15, M3-05 · area: core, ui · size: M
  - test: compatibility comes from species data; HM moves cannot be forgotten if `pml_hm_check.c` says so.
- [ ] **M3-16 Name input** `rpg` `MUST`: on-screen keyboard (pad and touch) plus the native mobile keyboard; length limits per field.
  - bw2: `src/ov280/name_input.c`, `name_input_data.c` · Nova: `tpl/scripts/ui/name_input/`, `docs/NAME_INPUT.md` · deps: M1-07 · area: ui · size: M
  - test: sanitization like `TNetSession.sanitize_name`; IME on Android/iOS.
- [ ] **M3-17 Field start menu and options** `rpg` (shell) + `bw2` (entries) `MUST`.
  - Menu: Pokémon, Pokédex, Bag, Trainer card, Save, Options; entries registered by modules.
  - Options: text speed, battle effects, battle style shift/set, sound.
  - bw2: `src/ov036/field_menu.c` (`FieldMenu_Create`, `FieldMenu_GetMenuType`), `src/ov140/config_panel.c`, `src/system/config.c` · Nova: `addons/nova_rpg/rpg_start_menu.gd`, `tpl/scripts/system/options/` · deps: M0-06 · area: ui · size: M
  - test: X opens it, B closes it (TGameInput `menu`); entries hidden until unlocked by flags; options saved.
- [ ] **M3-18 New-game intro kit** `rpg` `NICE`: step-based intro (professor talk, sprite reveal, gender/appearance, name) driven by data/script.
  - bw2: `src/ov294/intro*.c`, `intro_script.c`, `src/ov279/new_game.c` · Nova: `tpl/scripts/system/new_game_intro/steps/`, `docs/NEW_GAME_INTRO.md` · deps: M3-16, M1-06 · area: ui, nodes · size: M
  - test: skippable steps; each step is a resource the maker edits.
- [ ] **M3-19 Gym scripting sample** `bw2` `MUST`: leader battle, badge, TM gift, gym guide; a puzzle kit comes later (M6-13).
  - bw2: `src/ov036/scrcmd_gym.c`; gym overlays ov091–101 for reference · Nova: unmerged gym branch · deps: M3-03, M3-10 · area: data/tools (template) · size: S
  - test: the template's sample gym is beatable headless with a scripted input run.
- [ ] **M3-20 Field moves** (partly done: Cut, Rock Smash, Strength, Surf, Waterfall and the party screen's entries, `docs/dev/FIELD_MOVES.md`; Dive, Flash, Fly missing) `bw2` `MUST`: Cut tree, Strength boulder (pushable actor), Surf (start from a facing water tile; uses Tessera `swimming` and `LEAVE_WATER`; field Surf done, see `docs/dev/SURF.md`), Waterfall, Dive (map change). Requirements (badge/flag) are configurable.
  - bw2: `src/ov012/hm_event.c` (`CalcPlayerActionPossibilities`, `CheckAllowHMEvent`, `EventCutCall_*`), `src/ov033/scrcmd_field_move.c`, `src/ov036/fldeff_cut.c`, `fldeff_rock_smash.c`, `fldeff_surf_pokemon.c`, `include/field/field_surf.h`, `src/ov033/event_dive.c`, `EventMapChangeDiveIn_Create` · Nova: Surf without the requirement (MVP.md item 13 pending) · deps: M2-05, M1-06, TCollision custom results · area: core, nodes · size: L
  - test: action-possibility list equals `CalcPlayerActionPossibilities` for fixture states; boulders replicate through the host in multiplayer.
- [ ] **M3-21 Trainers and items in multiplayer** `rpg`+`bw2` `MUST`: per-player defeated flags and picked-up items; a trainer busy with one player waits for the others.
  - bw2: none · Nova: none · deps: M3-02, M1-15 · area: net · size: S
  - test: two peers both get the ground item (per-player) unless the maker marks it shared.

## M4 A complete adventure

- [ ] **M4-01 All move effects** `bw2` `MUST`: every `BATTLE_EFFECT_*`, `MOVE_FLAG_*` and target kind.
  - bw2: `src/ov167/move_handlers.c`, `include/constants/move_effects.h`, `include/constants/battle.h` · Nova: Showdown moves (`addons/nova_battle/dex/moves`) · deps: M2-08 · area: core · size: XL
  - test: one scripted battle test per effect; a coverage report lists unimplemented effects.
- [ ] **M4-02 All abilities** `bw2` `MUST`.
  - bw2: `src/ov167/ability_handlers.c`, `btl_ability.h` · Nova: `dex/abilities` · deps: M2-08 · area: core · size: XL
  - test: as M4-01, including field abilities used by encounters (`SetupEncountFlagsByPartyPokeAbil`).
- [ ] **M4-03 All held items** `bw2` `MUST`: hold effects, berries, choice items, plates, gems.
  - bw2: `src/ov167/item_handlers.c`, `include/constants/hold_effects.h` · Nova: `dex/items` · deps: M3-07 · area: core · size: L
  - test: as M4-01.
- [ ] **M4-04 Double battles** `bw2` `MUST`: target selection, spread damage, partner AI, dark-grass doubles (40 % with ≥2 able Pokémon), double trainers, tag battles with a partner.
  - bw2: `src/ov169/btl_pospoke.c`, `btl_poke_select.c`, `btl_monset.c`; `src/ov036/enc_pokeset.c` (the `ENCTYPE_GRASS_RARE` 40 % rule); `src/ov012/pair_sys.c` (`GetNowFollowerAllyTrID`) · Nova: doubles partial (MVP.md) · deps: M4-01 · area: core, ui · size: L
  - test: spread modifier and target rules match the decomp vectors; UI picks targets on touch.
- [ ] **M4-05 Triple and rotation battles** `bw2` `EXTRA`.
  - bw2: `src/ov167/btl_calc.c` (`BtlCalc_IsDoubleOrTripleStyle`, `BtlCalc_GetFrontPosCount`), `btl_server_flow.c` · Nova: none · deps: M4-04 · area: core, ui · size: L
  - test: adjacency rules in triples; rotation shift action ordering.
- [ ] **M4-06 Weather (field and battle)** `bw2` `MUST` (battle) / `NICE` (field visuals).
  - Field: rain, storm, snow, blizzard, sandstorm, fog/tint, sun; field weather becomes battle weather; zone default plus special cases.
  - Battle: chip damage and power modifiers.
  - bw2: `src/ov036/weather.c` (`FieldWeather_RequestChange`), ov074–078 (`weather_sunny`, `weather_particles`, `weather_rain`, `weather_sandstorm`, `weather_tint`), `src/system/zone_weather.c` (`GetWeatherAll`, `GetRoute7WeatherIfApplicable`), `src/ov036/field_encount.c` (`ConvFieldWeatherToBtl`), `btl_calc.c` (`BtlCalc_GetWeatherDamage`, `WeatherPowerMod`), `src/ov012/scrcmd_weather.c` · Nova: `addons/nova_rpg/weather/rpg_weather.gd`, `docs/WEATHER.md` · deps: M2-07 · area: core, nodes · size: M
  - test: field→battle mapping table equals `ConvFieldWeatherToBtl`; particles within the mobile budget.
- [ ] **M4-07 Seasons** `bw2` `NICE`: season = (month − 1) % 4.
  - Season banner on change; seasonal map replacements and area graphics; seasonal encounters and BGM; Deerling/Sawsbuck forms; the season parameter in evolution.
  - bw2: `src/system/season.c` (`Season_GetRealTime`, `GameData_GetSeasons`), `src/ov035/event_season_banner.c`, `src/ov012/season_form.c`, `src/ov012/map_replace.c` (`MapMatrix_Patch`, `res/field/matrices/replacements.json` format), `AreaData_HasSeasons` · Nova: `addons/nova_rpg/season/rpg_season.gd`, `rpg_season_banner.gd`, `docs/SEASONS.md` · deps: M1-03, M2-12 · area: core, nodes · size: M
  - test: a clock override for tests; season change while playing shows the banner on the next map load as in `event_mapchange.c`.
- [ ] **M4-08 Clock, day periods, lighting** `bw2` `NICE`: five day periods whose start hours depend on the season; lighting per period (a 2D tint/shader); time-based evolutions and events.
  - bw2: `src/system/rtc.c` (`LIGHT_CHANGE_HOURS`, `day_part`, `GetDayPeriod`), `src/ov012/ev_time.c` (`EvTime_Update`), `src/ov036/field_light.c`, `res/lighting/field` format · Nova: `docs/SHADERS.md`, `addons/nova_rpg/rpg_post_fx.gd` · deps: X-02 (clock source) · area: core, nodes · size: M
  - test: period table identical; clock-cheat policy (Q7).
- [ ] **M4-09 Fishing** `bw2` `MUST`: rod use, bite timing and reaction window, rippling spots always bite, fishing tables (`fishing`, `rippling_fishing`; Emerald's `old_rod`, `good_rod`, `super_rod` are kept in the tables for Gen 3 style games).
  - bw2: `src/ov033/event_fishing.c`, `src/ov036/fldeff_fishing.c`, `field_encount.c` (`BtlSetup_CreateFishing`) · Nova: `addons/nova_rpg/encounters/rpg_fishing.gd` · deps: M2-12 · area: core, nodes · size: M
  - test: bite timing in ticks matches `event_fishing.c`; touch works for the reaction.
- [ ] **M4-10 Special encounters** `bw2` `NICE`: shaking grass, rippling water, dust clouds, flying shadows; swarms; roaming Pokémon; static/legendary battles; Sweet Scent; special Pokémon (`NPoke`). Split into M4-22..M4-28 (the list of kinds: `docs/dev/WILD_ENCOUNTERS.md`, "Other encounter kinds").
  - bw2: `src/ov036/effect_encount.c`, `fldeff_dust.c`, `fldeff_shadow.c`, `enc_pokeset.c` (`createSwarm`, `FieldEncount_RndCheckRoaming`, `FieldEncount_RndCheckNPoke`), `field_encount.c` (`EventWildBattleCall_CreateStatic`), `src/ov033/event_sweet_scent.c` · Nova: effect encounters in `docs/WILD_ENCOUNTERS.md` · deps: M2-12 · area: core, nodes · size: M
  - test: spawn chance per step matches `effect_encount.c`; roamer location update vectors.
- [ ] **M4-11 Daycare and eggs** `bw2` `NICE`: deposit/withdraw, compatibility, egg creation (it has its own LCG), inheritance of IVs/moves/ability/ball, hatch steps, hatch scene.
  - bw2: `src/ov036/day_care.c` (`DayCare_Breed`, `DayCare_Update`, its own `rnd.multiplier`), `src/system/daycare_savedata.c`, `src/ov307/egg_demo*.c`, `src/ov016/event_egg_demo.c`, `src/ov012/scrcmd_day_care.c` · Nova: none · deps: M2-02 · area: core, ui · size: L
  - test: egg generation vectors for a fixed seed; step counter vs Flame Body.
- [ ] **M4-12 In-game trades** `bw2` `NICE`: NPC trades with fixed or random IVs/nature/gender, nickname, OT.
  - bw2: `src/ov033/fld_trade.c` (`EventFieldTrade_CreatePkm`), `res/field/trades/trade.schema.json` format, trade scene `src/ov193/pokemontrade_demo_*.c` · Nova: none · deps: M2-02 · area: core, ui · size: M
  - test: traded Pokémon flags (outsider exp boost) set.
- [ ] **M4-13 Town map and Fly** `bw2` `MUST`: region map with markers; Fly to visited towns using zone flags (`fly_from`, landing point).
  - bw2: `src/ov144/townmap.c`, `townmap_data.c`, `src/ov033/event_fly.c`, `EventMapChange_CreateForFly`, `src/ov012/townmap_util.c` · Nova: none · deps: M1-03, M3-20 · area: ui, core · size: M
  - test: cannot fly from zones with `fly_from = false`; arrival point per town.
- [ ] **M4-14 Escape Rope, Dig, Teleport** `bw2` `MUST`.
  - bw2: `src/ov035/event_mapchange.c` (`EventMapChangeEscapeRope_Create`, `EventMapChangeDig_Create`, `EventMapChangeTeleport_Create`) · Nova: Escape Rope in `itemuse_event`-like code · deps: M1-01 · area: core · size: S
  - test: last-entrance tracking equals BW2 rules.
- [x] **M4-15 Partner follower** (done: `docs/dev/FOLLOWERS.md`; the tag battle itself waits for M4-01) `bw2` `NICE`: an NPC ally who walks behind the player and joins tag battles. BW2 has no Pokémon followers; those are a non-BW2 option (Q6).
  - bw2: `src/ov012/pair_sys.c` (`TryRespawnFollowActor`, `Scrcmd_PairSys_ActorPairSet`) · Nova: `addons/nova_rpg/rpg_followers.gd`, `docs/FOLLOWERS.md` · deps: M1-06, M4-04 · area: core, nodes · size: M
  - test: follower uses `previous_cell` of the leader; doesn't block peers in multiplayer.
- [ ] **M4-16 Rails (off-grid paths)** `rpg` `EXTRA`: actors moving along curves (bridges, some caves), with rail warps.
  - bw2: `src/ov036/field_rail.c`, `field_rail_loader.c`, `rail_attr.c`, `fld_act_rail.c`, `field_actor_rail.c`, `src/ov131/rail_slipdown.c`, `EventMapChangeWarp_CreateRail` · Nova: none · deps: core motion · area: core · size: L
  - test: a rail actor and a grid actor interact at junctions; probably only meaningful with a 3D field (Q4).
- [ ] **M4-17 Cutscene sequencer** `rpg` `NICE`: timeline of camera, actors and messages authored as a resource, plus script commands to play it.
  - bw2: `src/ov264/cdemo_*.c`, `src/ov293/demo3d_*.c` (scripted 3D demos) · Nova: `NewGameIntro` steps pattern · deps: M1-10 · area: nodes, app · size: M
  - test: deterministic in ticks; skippable; replicated to peers in the same room if marked shared.
- [ ] **M4-18 Hall of Fame, credits, game clear** `bw2` `MUST`: record the team, credits roll, "The End", game-clear save, post-game flag.
  - bw2: `src/ov265/hall_of_fame_demo*.c`, `src/ov266/staff_roll_main.c`, `src/ov267/the_end.c`, `src/ov012/event_game_clear.c`, `src/ov295/game_clear_save.c`, `src/ov256/hall_of_fame_pc*.c` · Nova: none · deps: M1-13 · area: ui, core · size: M
  - test: credits text comes from the game's data, not hardcoded.
- [ ] **M4-19 Battle animation system** `bw2` `EXTRA` (scope decision Q5): an animation script format (camera, sprites, particles, sounds), editor preview, per-move assignment.
  - bw2: `src/ov168/btlv_effvm.c` (animation script VM, `docs/scripts.md` "Battle animation scripts"), `btlv_camera.c`, `lib/spl/` (particles) · Nova: `addons/nova_battle/stage/battle_anim_player.gd`, `spl_emitter.gd` · deps: M2-10 · area: nodes, app · size: XL
  - test: animations never affect battle state; can be disabled (BW2 "battle effects off").
- [ ] **M4-20 Remaining tile behaviors** `rpg`+`bw2` `NICE`: slopes/slides, water currents, cracked floors, warp pads, quicksand.
  - bw2: `src/ov036/map_attr.c`, `field_slope_slip.c`, `field_water_current.c`; `EventMapChangeQuicksand_Create`, `EventMapChangeWarpPad_Create` · Nova: `addons/nova_rpg/rpg_metatile_behavior.gd` · deps: TBehavior registry · area: core · size: M
  - test: added to `tests/core` or `tests/pokebw2`; documented in `docs/user/MAPS_AND_COLLISION.md`.
- [ ] **M4-21 Pokérus, friendship events, misc** `bw2` `NICE`.
  - bw2: `src/system/pokerus.c`, `poke_friendship.c`, `src/ov012/scrcmd_pedometer.c` · Nova: none · deps: M2-02 · area: core · size: S
  - test: spread/expiry vectors; friendship deltas per event.
- [ ] **M4-22 Phenomena: shaking grass, rippling water, dust clouds, flying shadows** `bw2` `NICE`: a phenomenon near the player every 20 steps at 10 % (5 steps at 15 % for setting 2), on a land or water tile around; stepping in starts a battle from `shaking_grass` / `rippling_surf` (`ENCOUNT_MODE_EFFECT`, strong battle music and transition) or gives an item; the effects shaking, rippling, dust and shadow.
  - bw2: `src/ov036/effect_encount.c` (`sPhenomenonStepChances`, `CreateRandomPhenomenonEvent`, `RareEncountSpot`), `fldeff_encount.c`, `field_encount.c` (`FieldEncount_DecideTypeByTerrain` effect mode) · Nova: phenomena in `docs/WILD_ENCOUNTERS.md` · deps: M2-12 · area: core, nodes · size: M
  - test: spawn chance per step matches `effect_encount.c`; the tables' `shaking_grass` and `rippling_surf` slots are used.
- [ ] **M4-23 Swarms** `bw2` `NICE`: after the swarm flag, one zone a day; 40 % of its grass encounters are the swarm species at 40-55, every slot alike (Black 2 / White 2 lists differ).
  - bw2: `src/ov036/enc_pokeset.c` (`createSwarm`, `SWARM_DATA`, `getSwarmDataPtr`, `FLAG_SWARMS`) · deps: M2-12, M4-08 · area: core · size: S
  - test: the roll order of `FieldEncount_PrepareActiveSlots` with a swarm.
- [ ] **M4-24 Roaming Pokémon** `bw2` `NICE`: roamers move along `ROAMING_POKEMON_ZONES` on a clock; any encounter in their zone has a 50 % chance to be one; their HP, status and IVs persist in the save.
  - bw2: `src/ov036/enc_pokeset.c` (`FieldEncount_RndCheckRoaming`, `FieldEncount_GenRoamingPkm`), `src/ov012/field_encount_st.c` · deps: M2-12 · area: core · size: M
  - test: zone update vectors; HP kept between battles.
- [ ] **M4-25 Static and legendary encounters** `bw2` `MUST`: script command for a fixed wild battle (species, level, form, shiny lock, hidden ability, gender, no item, special background), with the species' own music and transition.
  - bw2: `src/ov036/field_encount.c` (`EventWildBattleCall_CreateStatic`, `STATIC_ENC_FLAG_*`), `enceff.c` (`EventBattleCall_DecideEnvWild` species cases) · deps: M2-12, M2-13 · area: core, scripting · size: S
  - test: the flags give the PID rules of `FieldEncount_GenPID`.
- [ ] **M4-26 Sweet Scent and Honey** `bw2` `NICE`: from the party menu or the bag, an encounter on the current tile at once (`ENCOUNT_MODE_SWEET_SCENT`: no rate roll, Repel ignored).
  - bw2: `src/ov033/event_sweet_scent.c`, `src/ov142/itemmenu.c` (`ItemMenu_UseHoney`), `enc_pokeset.c` (`CreateEncountManager` forced) · deps: M2-12, M2-16 · area: core, ui · size: S
- [ ] **M4-27 N's Pokémon** `bw2` `EXTRA`: after its flag, 40/20/10/5 % by how many were caught, in fixed zones, with fixed natures.
  - bw2: `src/ov036/enc_pokeset.c` (`FieldEncount_RndCheckNPoke`, `N_POKEMON_INFO`, `createNPkm`) · deps: M2-12 · area: core · size: S
- [ ] **M4-28 Repel items** `bw2` `MUST`: Repel, Super Repel and Max Repel set `VAR_REPEL_STEP_COUNT` (100, 200, 250) from the bag; when it wears off, offer another of the same (B2W2's script and `Scrcmd_Encount_RepelRearm`). The step count and its effect on encounters exist already.
  - bw2: `src/ov036/fieldmap_event.c` (`CheckRepelEvent`), `src/ov036/scrcmd_encount.c` (`Scrcmd_Encount_RepelRearm`), item effects · deps: M3-05 · area: core, ui · size: S

## M5 Link play over Tessera multiplayer

- [ ] **M5-01 Link battle channel** `bw2` `MUST` (for link play): the host runs the battle server (M2-06); each client sends only action choices; the host broadcasts the server command stream.
  - Timeouts and disconnects count as a forfeit. Uses a module channel ≥ 32.
  - bw2: `src/ov167/btl_net.c`, `btl_adapter.c`, `btl_server_cmd.c`, `btl_client.c` · Nova: none · deps: M2-06, NETWORKING.md channels · area: net, core · size: L
  - test: loopback with latency; a client lying about its party is rejected (X-05); the replay from seed + inputs reproduces the battle.
- [ ] **M5-02 Challenge flow and rules** `bw2` `MUST`: challenge a nearby player, accept/decline, rules (level cap, bans, item clause), team preview.
  - bw2: `src/ov028/colosseum.c`, `colosseum_comm.c`, `src/system/regulation.c`, `poke_regulation.c`, `src/ov171/vs_multi_list.c` · Nova: none · deps: M5-01 · area: net, ui · size: M
  - test: regulation check on the host; a decline reason travels as a code (i18n rule).
- [ ] **M5-03 Trades** `bw2` `MUST` (for link play): offer, confirm, commit on the host with checks for legality and duplicates; cancel safely on disconnect; trade evolutions.
  - bw2: `src/ov194/pokemontrade_nego.c`, `pokemontrade_proc.c`, `pokemontrade_save.c`; `src/ov216/spin_trade*.c` · Nova: none · deps: M2-02, X-05 · area: net, ui, core · size: M
  - test: killing either peer at every step never duplicates or loses a Pokémon (both save before and after commit).
- [ ] **M5-04 Lobby map (Union Room style)** `bw2` `NICE`: shared room where players greet, battle, trade, chat with safe phrases.
  - bw2: `src/ov028/union_main.c`, `union_comm.c`, `src/ov034/union_actor.c`, `src/ov069/union_app.c`, easy chat `src/ov185/pms_*.c`, `src/system/pms_word.c` · Nova: none · deps: M5-02, M5-03 · area: net, ui · size: M
  - test: phrase chat sends word ids, translated on each peer.
- [ ] **M5-05 Multi battles (2 humans)** `bw2` `EXTRA`.
  - bw2: `src/ov171/vs_multi_list.c`, `btl_setup.c` · Nova: none · deps: M5-01, M4-04 · area: net, core · size: L
  - test: four-client loopback battle.
- [ ] **M5-06 Battle recorder and replays** `bw2` `NICE`: store seed + setup + inputs; replay locally.
  - bw2: `src/ov167/btl_rec.c`, `src/system/battle_rec.c`, `src/ov268`–`ov273` (battle recorder UI) · Nova: Showdown input logs · deps: M2-06 · area: core, ui · size: M
  - test: a replay of every regression battle equals the original.
- [ ] **M5-07 C-Gear-style hub** `bw2` `EXTRA`: a touch panel that shows nearby players and online features.
  - bw2: `src/ov079/c_gear_sw.c`, `src/ov088/c_gear_power_onoff.c`, `src/ov012/event_cgear_poweron.c`, `src/system/c_gear_savedata.c`, `cgear_picture_save.c` · Nova: none · deps: M5-04 · area: ui, net · size: M
  - test: works without a network (offline state).
- [ ] **M5-08 Entralink / Funfest Missions** `bw2` `EXTRA`: co-op timed missions in a shared map.
  - bw2: `src/ov024`–`ov027`, `src/ov071`, `ov072`, `ov157`, `src/system/fest_mission.c`, `res/funfest/missions.json` shape, `src/ov033/entralink_warp.c` · Nova: none · deps: M5-04 · area: net, core · size: XL
  - test: host-timed; results validated on the host.

## M6 BW2 extras (each optional)

- [ ] **M6-01 Hidden Grottoes** `bw2` `NICE`: grotto entrances that refill over time with a Pokémon or item; the slot table is data.
  - bw2: `src/ov012/hidden_hollow.c` (`GetHiddenHollowEntranceParam`, `Scrcmd_HiddenHollow_HiddenHollowSetPeriod`), `src/ov036/hidden_hollow_generate.c`, `scrcmd_hidden_hollow.c` · Nova: none · deps: M2-12, M4-07 · area: core · size: M
  - test: refill chance per step-count period equals the decomp.
- [ ] **M6-02 Medals (Medal Rally)** `bw2` `NICE`: medals unlocked by record thresholds or special checks; Mr. Medal hints; medal box. It generalizes into an "achievements" system for `rpg`.
  - bw2: `src/system/medal_box.c`, `record.c`, `src/ov065/scrcmd_pokemon_center.c` (`sMedalChecks`), `src/ov036/scrcmd_medal.c`, `src/ov145/medalbox*.c`, `src/ov187/medal_info_*.c`, `res/medals/medals.json` shape · Nova: none · deps: M1-13 · area: core, ui · size: M
  - test: records increment on the same events as `record.c`.
- [ ] **M6-03 Join Avenue** `bw2` `EXTRA`: shops that level up from visitors; with Tessera multiplayer, visitors can be real peers.
  - bw2: `src/ov137/resort_*.c`, `src/ov058`–`ov060/scrcmd_resort*.c`, `src/ov036/resort_mapcreate.c`, `src/system/resort_*.c`, `include/save/join_avenue.h`, land patches (`docs/data.md`) · Nova: none · deps: M3-09, M5-04 · area: core, ui, net · size: XL
  - test: shop rank math from the decomp.
- [ ] **M6-04 Pokémon World Tournament** `bw2` `EXTRA`: bracket of facility trainers with sets, rentals, rules per tournament.
  - bw2: `src/ov055/wbt_*.c`, `ov056`, `ov057`, `src/ov134/wbt_battle.c`, `src/ov135/wbt_makematch.c`, `src/ov320/wbt_list.c`; `docs/data.md` "Battle facilities" · Nova: none · deps: M3-01, M3-04 · area: core, ui · size: L
  - test: facility set picking and level/IV normalization equal the decomp.
- [ ] **M6-05 Battle Subway** `bw2` `EXTRA`: streak facility with train lines.
  - bw2: `src/ov050/scrcmd_bsubway*.c`, `src/ov033/bsubway_scr.c`, `bsubway_trainers.c`, `src/system/bsubway_savedata.c` · Nova: none · deps: M6-04 (shared facility code) · area: core · size: L
  - test: trainer selection per streak vectors.
- [ ] **M6-06 Black Tower / White Treehollow** `bw2` `EXTRA`.
  - bw2: `src/ov127/infinity_dungeon*.c` (own LCG), `src/ov061/scrcmd_black_tower.c` · Nova: none · deps: M6-04 · area: core · size: L
  - test: room generation from seed.
- [ ] **M6-07 Battle Institute / Trial House** `bw2` `EXTRA`.
  - bw2: `src/ov033/trial_house.c`, `src/ov012/event_trial_house.c`, `scrcmd_trial_house.c`, `src/system/trial_house_savedata.c` · Nova: none · deps: M6-04 · area: core · size: M
  - test: rank thresholds equal the decomp.
- [ ] **M6-08 Musical** `bw2` `EXTRA`: dress-up, stage performance script VM, optional multiplayer performances.
  - bw2: `src/ov012/musical_*.c`, `src/ov208/dup_fitting*.c`, `src/ov209/sta_act_*.c` (stage scripts, `docs/scripts.md` "Musical stage scripts"), `src/ov210/musical_system.c`, `src/ov211/mus_comm_func.c` · Nova: none · deps: M1-05, M5-04 · area: core, ui, net · size: XL
  - test: scoring formula vectors.
- [ ] **M6-09 Pokéstar Studios** `bw2` `EXTRA`: scripted movie battles with branching.
  - bw2: `src/ov062/pokewood_*.c`, `src/ov321`–`ov325/pkwd_*.c`, `src/ov023/event_pokewood.c` · Nova: none · deps: M2-07 · area: core, ui · size: XL
  - test: script branching equals the decomp for fixed choices.
- [ ] **M6-10 Key System / difficulty modes** `bw2` `NICE`: Challenge/Easy mode and unlockable keys; generalize as "difficulty profiles" that scale trainer levels and AI.
  - bw2: `src/ov332/key_system_*.c`, `src/ov012/scrcmd_keysystem.c`, `src/system/key_data_savedata.c`, `key_info.c` · Nova: `addons/nova_rpg/game/mecanicas_combate.gd` (mechanic flags) · deps: M3-01 · area: core · size: M
  - test: level adjustment per mode equals the decomp.
- [ ] **M6-11 Pass Powers** `bw2` `EXTRA`: temporary boosts (exp, catch, encounter odds; Lucky Encounter rows already in `enc_pokeset.c`).
  - bw2: `src/system/pass_power.c`, `src/ov012/pass_power_check.c`, `src/ov014/event_pass_power.c`, `src/ov156/field_pass_power.c` · Nova: none · deps: M2-12, M2-15 · area: core, ui · size: M
  - test: each power applies at the same point in the formula as the decomp.
- [ ] **M6-12 Dowsing machine** `bw2` `NICE`.
  - bw2: `src/ov086/dowsing.c` · Nova: none · deps: M3-08 · area: ui · size: S
  - test: range and direction readout equal the decomp.
- [ ] **M6-13 Gym and dungeon puzzle kit** `rpg` `NICE`: reusable components (switch floors, lifts, moving platforms, rotating gates, push blocks, dark rooms).
  - bw2: `src/ov091`–`ov101` (`gym_*`), `ov102`–`ov133` (`gimmick_*`), `src/ov090/gimmick_state.c`, `src/system/gimmick_savedata.c` · Nova: none · deps: M1-06 · area: nodes, core · size: L
  - test: each component has a headless test and replicates in multiplayer.
- [ ] **M6-14 Mystery Gift by code** `bw2` `NICE`: redeem signed gift codes offline (Pokémon or items), one per save.
  - bw2: `src/ov197/mystery*.c`, `src/system/mystery_data.c`, `src/ov012/mystery_gift_pokemon.c` · Nova: none · deps: M2-02 · area: core, ui · size: M
  - test: signature verification; replay of a code fails.
- [ ] **M6-15 Xtransceiver-style scripted calls, Mail, Habitat Dex** `bw2` `EXTRA`.
  - bw2: `src/ov259/local_tvt_*.c`, `src/ov215/mail*.c`, `src/ov303/pokedex_habitat*.c` · Nova: none · deps: M1-07 · area: ui · size: M each
  - test: per feature.

Out of scope (no Tessera equivalent or depends on Nintendo services): GTS, Wi-Fi Club, Global Link, Dream World, PokéTransfer, IR, DS Download Play, Unova Link cross-version, Xtransceiver video (ov000–011, 029–032, 173–182, 189–201, 214, 253, 257, 260–263, 312, 331, 338).

---

## Editor and app tasks

- [x] **E-01 Map editor canvas** (done: `docs/dev/MAP_EDITOR.md`, porymap-style; `TEditorMap`, `TMapView`, `TTilePalette`, `TTileStamp`, `TMapHistory` undo, fill, resize, collision and elevation through `TDataTiles`; the 256×256 mobile budget not measured) `rpg` `MUST`: replace the `TMapCanvas` placeholder.
  - Tile layers, collision layer, elevation painting (0, 1–14, 15), behavior painting by name, autotile, fill and select, undo/redo, zoom/pan, touch gestures; reads and writes TileMapLayers as `TesseraMap.build_grid` expects.
  - bw2: `src/ov036/map_attr.c` (per-cell attributes) · Nova: `main/Tool/editor_mapas/` (`nucleo/herramientas`, `nucleo/historial/comandos`, `nucleo/tileset`, `ui/paleta`, `ui/lienzo`), `docs/EDITOR_MAPAS.md` · deps: none · area: app · size: XL
  - test: an edited map builds the same `TMapGrid` as the Godot editor; 256×256 map stays responsive on mobile.
- [x] **E-02 Map properties** (done: `TMapProperties` .tres, extended by `TBw2MapProperties`; app panel `TMapPropertiesPanel`, `tests/app/test_editor_map_properties.gd`) `rpg`+`bw2`: music (per season), weather, place name, camera, flags (run, bike, Escape Rope, fly-from, fly landing); `bw2` adds encounter table and battle background.
  - bw2: `res/field/zones/zone.schema.json` fields · Nova: inspector metadata · deps: E-01 · area: app · size: M
  - test: values round-trip into the map scene.
- [ ] **E-03 Event editor** `rpg` `MUST` (2026-11-29: events are placed and edited, `TMapEvent`, `TEventInspector`, the module's `TBw2EventPanel`, `tests/app/test_map_events.gd`, `test_bw2_events.gd`; warp auto-pairing and the movement preview not checked): place and edit NPCs (sprite, movement type with preview, event type, sight range, spawn flag, script), signs, warps (pick the destination visually and auto-pair), triggers, map scripts.
  - bw2: `res/field/events/events.schema.json` · Nova: `main/Tool/editor_mapas/nucleo/eventos/`, `ui/inspector` · deps: E-01, M1-04 · area: app · size: L
  - test: warp-pair validation; NPC movement preview uses `TNpcController`.
- [ ] **E-04 World view** `rpg` `NICE` (2026-11-29: connections are edited per map, `TMapConnections`; no region view or Fly map): arrange maps into a region, connections or chunks, region map editor for Fly.
  - bw2: map matrices (`docs/data.md`), `src/ov144/townmap_data.c` · Nova: `main/Tool/region/` · deps: M1-03 · area: app · size: M
  - test: connected edges line up; unreachable map warning.
- [ ] **E-05 Script editor** `rpg` `MUST` (2026-11-29: not started): syntax highlight, completion of commands/flags/vars/text keys, inline errors, go-to-definition, "extract text to `game.csv`".
  - bw2: `include/asm/field_script.inc` (command shapes) · Nova: `tools/vscode/`, `addons/nova_script/compiler/` · deps: M1-05 · area: app · size: L
  - test: compiling the whole template has zero errors; i18n validation covers script text.
- [ ] **E-06 Dialogue and text editor** `rpg` `MUST` (2026-11-29: not started; `tests/app/test_i18n.gd` checks the CSV files): edit `game.csv` per language side by side, placeholders, missing-translation report.
  - bw2: text control codes (`docs/data.md` "Text") · Nova: `tpl/translations` · deps: I18N test · area: app · size: M
  - test: `test_i18n` rules enforced on save.
- [ ] **E-07 Pokémon database editor** `bw2` `MUST` (2026-11-29: only the art, `TSpeciesGraphicsScreen` and the bulk import `TSpeciesBulk`, `docs/dev/SPECIES_GRAPHICS.md`; no editor for stats, learnsets or evolutions): species, forms, learnsets, evolutions, Pokédex text, sprites and icons slots, cry.
  - bw2: `res/pokemon/species.schema.json` · Nova: `main/Tool/battle_lab`, Datos tab on branch `claude-nova-datos` · deps: M2-01 · area: app · size: L
  - test: validation (stat totals, learnset sorted, evolution targets exist).
- [ ] **E-08 Move, ability, item and type editors** `bw2` `MUST` (2026-11-29: not started): each effect picks from the implemented handler list.
  - bw2: `res/moves/move.schema.json`, `res/items/item.schema.json` · Nova: `addons/nova_battle/data/*` · deps: M2-04, M3-05 · area: app · size: L
  - test: unknown effect ids are flagged.
- [x] **E-09 Encounter table editor** (done: `TEncountersPanel`, `tests/app/test_map_encounters.gd`; the slot limits not checked) `bw2` `MUST`: slots per method, odds preview, seasons, variants, assign to maps.
  - bw2: `encounters.schema.json` · Nova: `encounter_table.gd` inspector · deps: M2-12 · area: app · size: M
  - test: slot count limits (12/5) enforced.
- [ ] **E-10 Trainer editor** `bw2` `MUST` (2026-11-29: a trainer is set on a character in the map editor, its `Pokemon` component: name, team, sight, texts, base money; no editor of its own, AI flags or "fight now"): class, party, AI flags, prize, items, texts, battle type, test battle button.
  - bw2: `docs/data.md` "Trainers" · Nova: `trainer_data.gd`, `main/Tool/battle_lab` · deps: M3-01 · area: app · size: M
  - test: "fight now" runs the battle in the app.
- [ ] **E-11 Mart, trade, gift and grotto editors** `bw2` `NICE` (2026-11-29: marts done, `TMartsPanel`, `tests/app/test_marts_panel.gd`; trades, gifts and grottoes not).
  - bw2: `shops.json`, `trade.schema.json` shapes · Nova: inspector only · deps: M3-09, M4-12 · area: app · size: S
  - test: lists validate item and species ids.
- [ ] **E-12 Asset import pipeline** `rpg`+`bw2` `MUST` (2026-11-29: developer scripts in `tools/pokebw2/` and `tools/pokeemerald/`, and the app's species bulk import; no general import in the app for sheets, cries, BGM loops or tilesets): overworld sheets (frame layout like BW2's 24-frame 32/64 px frames, configurable), battle sprites (front/back, shiny palette), icons, cries, BGM loops (loop points), tilesets.
  - bw2: `docs/data.md` "Field actors", `docs/cells-and-animations.md` · Nova: `scripts/assets/nova_asset_importer.gd` · deps: E-01 · area: app, data/tools · size: M
  - test: bad frame sizes rejected with a clear message.
- [ ] **E-13 Playtest from the editor** `rpg` `MUST` (2026-11-29: the editor's play runs the project, `TProjectRunner`, `tests/app/check_play_new_project.gd`; starting at the current cell with a debug party not checked): run from the current map/cell with a debug state (party, flags) on desktop and mobile.
  - Nova: `addons/nova_embed/` (Play tab), `docs/JUGAR_EN_NOVA.md` · deps: M1-01 · area: app · size: M
  - test: starts within a few seconds; returns to the editor cleanly.
- [ ] **E-14 Battle lab** `bw2` `NICE` (2026-11-29: not started; the debug menu starts wild battles): set up any battle with seeds, step turns, view the RNG and server log.
  - Nova: `main/Tool/battle_lab/`, `docs/BATTLE_SIMULATOR.md` · deps: M2-07 · area: app · size: M
  - test: exports a regression fixture.
- [ ] **E-15 Project doctor** `rpg`+`bw2` `NICE` (2026-11-29: not started): unreachable maps, unpaired warps, flags set but never read, missing translations, unused assets, missing data references.
  - deps: E-03, E-05 · area: app · size: M
  - test: runs headless in CI for the templates.
- [ ] **E-16 Importers** `bw2` `NICE` (2026-11-29: encounter tables from pokebw2 and pokeemerald, `TBw2EncounterImport`, and pokeemerald maps, `tests/pokebw2/test_emerald_maps.gd`; no PBS, CSV or Showdown importers): run locally on the user's machine; output goes into the user's project only; nothing bundled.
  - Sources: CSV/JSON in Tessera's schema; Essentials PBS text files; Showdown-format JSON supplied by the user; pokebw2 `res/` JSON from the user's own decomp build.
  - deps: M0-03 · area: data/tools · size: M
  - test: a synthetic fixture for each source format.

## Cross-cutting

- [ ] **X-01 Save format and versioning** `rpg` `MUST` (2026-11-29: `TSave`, `docs/dev/SAVE.md`: sections with versions and migrations, backup, `tests/save/test_save.gd`; the autosave on app pause is not done, and the header fields were not checked against this list).
  - One file per slot: header (magic, format version, game id, game version, timestamp, checksum), then named sections registered by systems (`player`, `flags`, `party`, `boxes`, `bag`, `dex`, ...), each with its own version and a migration function.
  - Encoding: `var_to_bytes` without objects (never decode objects), or JSON for debug builds.
  - Write a temp file and rename it; keep a `.bak`. Autosave hook on `NOTIFICATION_APPLICATION_PAUSED` (mobile).
  - bw2: `src/system/save_table.c`, `save_control.c` (block list, incremental save) · Nova: `game_state.gd` · area: core · size: M
  - test: fuzzed truncated/corrupted files never crash; old fixtures migrate.
- [ ] **X-02 RNG policy** `rpg`+`bw2` `MUST` (2026-11-29: encounters use the BW2 LCG and battles Showdown's PRNG; gameplay code still calls `randi()`/`randf()`, for example `t_script_commands.gd` and `t_battle_random_ai.gd`; no lint test).
  - Field stream (BW2 `GFL_RandomLC`), battle stream seeded per battle (`btl_main.c` → `BtlCalc_Init`), daycare and dungeon LCGs, MT for what BW2 uses MT for.
  - NPC movement keeps Tessera's per-controller emerald LCG (documented deviation, needed for multiplayer determinism).
  - In multiplayer the authority owns seeds for shared outcomes; cosmetic randomness stays local.
  - Clock source abstracted (system time, in-game time, test override).
  - test: no `randi()` / `randf()` in gameplay code (lint test).
- [ ] **X-03 Mobile performance budget** `rpg` `MUST` (proposed numbers, to confirm on a reference mid-range Android; 2026-11-29: caching and lazy loading in `docs/dev/PERFORMANCE.md`, profiling scripts `tests/app/profile_loads.gd`, `profile_wild.gd`; no benchmark test with thresholds):
  - field tick ≤ 2 ms with 40 actors;
  - no steady-state allocations;
  - map load ≤ 300 ms;
  - battle turn resolution ≤ 5 ms;
  - battle scene at 60 fps;
  - data loaded lazily per species/move (no full-dex load at boot);
  - RAM ≤ 300 MB for game + data.
  - test: a headless benchmark test with thresholds; text printing and particle systems profiled.
- [ ] **X-04 Game text i18n** `rpg`+`bw2` `MUST` (2026-11-29: CSV keys, `TLocale`, `docs/dev/I18N.md`, `tests/app/test_i18n.gd`; Pokédex names and Showdown's battle texts are English only).
  - All game text is keys in `game.csv`, or per-language columns in data files for big tables (species/move/item names and descriptions), chosen in Q9.
  - Named placeholders for names and numbers; plural keys.
  - Grammatical gender and articles (BW2 handles them in `src/system/wordset.c`, item `name_article` in `docs/data.md`).
  - Nicknames and player names are never translated.
  - Network carries ids, never text (NETWORKING.md rule).
  - test: `test_i18n` extended to data files and scripts.
- [ ] **X-05 Multiplayer authority matrix** `rpg`+`bw2` `MUST` (2026-11-29: movement, warps and talking are validated by the host, `tests/net/`; no party legality checker, link battles or trades).

  | System | Runs on | Validated by host |
  |---|---|---|
  | Movement, warps | client predicts | yes (exists) |
  | NPC talk, shared world objects (boulders, items marked shared) | host | yes |
  | Story flags, party, bag (single-player progress) | owner peer | no (co-op trust) unless competitive mode |
  | Wild battles | owner peer | no (Q8) |
  | Link battles | host battle server | yes: party legality, actions legal each turn |
  | Trades | host two-phase commit | yes: legality, ownership, no duplicates |
  | Facilities, missions, Join Avenue visits | host | yes |

  - Party legality checker (stats from data, moves learnable, IV/EV ranges, PID-consistent nature/gender/shiny) needed for M5.
  - test: loopback tests with a malicious client fixture.
- [ ] **X-06 Data and legal pipeline** `rpg`+`bw2` `MUST` (2026-11-29: not started, and the tree now goes against it: Showdown's dex data, `battle/showdown/dex_data/`, and pokebw2 art and sounds brought by `tools/pokebw2/` are in the repository; the owner decides whether this task still holds).
  - Templates ship only placeholder data and art made for Tessera (like `tools/templates/make_base_template.gd`): a handful of original "monsters" and moves so the template is playable.
  - CI check forbids pokebw2 `res/`, NoomEngine `extraido/`, `graphics/characters/bw2/` and Showdown data from entering the tree.
  - Docs explain bring-your-own-data.
  - test: CI grep for known species/move names in shipped data.
- [ ] **X-07 Fidelity verification** `bw2` `MUST` (2026-11-29: seeded vectors and odds only for encounters; no `docs/dev/pokebw2/FIDELITY.md`): golden vectors (M0-05), seeded battle regressions, statistical tests for odds, plus a `docs/dev/pokebw2/FIDELITY.md` table: system, decomp function, test, known deviations.
  - Known deviations to record: Tessera checks ledge landing cells; per-controller NPC RNG; 2D elevation instead of BW2 heights; 60 Hz tick (verify BW2 field tick rate, Q4).
- [ ] **X-08 Input mapping** `rpg` `MUST` (2026-11-29: `TGameInput` maps A interact, B cancel/run, X menu, + pause, − multiplayer, with the touch pad and `tests/ui/test_controls_menu.gd`; no Y registered item): A confirm/talk, B cancel/run (`run` exists), X menu, Y registered item (BW2 Y shortcut, `src/ov036/shortcut_menu.c`), + pause, − multiplayer.
  - BW2's bottom-screen touch UIs (battle commands, C-Gear, bag) become touch-friendly overlays.
  - test: every new screen passes the existing controls/touch tests.
- [ ] **X-09 One screen instead of two** `rpg`+`bw2` `MUST` (2026-11-29: the game is landscape, 640×360 stretched; battle, party, summary, bag and box are laid out for it; no portrait rules): decide the layout for content that BW2 splits over two screens (battle info top / commands bottom, Pokédex, box). Portrait and landscape rules per screen.
  - test: `TUiFit` checks at phone sizes.
- [ ] **X-10 Documentation per system** `rpg`+`bw2` `MUST` (2026-11-29: `docs/dev/` and `docs/dev/pokebw2/` cover most systems; `docs/user/pokebw2/` does not exist): `docs/dev/pokebw2/<SYSTEM>.md` with the bw2 references and deviations; user guides in `docs/user/pokebw2/`.

## What the decomp does not settle

- **Code matching is complete.** All 1,792 source files in b2_us's `delinks.txt` are `complete`; `docs/nonmatching-functions.md` lists none in C, plus one asm-only function (`arc_tool.c` `ArchiveMoveImageTop`, archive I/O, no gameplay effect). Formulas can be read straight from C.
- **Meaning is not complete.**
  - 17 address-named functions remain (e.g. `func_ov167_021bc6ac`, `func_ov167_021b1670`, `func_ov167_021bd880`, `func_ov167_0219e3c8` in the battle overlay; `func_ov036_0218fd18`..`func_ov036_02194dec` in the field overlay).
  - Many `unk*` fields: roughly 29 distinct in ov167, 37 in ov036, 34 in ov012, 58 in `src/system`.
  - Read the code itself, not only the names: swan's names are imported and can be wrong.
- **Scripts.**
  - Script plugins 14–16 (overlays 66–68: DNA Splicers/Terrakion, Meloetta's Relic Song, Swords of Justice) are not identified.
  - About 2,500 bytes of field scripts stay undecoded (`docs/scripts.md`).
  - Plugin commands are partly `PluginN_CmdNNNN`.
  - None of this blocks the generic script VM; it only matters when copying BW2 command semantics one-to-one.
- **Data meanings.** Some fields and records are still numbered:
  - `ACTOR_EVENT_TYPE_3` and other numbered event types;
  - `OBJ_CODE_80`-style numbered actors;
  - 81 unnamed area records;
  - the area variant selectors `func_02018f60` / `f78` / `f90` in `fieldmap.c`;
  - PWT `WbtTournamentInfo.unk5` / `unk0_7`.
- **3D field.** BW2's field is 3D (map models, `field_map_chunk_height.c`, `height_ex.c`, a 3D camera). Tessera's 2D grid with emerald-style elevation is an approximation, and rails (M4-16) and camera framing cannot be 1:1.
- **Versions.** Black 2 and White 2 differ (encounters per version, Black City / White Forest, Black Tower / White Treehollow). Tessera models them as "variants" of one project.
- Native port notes (`docs/porting-notes.md`) cover only the network libraries, which are out of scope.

## NoomEngine porting notes

- Port candidates are logic only. All of it is Spanish-named and commented, so it needs a rewrite to Tessera rules (English, no comments, static types, `TWorld` core).
  - Encounters: `addons/nova_rpg/encounters/`.
  - Capture, exp and growth: `game/capture_calc.gd`, `exp_rules.gd`, `growth_rate.gd`.
  - Evolution, Pokédex, seasons, weather, followers, message box, warps, travel and connections: `addons/nova_rpg/evolution/`, `pokedex/`, `season/`, `weather/`, `rpg_followers.gd`, `rpg_message_box.gd`, `rpg_warp.gd`, `rpg_map_travel.gd`, `rpg_map_connection.gd`.
  - UI flows in `tpl/scripts/` (summary, party, storage, bag, shop, save, blackout, name input, new-game intro).
  - Map-editor core: `main/Tool/editor_mapas/nucleo/`.
- Nova's field core is a pokeemerald port (`RpgMap`, `ObjectEvent`, `PlayerAvatar`). Tessera already has its own BW2-checked core; don't port Nova's.
- Nova's battle engine is a Showdown transpile (`addons/nova_battle/sim/ps/`, 249 mod files). It is accurate to Showdown's gen5 mod, not to `btl_server_flow.c` event order (Q2).
- Work exists on unmerged Nova branches (`seguimiento_claude/RAMAS_PENDIENTES.md`: trainer sight, gym, badges, trainer card, Data tab, 3D editor phase 2). Check those before reimplementing M3-02 and M3-10.

## Decisions

- **Assets (2026-11-25).** Tessera ships no ROM extractor and no ROM tooling. Assets and data enter a project only through the generic importers (E-16), run by the game maker on their own files.
- **Battle engine (2026-11-25).** Tessera has no battle engine yet. The choice in Q2 stays open; M2-06 and later battle tasks wait for it.

## Open questions for the user

Answers are deferred; the numbering is kept stable.

2. **Battle engine.** (No engine exists yet.) Write a new BW2-faithful engine following `btl_server_flow.c` and its handlers (recommended, matches the "faithful to BW2" goal and the host-authority model), or port Nova's Showdown transpile (multi-gen, Mega/Z/Dynamax/Tera, already working, but not BW2's event order)? If new: allow later-generation mechanics (Fairy type, gen 6+ crit multiplier, abilities) as opt-in rule profiles?
3. **Script language.** Keep Poryscript-like text (Nova `.pks`), a Tessera-specific text DSL, or a visual event editor that compiles to the same VM? Mobile editing argues for visual plus text.
4. **Field fidelity.** BW2's field is 3D and its logic tick rate needs checking against Tessera's 60 Hz. Is 2D only (no rails, approximate camera) acceptable for v1? Is a 3D field (Nova has one) ever in scope?
5. **Battle animations.** Ship an animation system and editor (M4-19, XL), or only generic per-type/category effects that makers can replace?
6. **Pokémon followers** (not in BW2): answered, yes: option `pokebw2/followers` (0..6, default 1), `docs/dev/FOLLOWERS.md`.
7. **Clock.** Real clock for seasons/day periods (BW2) or an in-game clock option; protect against clock cheating?
8. **Multiplayer trust.** Is co-op trusted (wild battles and progress client-side), or must there be a "competitive server" mode where the host validates everything (much larger scope)? Is there a dedicated server later?
9. **Big data text.** Species/move/item names and descriptions in `game.csv` (thousands of keys) or per-language columns inside the data files?
10. **Vector generator.** Is compiling decomp functions on the developer's machine to produce numeric test vectors acceptable (nothing from it shipped)?
11. **Template content.** Ship an original mini-dex (e.g. 10–20 original creatures) so the Pokémon template is playable out of the box?
12. **Online features scope.** Which of the lobby, trades, link battles, Join Avenue visits and Funfest-style co-op are worth doing over Tessera multiplayer, and in which milestone?
13. **Versions.** Should projects support two variants (Black 2 / White 2 style) built from one source?
