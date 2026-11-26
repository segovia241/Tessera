# Field Surf

Surf on the map: start it facing water, ride on the water, land by walking onto land. The generic
part (water rules, the start sequence, how a surfing character is drawn, network sync) is `rpg`; the
Pokémon part (who can surf, the question, the Pokémon ridden) is `pokebw2`.

## Files

| File | What |
|---|---|
| `addons/tessera_runtime/core/t_world.gd` | Water rules: `check_step(HOP)` into water, `LEAVE_WATER`, `can_enter_water_at`, `can_land_at` |
| `addons/tessera_runtime/field/t_surf.gd` | `TSurf`: asker, `start`, blocked starts, debug placement |
| `addons/tessera_runtime/nodes/tessera_actor.gd` | Surf sheet, mount, bobbing, `set_surfing` (the shared block at the end of the file) |
| `addons/tessera_runtime/nodes/tessera_player.gd` | Interact that finds nobody calls `TSurf.on_interact` |
| `addons/tessera_runtime/nodes/tessera_network.gd` | `wear(path)`, `--look=`, the surf sheet of remote nodes |
| `addons/tessera_pokebw2/field/t_bw2_surf.gd`, `tessera_boot.gd` | `TBw2Surf`: condition, question, mount |
| `addons/tessera_pokebw2/field/t_bw2_field_move.gd` | `TBw2FieldMove`: the HM pose and cut-in between "used Surf!" and the start (`FIELD_ANIMATIONS.md`) |
| `addons/tessera_runtime/save/t_save.gd`, `t_game_state.gd` | `swimming` saved with the location and restored on Continue |
| `addons/tessera_pokebw2/debug/t_bw2_debug.gd` | Debug entry "Surf here" (`TBw2Debug.SURF`) |
| `tools/demo/make_bw2_characters.gd` | Also writes `<name>_surf.png` from NoomEngine's `surf.png`, and the pose strips `<name>_field_move.png`, `<name>_item_use.png` |

## How it runs

1. `TesseraPlayer.poll_input`: interact finds no character → `TSurf.on_interact(player)`. When an
   asker is registered and `TSurf.water_ahead` gives a cell (not already swimming, standing still on
   a free cell, the facing cell is water and `check_step(HOP)` passes), the asker is called.
2. `TBw2Surf.ask`: does nothing unless the game flag `FLAG_CAN_SURF` (`TBw2Flags.CAN_SURF`, on by
   default, `FLAGS.md`) is on, `required_flag` (empty by default) is set when there is one, and a
   party Pokémon that is not an Egg knows Surf. It locks the player, asks `BW2_SURF_ASK` with Yes/No,
   on Yes says `BW2_SURF_USED` with the Pokémon's name, plays `TBw2FieldMove.use` (the HM pose, the
   cut-in, the walking frames again: `global_10000` `L_005C`, `PlayHMCutInEffect`,
   `PlayerSetSpecialSequence 1`) and calls `TSurf.start`.
3. `TSurf.start`: locks the controller, shows the mount on the water cell
   (`TesseraActor.show_surf_mount_at`), waits `WAIT_TICKS` (15, pokebw2's `SURF_STATE_WAIT`), then
   `try_step(facing, HOP)`. The hop sets `TActor.swimming` when it starts; the player is unlocked when
   it ends.
4. On the water `TPlayerController` moves at `swim_speed` (`FAST`), never runs, never jumps ledges.
5. Pushing toward land gives `LEAVE_WATER` and the controller hops off (`HOP`); `swimming` clears when
   the hop starts.

Every `TesseraActor` draws from `TActor.swimming`, so remote players need nothing else:

- `set_surfing(swimming)` is called when `swimming` changes (once per change, so a state set by hand
  stays until the water changes it). Followers hide on it.
- Riding (`is_riding()`): on the water, and during the hop back to land; not during the hop in
  (pokebw2 jumps in the walking form and changes form after landing, and changes back after the
  jump out).
- While riding the sprite is `resolved_surf_sheet()` (the export, else `<sheet>_surf.png` beside the
  sheet), the shadow is hidden and the character and its mount bob together.
- The mount (`resolved_surf_mount()`, 3 frames: down, up, left, right flipped) is drawn under the
  sprite, centred `SURF_MOUNT_RISE` (8) pixels above the feet: under the character while riding, on
  the water cell during the wait and the hop in, and left on the water cell during the hop out.

## Network

`TActor.swimming` already travels: `HOP` steps are validated by the authority with the same
`check_step`, and the enter and snapshot messages carry `FLAG_SWIMMING`. No message was added and
no channel is used. Remote nodes get their sheet from the player's appearance and find the surf
sheet beside it, so a remote Rosa surfs as `rosa_surf.png` on every peer that has the file.
`TesseraNetwork.wear(path)` (command line `--look=res://...`) sets the appearance and dresses the
local player in it, again on every map the session moves to. `tests/net/test_net_surf.gd` (Nate
hosts, Rosa joins) and the guest of `test_net_map_change` (Rosa) use it.

## Port table

| Behavior | pokebw2 | NoomEngine | Tessera |
|---|---|---|---|
| Start condition | `FieldInteract_GetTileScript`: `CheckSurfHeightAllow` + `GameData_FindPartyPkmByMove(MOVE_SURF)` (first non-Egg) | `try_start_surf`, `is_facing_surfable_water` (Emerald) | `TSurf.water_ahead` + `TBw2Surf.allowed` |
| Tiles | `CheckSurfBeginTiles`: current tile not blocking, front water and not blocking (or a surf edge) | collision `ELEVATION_MISMATCH`, player at elevation 3, surfable behavior | `check_step(HOP)`: water, not blocked, no character at the water's level, actor at 3 or at the water's elevation |
| Badge | none in field (`EventSurfCall_Check`) | `can_surf` | game flag `FLAG_CAN_SURF`, on by default (`tessera/flags/FLAG_CAN_SURF` turns it off); optional `TBw2Surf.required_flag` |
| Question | `global_10000` Script_3: "The water is a deep blue... Would you like to surf on it?" | asked by the game's script | `BW2_SURF_ASK`, Yes/No, cancel = No |
| Used message | "{0} used Surf!" (`Global10000_Text_UsedSurf`), the window closes, then the HM pose and cut-in | `TEXTO_USA_SURF`, then `usar_mo` (pose, `CorteMOBW2`) | `BW2_SURF_USED`, then `TBw2FieldMove.use` |
| Save and Continue | `PlayerState.exState` saved in `SaveLocation` (`player_savedata.c`); `FieldPlayerGrid_Create` runs sequence 4 (surf form, `FldeffSurfPokemon_Start` with BOB follow, surf BGM) | `ponerse_a_surfear` on its 3D map | `TGameState.swimming`; `TSave.map_started` sets `TActor.swimming` again when the saved cell is still water |
| Start sequence | `FieldSurfTCB_Callback`: Pokémon on the water, wait 15, `ACMD_JUMP_1`, form change | `SurfTask` (Emerald: field move pose, blob, jump) | mount at the cell, 15 ticks, `HOP` |
| Speed | `FieldPlayerGrid_UpdateSurfMove` `ACMD_WALK_4F` | `PLAYER_SPEED_FAST` | `swim_speed = FAST` |
| Bobbing | `FldeffSurfPokemon_UpdateGrid`: 1..4 by 0.25 a frame, player and Pokémon together | `UpdateBobbingEffect` | `SURF_BOB_MIN`..`MAX` in quarters, 0..3 px |
| Landing | `CheckSurfExitEvent`: no collision, not water, `IsSurfExitPathClear` | `CanStopSurfing`: land at 3, nobody there | `LEAVE_WATER`: land at the swimmer's elevation or 3, nobody at the land's level |
| Followers | hidden while surfing | `rpg_followers` hides on `FLAG_SURFING` | `TFollowers` hides on `is_surfing()` |
| Surf sheet | player form `SURF` | `graphics_surfing` (`<nate|rosa>/surf.png`) | `surf_sheet` / `<sheet>_surf.png` |
| Pokémon ridden | 3D model (arc 49) with a wake | pokeemerald `surf_blob.png` | the same `surf_blob.png` |

## Not ported

- Surf edges (`MapTile_IsSurfEdge`, jumping two cells over a shore strip, `ACMD_JUMP_2`): Tessera
  has no such behavior yet; a module can add one with a move resolver.
- The wake and the splashes (`FLDEFF_SURF_POKEMON_SPLASH`), the 3D Pokémon model. The HM cut-in is
  a 2D approximation of the 3D one and plays a cry only when the game adds cry files
  (`FIELD_ANIMATIONS.md`).
- The surf music (`SEQ_BGM_NAMINORI`, also chosen on Continue): Tessera does not change the music
  while surfing yet (`TBw2MapProperties.bike_surf_music` is only a field).
- "Surf can't be used if you have someone with you" (partner) and Dive, Waterfall, rails.
- Pausing every NPC while the question is open (`ActorsPauseAll`); only the player is locked.
- Using Surf from the party menu (`EventSurfCall_*`): there is no field-move entry in the party
  screen yet.
- Bike sheets (`bici.png`, `bici_quieto.png`) were not converted: Tessera has no bike.
- The hop is the core's `HOP` (32 frames, Emerald's jump special), not pokebw2's `ACMD_JUMP_1`.
- Continue checks that the saved cell is still water; pokebw2 restores the form without looking at
  the tile (a map edited after the save leaves the player on foot in Tessera).

## Art credits

| Used for | Source | Credit |
|---|---|---|
| Nate and Rosa surf sheets (`templates/pokebw2/assets/bw2/characters/nate_surf.png`, `rosa_surf.png`) | NoomEngine's template `graphics/characters/bw2/<nate|rosa>/surf.png`, extracted from pokebw2; rows reordered to down, up, left, right and the frame repeated in 3 columns by `tools/demo/make_bw2_characters.gd` | Black 2 / White 2 |
| Rosa's walking sheet (`rosa.png`, already in the template) | NoomEngine's `graphics/characters/bw2/rosa/andar_correr.png` | Black 2 / White 2 |
| The Pokémon ridden (`addons/tessera_pokebw2/art/emerald/field/surf_blob.png`) | NoomEngine's template `graphics/field_effects/surf_blob.png`, from pokeemerald | Emerald |

## Tests

- `tests/core/test_surf.gd`: Emerald elevations (in from 3, not from 4, landing on 3, not on 4,
  nobody on the shore), detection, asker, the start (mount waiting, lock, busy), surf sheet, mount,
  bobbing, speed, landing, blocked starts, debug placement.
- `tests/pokebw2/test_bw2_flags.gd`: `FLAG_CAN_SURF` off by the project setting, a script gives
  the badge and the flag, and Surf is offered only afterwards.
- `tests/pokebw2/test_bw2_surf.gd`: the condition (Egg, first Pokémon, flag), the question on Route
  104 (No stays, Yes surfs as Nate), the debug entry.
- `tests/net/test_net_surf.gd`: Nate hosts surfing (snapshot), Rosa joins and surfs and lands
  (steps), each drawn with their own surf sheet.
- `tests/pokebw2/test_continue_surfing.gd`: save on the water of Route 104 with two followers,
  Continue surfing (cell, facing, surf sheet, mount, bobbing, followers hidden), swim and land
  (followers out); a save on land and an old save continue on foot.
- `tests/pokebw2/test_bw2_field_move.gd`: the order of the start (message, pose, cut-in, mount, hop).
- Captures: `tests/ui/scene_lib/capture_surf.gd`, `capture_field_moves.gd` (`continue_surfing.png`).
