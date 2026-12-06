# Field moves and their obstacles

Cut, Rock Smash, Strength, Surf and Waterfall used on the map: who uses them, the obstacles they
clear and the party screen's entries. The generic part (pushing a character, the waterfall
behavior and its climb, interact handlers) is `rpg` (`TFieldObstacles`); the Pokémon part (who uses
a move, the questions, the HM pose and cut-in, the obstacles as events, the party screen) is
`pokebw2`. Surf itself is in `SURF.md`.

## Who uses a move

`TBw2FieldMoves.user(party, move)`: the first party Pokémon that is not an Egg and knows the move
(B2W2: `PokePartyHasMoveAny`, `GameData_FindPartyPkmByMove`). With the game flag
`FLAG_FIELD_MOVES_WITHOUT_LEARNING` on (`TBw2Flags`, off by default, on in the Kuronia template's
`project.godot` through `addons/tessera_kuronia/app/module.gd`), when nobody knows it, the first that
can learn it, without taking a move slot (La Base de Sky's `USE_HM_WITHOUT_LEARNING_THEM`,
`get_pokemon_can_learn_move`).

"Can learn" (`TBw2FieldMoves.can_learn`) is the battle Dex's learnset (newest generation, with
forms and pre-evolutions) or B2W2's own compatibility: the newest generation dropped Cut, Strength
and Rock Smash from most species, so `addons/tessera_pokebw2/field/data/field_move_learners.json`
(made by `tools/pokebw2/import_field_move_learners.py` from pokebw2's `res/pokemon/<species>/data.json`:
HM01-06, TM70 Flash, TM94 Rock Smash, plus level, tutor and egg moves) is checked too. The table is
part of the Pokémon module, for every game (not only Kuronia), and is read only by
`TBw2FieldMoves.can_learn` for this rule: battle learnsets, TM compatibility and move learning
(`TBw2MoveLearning`, the battle Dex) do not use it and are unchanged (the owner's choice, 2026-12-06).

B2W2 asks for no badge in the field (`hm_event.c`, `CheckAllowHMEvent`). A game asks for one per
move with `TBw2FieldMoves.required_flags["cut"] = "FLAG_BADGE01_GET"` (Sky's `BADGE_FOR_CUT`...);
Surf also keeps `TBw2Surf.required_flag` and `FLAG_CAN_SURF`.

## Obstacles

| Move | How it is placed | What happens | B2W2 / Sky |
|---|---|---|---|
| Cut | A character with a `Pokemon` child (`TBw2FieldEvent`), kind `CUT_TREE` (editor: "Tree for Cut") | Talk: without a user "This tree looks like it can be cut down!"; with one the question, "<Pokémon> used Cut!", the HM pose and cut-in, the tree's break frames when its sheet has them (`<sheet>_break.png`, pose `poses/cut_break.tres`), the tree goes, `SEQ_SE_FLD_02` | `global_10000.s` Script_5 / Script_6: `CallCut`, 3 frames, `ActorDelete`, `SEQ_SE_FLD_02` |
| Rock Smash | Kind `ROCK_SMASH` ("Rock for Rock Smash") | The same with Sky's texts; the rock's break frames (`poses/rock_smash_break.tres`, 8 ticks each, Emerald's `sAnim_RockBreak`), then `TBw2Obstacles.rock_smash_sound` (`SEQ_SE_FLD_04`) | Not in B2W2; Sky's `pbRockSmash`, `pbSmashEvent`. No Rock Smash encounters |
| Strength | Kind `STRENGTH_BOULDER` ("Boulder for Strength"): its character becomes `pushable` | Talk asks; "used Strength!", pose and cut-in, "<Pokémon>'s Strength made it possible to move boulders around!". Until the player leaves the map, walking into a boulder pushes it one cell (the boulder walks 16 frames, the player steps in place 8, `SEQ_SE_FLD_03`). Talking again: "Strength made it possible to move boulders around." | Script_1 / Script_2, `EVENT_FLAG_0x0964`; `field_player_grid_event.c` `EventStrengthRockPush_Callback` (`ACMD_WALK_16F`, `ACMD_STAY_WALK_8F`) |
| Waterfall | The behavior `waterfall` painted on the map's Behavior / Collision data layer (`TBehavior.WATERFALL`: water carrying down) | Surfing and facing it from below, interact asks; "used Waterfall!", pose and cut-in, the player climbs every waterfall cell (`SEQ_SE_FLD_81`, landing `SEQ_SE_FLD_83`). Swimming onto it from above carries the player down without a question (`SEQ_SE_FLD_82`). A swimmer cannot swim up it | Script_7 / Script_8 / Script_16, `FieldWaterfallTCB` |

Removal is not permanent: the tree and the rock come back when the map is entered again (B2W2
`ActorDelete`, Sky `pbSmashEvent` erase). A game that wants it permanent gives the event a flag.

Strength's "on for this map" is the map flag `TBw2Obstacles.STRENGTH_FLAG`
(`TSave.state().map_flag`), cleared when a map starts.

## Party screen

`TPartyScreen.add_field_entries(hook)`: the menu of a Pokémon opened in field mode (not an Egg) lists
Summary, the field move entries, Switch, Item, Cancel (B2W2 `plist_sys.c` `PokeList_OpenMenu`). The
entries are the moves of `TBw2FieldMoves.MOVES` the Pokémon knows (one of its four moves), in that
order. A move it only can learn is never listed, also with `FLAG_FIELD_MOVES_WITHOUT_LEARNING` on (the
owner's choice, 2026-12-06): that rule works facing the obstacle on the map, not from the menu. Sky
lists only known moves too (`SHOW_HMS_IN_PARTY_MENU`). Choosing one checks the place: "You can't use that here."
(`PartyList_Text_CantUseHere`), "You're already surfing.", "This can't be used until a new Badge is
obtained." (the required flag); otherwise the menus close and the move runs without the question
(Script_2, Script_4, Script_6, Script_8). No new UI: the entries are lines of the existing menu.

## Files

| File | What |
|---|---|
| `addons/tessera_runtime/field/t_field_obstacles.gd` | `TFieldObstacles`: push (`TCollision.PUSH`, `can_push`), waterfall rules and `climb`, interact handlers, sounds |
| `addons/tessera_runtime/core/t_behavior.gd`, `t_collision.gd`, `t_actor.gd` | `WATERFALL`, `PUSH`, `pushable` |
| `addons/tessera_runtime/nodes/tessera_actor.gd`, `tessera_player.gd`, `tessera_map.gd`, `core/t_player_controller.gd` | `pushable` export; interact → `TFieldObstacles.on_interact`; `attach`; the push handler |
| `addons/tessera_runtime/audio/t_audio.gd` | `play_sfx`, `last_sfx` |
| `addons/tessera_pokebw2/field/t_bw2_field_moves.gd` | The rule, `required_flags`, the party entries |
| `addons/tessera_pokebw2/field/t_bw2_obstacles.gd` | Script commands `cuttree`, `rocksmash`, `strengthboulder`, the waterfall question, sounds |
| `addons/tessera_pokebw2/field/t_bw2_field_event.gd`, `t_bw2_field_events.gd` | Kinds `CUT_TREE`, `ROCK_SMASH`, `STRENGTH_BOULDER` and their scripts |
| `addons/tessera_pokebw2/screens/party/t_party_screen.gd` | `add_field_entries`, `say` |
| `app/modules/pokebw2/events/t_bw2_event_panel.gd` | The three kinds in the map editor's event panel |
| `tools/pokebw2/import_ui_sounds.py` | `fld_02`, `fld_03`, `fld_04`, `fld_81`, `fld_82`, `fld_83` |
| `tools/pokebw2/import_field_obstacles.py` | B2W2's cut tree (actor 108) as `templates/pokebw2/assets/bw2/characters/cut_tree.png` |
| `tools/pokebw2/import_emerald_objects.py` | Emerald's `breakable_rock`, `pushable_boulder`, and the `_break` strips of the tree and the rock |
| `tools/pokebw2/import_field_move_learners.py` | B2W2's field move compatibility |

## Graphics

An obstacle character without a sheet wears `TBw2Obstacles.default_sheet(kind)`: the project setting
`tessera/field/obstacle_sheets/<cut_tree|rock_smash|strength_boulder>`, else the Pokémon template's
(`DEFAULT_SHEETS`). A character with its own sheet keeps it. The Kuronia template sets the rock and
the boulder to its own art (`addons/tessera_kuronia/art/field/`, made by
`addons/tessera_kuronia/tools/make_field_obstacles.py` from `Kuronia Resources/tilesets/last/rocks.png`:
the cracked small brown rock, column 1 row 5, for Rock Smash; the whole small brown rock beside it,
column 0 row 5, for Strength; both 16 x 16, one cell). Kuronia's tile sheets have no tree that fits one cell (the smallest is
about 3 x 3 tiles), so its Cut tree is the template's until one is drawn; its rocks have no break
frames, so they vanish.

- Cut tree: B2W2's own (`res/field/actors/108/sprite.png`, 32x32). It has no break frames (B2W2's
  slash is a 3D effect, `fldeff_cut.c`): it vanishes. Emerald's `cuttable_tree` with its four break
  frames is also there for a game that wants them.
- Rock Smash rock and Strength boulder: Emerald's (`breakable_rock`, `pushable_boulder`). B2W2 has no
  Rock Smash and its boulder is a 3D model (`bigrock`, `OBJ_CODE_STRENGTH_ROCK`).

## Not ported

- Fly (no region map in Tessera), Flash, Dive, Headbutt (Headbutt is not a field move in B2W2).
- A boulder falling into a hole (`SEQ_SE_FLD_04`), boulder switches.
- The waterfall's splashes and camera zoom (`FieldWaterfallTCB`); the climb is a walk up the cells.
- The Cut slash and B2W2's 3D boulder.
- `ActorsPauseAll` while a question is open; only the player is locked.
- Rock Smash encounters and items (Sky `pbRockSmashRandomEncounter`).

## In the template

Petalburg Woods has one working Cut tree (`CuttableTree`, Emerald's tree with its break frames); the
other trees there stay decoration.

## Tests

- `tests/core/test_field_obstacles.gd`: the waterfall behavior, push (allowed, not allowed, into
  water, into a blocked cell, lock while moving, sound), the climb and being carried down, interact
  handlers.
- `tests/pokebw2/test_bw2_field_moves.gd`: the rule (flag off and on, Egg, knows first, required
  flag, Surf on the same rule), the party entries, and on Route 104 Cut, Rock Smash, Strength,
  Waterfall and Cut from the party screen.
