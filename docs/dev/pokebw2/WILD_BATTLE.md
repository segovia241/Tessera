# Wild battles

The battle half of a wild encounter: the field side (`docs/dev/WILD_ENCOUNTERS.md`) decides that a
wild Pokémon appears and calls `TBw2WildBattle.start(map, player, wild, context)`; this part plays
the battle with the player's real party on the existing battle scene and writes the results back.
Code: `addons/tessera_pokebw2/battle/wild/`, the screen `addons/tessera_pokebw2/screens/battle/`.
Test: `tests/pokebw2/battle/test_wild_battle.gd`. Captures: `tests/ui/scene_lib/capture_wild_battle.gd`.
Guide for game makers: `docs/user/pokebw2/WILD_BATTLE.md`.

## Files

| File | Class | Role |
|---|---|---|
| `t_bw2_wild_battle.gd` | `TBw2WildBattle` | The public API (`start`, `finished(outcome)`, `WON` / `RAN` / `CAUGHT` / `BLACKED_OUT`, `active`, `is_running`) and the controller: screen, session, Bag and Run, the `-bw2*` events, results, capture, blackout, return |
| `t_bw2_wild_setup.gd` | `TBw2WildSetup` | `TBattleSetup` from the party as it is now, plus the engine's "wild" option |
| `t_bw2_wild_engine.gd` | `TBw2WildEngine` | `TShowdownEngine` with the party's state, base PP for the wild side, `run` / `ball` / `item` choices, experience and levels |
| `t_bw2_wild_ai.gd` | `TBw2WildAI` | B2W2's wild AI: a random usable move |
| `t_bw2_capture.gd` | `TBw2Capture` | Capture formula and shakes |
| `t_bw2_escape.gd` | `TBw2Escape` | Escape formula |
| `t_bw2_experience.gd` | `TBw2Experience` | Experience, Exp. Share, boosts, EVs |
| `t_bw2_fx.gd` | `TBw2Fx` | The DS fixed point (`fx32`) the formulas use |
| `t_bw2_species_data.gd`, `data/species.json` | `TBw2SpeciesData` | Catch rate, base experience, EV yield (from pokebw2, `tools/pokebw2/battle/build_wild_species.gd`) |
| `t_bw2_heal_point.gd` | `TBw2HealPoint` | The blackout's destination in the game state; script special `HealPlayerParty`, command `setrespawn` |
| `tessera_boot.gd` | | Registers the screen `battle`, the boxes section and the script commands |
| `../../party/t_pokemon_boxes.gd` | `TPokemonBoxes` | Minimal PC boxes (save section `pokebw2.boxes`, 24 x 30), where a catch goes with a full party |
| `../../screens/battle/` | `TBw2BattleScreen` | The battle scene as a game screen, in its own 640x360 viewport, with a fade and the environment tint |

## Flow

1. `start` sets `active` and defers `run`. `run` builds the setup (`TBw2WildSetup.build`): eggs
   out, the first member able to fight leads, the others follow in party order (`indices`), each
   with its packed entry (nickname, item, ability, moves, nature, EVs, IVs, level, shininess) and
   the state a packed team cannot carry (HP, status, PP and their maximum with PP Ups, experience
   curve, learnset after its level, EVs, Pokérus, another trainer's).
2. The battle music (`SEQ_BGM_VS_NORAPOKE`, `music/battle_wild.ogg`, or `context.music`) starts at
   the encounter: `TBw2Encounters.play` calls `TBw2WildBattle.start_music` before the transition,
   which remembers the field's music. The map stops ticking (`auto_tick`) and the screen `battle`
   (layer 60, over the transition's 55) opens black; the encounter transition
   (`TBw2EncounterTransition.current().release()`) is released under it and the screen fades in.
   Players are locked by the screen stack.
3. `TBattleSession` runs `TBw2WildEngine` on its worker thread; p2 is `TBw2WildAI`. The scene is
   bound to p1 with `external_actions` (Bag and Run come back to `TBw2WildBattle`), `final_choices`
   (no Cancel after a Ball, an item or Run), the presenter's wild settings (`foe_name_key` "the
   wild {name}", `foe_appear_key` "A wild {name} appeared!", `foes_first`, `announce_end` off) and
   its `custom_events` for the engine's `-bw2*` lines.
4. Bag opens the bag screen (`choose` mode, pockets items / medicine / berries). A Ball is refused
   with two foes standing or no room in party and boxes, else it leaves the bag and the choice is
   `ball <id>`. A medicine asks for a party member (party screen, `choose`, with a `validate` that
   applies it to a copy), leaves the bag, and the choice is `item <id> <member>`. Anything else
   gets Juniper's "not now". Run is refused at once when `can_run` is false or the Pokémon is
   trapped (without Smoke Ball or Run Away), else the choice is `run`.
5. The engine plays them on Showdown's PRNG (deterministic, recorded, replayable), writes its
   lines and spends the turn with a forced `pass` for that slot.
6. The victory music (`SEQ_BGM_WIN1`, `music/win_wild.ogg`) starts as soon as the last wild
   Pokémon faints, before the experience is given, as B2W2's `ServerControl_CheckExpGain` does;
   a capture or a trainer's defeat starts it when the battle is over.
   At the end (`scene.finished`, then the thread is joined): results back to the party; then by
   outcome: caught
   (nickname, party or box, "transferred to BOX 1"), lost (blackout), else leave.
7. Leave: fade to black, close the screen, map ticking and the field's music back (after a
   blackout, the heal point's map plays its own), `session.close()`,
   `finished(outcome)`, `active` cleared. Followers rebuild themselves (party `changed`, screen
   closed).

## Formulas and sources (pokebw2)

| What | Source | Notes |
|---|---|---|
| Capture value, ball multipliers, dark grass, status, critical capture, shakes | `src/ov167/btl_server_flow_sub.c`: `CheckBallCapture`, `GetBallCaptureMod`, `GetDarkGrassCaptureMod`, `CheckCriticalCapture`, `ThrowBall` | fx32 exactly (`TBw2Fx`), the s32/u32 wraps kept. Balls: Poké, Great, Ultra, Master, Net, Dive, Nest, Repeat, Timer, Dusk, Quick; the rest x1 as in B2W2. Heal Ball heals and Friend Ball sets friendship 200 after the catch. Turn count = Showdown's turn - 1 |
| Escape | `src/ov167/btl_server_flow.c`: `ServerControl_Escape`, `ServerControl_EscapeSub`, `ServerEvent_CheckSureEscape` | Raw Speed (`storedStats`), `((s << 12) / f * 128 >> 12) + 30 * attempts` vs `BattleRandom(256)`, attempts capped at 30; Smoke Ball / Run Away sure. Trapping from Showdown's `trapped` |
| Experience | `btl_server_flow_sub.c`: `AddExpAndEVs`, `ScaleExpGainedByLevel`, `AddEVs`; `btl_calc.c`: `CalcBaseExpGain`, `fixed_round` | Exp. Share half split among holders, the rest among those that faced it and stand; `^2.5` scaling in fx32 with `FX_Sqrt`; traded and Lucky Egg x1.5; cap 100000 and the level 100 total. "Faced" is sampled after every simulator step |
| EVs | `AddEVs` | Macho Brace x2, Power items +4, Pokérus x2, in `sEVParams` order; caps are Tessera's `TPokemon` (252 / 510; B2W2 255 / 510) |
| Lost money | `src/ov167/btl_calc.c`: `BtlCalc_GetLostMoney`, `LOST_MONEY_MULTIPLIERS`; `btl_main.c`: `CalcLossMoney` | highest level x 4 x multiplier by badges (flags `FLAG_BADGE0N_GET`), at most the money carried |
| Blackout texts and order | `btl_client.c`: `BattleClient_ExitWildBattleLose`; `src/ov012/event_battle_lose.c`; `res/text/system/battle_lose_message.txt` | out of usable Pokémon, dropped money, blacked out, then on black "scurried to a Pokémon Center..." |
| Wild AI | `src/ov167/btl_main.c`: `GetClientAIFlags`; `src/ov170/tr_ai.c`: `TrAI_ChooseMove` | no AI flags in singles: equal scores, random usable move |
| Night (Dusk Ball) | `src/system/rtc.c`: `day_part`, `LIGHT_CHANGE_HOURS` | night or midnight by season and the clock |
| Wild PP | `PokeParty_CreatePkm` | Showdown's `calculatePP` replaced so the wild side has no PP Ups; the player's maximum comes from its PP Ups |
| Texts | `res/text/system/0017.txt`, `0018.txt`, `battle_bag.txt`, `pokedex_detail.txt`, `move_learning.txt` | English as in B2W2; Spanish written for Tessera |

## Engine protocol

Choices of p1 besides Showdown's: `run`, `ball <item>`, `item <item> <member>` (member 1-based in
the team as it started); in a double battle one slot's part ("run, move 1 2"). Lines:
`|-bw2run|<ident>|escaped|[item|<id> or ability|<id>]` or `failed`, `|-bw2ball|<target>|<ball>|<shakes>|<1 caught>|<1 critical>`,
`|-bw2item|<player>|<item>`, `|-bw2healed|<ident>|<hp>/<max>`, `|-bw2cured|<ident>|<status>`,
`|-bw2revived|<ident>|<hp>/<max>`, `|-bw2exp|<ident>|<amount>|<1 boosted>` (right after the wild
Pokémon's `|faint|`), `|-bw2level|<ident>|<level>|<hp>/<max>`, `|-bw2learn|<ident>|<move>`,
`|-bw2nolearn|<ident>|<move>`. Catching ends with `|win|<player>`, escaping with `|tie|`.
The start is held after `>player p2` so the party's HP, status and PP are set before the
switch-ins; the format adds `!Team Preview` and `Terastal Clause`, Dynamax off.

## Port table

| B2W2 | Here |
|---|---|
| `BtlSetup_SetWildNormal` | `TBw2WildSetup.build` |
| Battle server's ball, escape, item actions | `TBw2WildEngine` choices, Showdown's turn with a forced pass |
| `BattleMon_WriteToSrc` | `TBw2WildBattle.apply_results` (held items: consumed stay consumed, knocked off come back) |
| Ball animation | `TBattleEffects.throw_ball` with effect 009's steps and the Ball's own sprite (`effects/balls/<item id>.png`, tools/pokebw2/import_battle_balls.py): it rolls through the air, the Pokémon turns white and is drawn up into it, the Ball comes back white, falls rolling, bounces and rocks with B2W2's frames (232.nanr), darkens when caught or opens. On arrival it shows its open cell, which B2W2's capture does not use (pokeemerald opens the Ball). Not reproduced: the particles (the flash on arrival, the stars of a capture), the Ball's shadow and the critical capture |
| Experience for a capture | B2W2 gives none. With the flag `FLAG_CAPTURE_EXP` (on by default; the engine's `capture_exp`) a caught Pokémon gives its experience as a fainted one does, after "Gotcha!" |
| A move with no room | `BattleClient_LearnMoveSeq`: the player is asked through `TBw2MoveLearning` (forget one of the four in the summary, or give the move up); `TBw2WildEngine.replace_move` gives it to the simulator's Pokémon. The request already sent for the next turn still lists the old moves, so in a battle that goes on (a trainer's, a double) the move menu is one turn late. Without a player (`interactive` off) the move is not learned |
| Capture animation | effect 009's times: the Ball flies 40 frames, the Pokémon goes in over 20 and the Ball waits 20, falls 12, bounces (14 and 4 frames) and rests 40; the shakes last 65, 70 and 75 frames (`TBattleEffects.ball_*`) |
| Wild Pokémon at the opening | `btlv_scu.c`, `BtlvScu_EncountWildSingle` / `_EncountWildDouble`: the wild Pokémon is put on its place (`BtlvEffect_AddPokemon`) before the screen fades in and effect 0x231 (`effects/000.s`) plays: darkened 12/16 towards black (`McssPalFade`) while the camera turns back into place (20 frames), then its colours come back with its cry while the camera goes to the default framing (20 frames). Here `TBattleEffects.wild_appear` (`wild_dark`, `wild_dark_frames` 32 to match the `wild_intro` shot's hold, `wild_light_frames` 24), from the presenter's `_enter_wild`, instead of the switch-in that made it grow in. B2W2 starts the screen's fade-in on the same step (`BtlvScu_EncountFadeIn`), so the first frame seen is already on the wild one: `TBw2WildBattle._wait_opening_shot` keeps the screen covered until `wild_appear` starts (5 frames, `OPENING_WAIT_FRAMES` 30 at most); before, the fade showed the default framing for 5 frames and the camera then jumped to the wild one. Its HP box slides in once "A wild X appeared!" is over (`BtlvScuGauge_Show` at `WAIT_ENEMY_MSG`), the player's once "Go! X!" is over and the window hides. Measured on the debug menu's battle against Snivy: covered frames 0–5, the fade from frame 6 on the close shot, the camera opening from frame 38, the HP box at frame 165 as the line ends. Not reproduced: the camera's turn (a flat stage) and the shiny sparkle (effect +47) |
| Escape sound | `btl_server_flow.c` sends "Got away safely!" (0x48) and a wild Pokémon fleeing (0x4b) as `SC_MSG_STD_SE` with `SEQ_SE_NIGERU` (0x56a); the item and Run Away handlers add it too; `BattleClient_ScMsgStdSE` plays it when the line is just written. Here `TBw2WildBattle.escape_sound` after "Got away safely!" and "fled using its item" (`_say_with_sound`, on the message box's `typed`). Measured: the line written at 345 ms, the sound at 352 ms. The sound is recorded from the game (`import_ui_sounds.py`, RECORDED): it plays on the PSG noise channel the renderer lacks. A wild Pokémon fleeing (Teleport, Roar on the player) has no line here yet |
| Capture fanfare | `btl_client.c`, `BattleClient_ScBallThrow`: as "Gotcha!" starts (`BALL_THROW_SEQ_MSG`) `BtlvEffect_PlayBgmNoPinch(0x518)` plays `SEQ_ME_POKEGET` in place of the battle music; once it is over (`BALL_THROW_SEQ_CAUGHT_MSG`) the victory music `SEQ_BGM_WIN1` starts. Here `TBw2WildBattle.capture_fanfare` (`audio/me/pokeget.ogg`, `tools/pokebw2/import_ui_sounds.py`) on the battle's fanfare player, then `_play_victory_music`. Measured: the music stops, the fanfare and the line start on the same frame, the victory music 7 ms after the fanfare's 3.9 s. The Pokédex line that follows in B2W2 is not shown (no Pokédex) |
| Exp. gauge | `btl_client.c` `BattleClient_ScExpGain`, `btlv_gauge.c`: the "gained Exp." line first, then the bar fills with `SEQ_SE_EXP` (cut when it stops, never before 16 frames); at a level, `SEQ_SE_EXPMAX`, the box redrawn with the new level and an empty bar, the "grew to Lv." line and, once it is written, `SEQ_ME_LVUP` over the held music; then the rest of the experience fills. B2W2 fills that rest after the stats window and the new moves; here it follows the fanfare. The level-up effect on the Pokémon (0x25d) is not played |
| Level up stats window | `TBw2LevelUpWindow` (`level_up_window.tscn`, B2W2's statWin with its frame): after the level's fanfare, what each stat gained, a press, the new stats, a press (`SEQ_SE_MESSAGE` each); only with a player to press (`interactive`) |
| Move learning with four moves | B2W2 asks; here "wants to learn ... already knows four moves" then "did not learn" |
| PC boxes | `TPokemonBoxes`, no screen |
| Respawn point (`respawn_zone.c`, by Pokémon Center) | `TBw2HealPoint`, set by `HealPlayerParty` / `setrespawn`; without one, the place of the battle |

## NoomEngine

NoomEngine (`addons/nova_rpg/game/`, `_templates/project_base/scripts/battle/battle_scene.gd`)
already played wild battles on the same Showdown port; this part follows it and keeps Tessera's
rules. Compared file by file:

| NoomEngine | Here | Kept / changed |
|---|---|---|
| `capture_calc.gd` (`CaptureCalc`) | `TBw2Capture`, `TBw2Fx` | Same pokebw2 functions and order of draws; here the s32 / u32 wraps of the C are kept, `FX_Sqrt` is an exact integer root, and catch rates come from pokebw2's personal data (NoomEngine: Essentials' `catch_rates.json`) |
| `battle_escape.gd` (`BattleEscape`) | `TBw2Escape` + the engine | Same chance and Smoke Ball / Run Away; trapping is read from Showdown's `trapped` (which already applies Shadow Tag, Arena Trap, Magnet Pull and the trapping volatiles) instead of re-checking them |
| `exp_rules.gd` (Gen 7+ by default: all participants get everything, share 50 %) | `TBw2Experience` | B2W2's `AddExpAndEVs` instead: split among those that faced it, Exp. Share half, fx32 scaling |
| `battle_bag_bridge.gd` (`choose_with_pass`, `apply_party_state`, `sync_to_party`, `base_pp`, `_set_status`, `apply_level_up`) | `TBw2WildEngine` | The same tricks (the `choosePass` override, `calculatePP` without PP Ups, status set without a message, stats recalculated in battle) moved to the worker thread behind `TBattleSession`, with the choices recorded so a battle replays |
| `pc_storage.gd` | `TPokemonBoxes` | Minimal: boxes, deposit, names, save |
| `battle_scene.gd` wild intro, capture texts, blackout | `TBw2WildBattle` | Same B2W2 texts and order |
| `evolution/evolutions.gd`, the evolution scene | not ported | see Not done |
| `battle_level_up_window.gd`, `stage/ball_burst.gd` | not ported | the level is shown in the HP box; the Ball is `TBattleEffects.throw_ball` |

## Test map

The breeder (the nurse sprite) runs `special(HealPlayerParty)` each time she is spoken to, so she
heals the party and records the place to wake up after a blackout.

## Tests and pictures

`tests/run.sh test_wild_battle` (and `test_wild_encounters`, which now runs from the real battle).
Both are in `run.sh`'s real-time list with `test_party_battle` and `test_battle_real`: under
`--fixed-fps 60` a `TBattleSession` started from a `TTest` never gets its first request (the
worker thread starts but nothing comes back); in real time they pass. Not investigated further.

`godot --fixed-fps 60 --path . --resolution 1280x720 -s res://tests/ui/scene_lib/capture_wild_battle.gd -- <folder>`
saves the battle over the field, the command menu, the Ball, "Gotcha!", the experience, the level
up and the return to the map.

## Not done

- Dark grass does not read the Pokédex yet. The Repeat Ball and critical capture do:
  `engine_context` fills `caught_species` / `dex_caught` from `TBw2Pokedex` (`CHALLENGE.md`), which
  also gets the foes seen and defeated from the battle's events (`TBw2BattleEvents`). The level cap
  cuts each member's experience (`exp_limit`), and the Nuzlocke rules act through those events and
  `context` (`CHALLENGE.md`).
- Evolution after battle: NoomEngine has it (`addons/nova_rpg/evolution/`, about 600 lines with
  its data and scene, roadmap M3-13); not ported here; the move-learn screen; the EXP bar; the
  stats window; the cries.
- The companion's partner battle (`context.partner`): there is no trainer data for the companion's
  team, so it runs as an ordinary double battle against two wild Pokémon.
- Multiplayer: the battle runs on the player's own peer; other peers do not see the player as
  busy (there is no busy state to show yet, roadmap M2-20).
- Wild double battles use a random foe target, not the double AI script (flag 0x80).
- Revive in battle works on fainted members (they enter the battle fainted); PP items and battle
  items (X Attack...) are not supported, as on the field.
- Forms' own personal data (Deoxys, Rotom...): they use the base species' catch rate and experience.

## Trainer battles

The same battle runs a trainer's (`context.trainer`, from `TBw2Trainers`, the `trainerbattle_*`
commands): the foes are its team, sent out one after another; Run is refused and Balls are blocked
(`BW2_BATTLE_BALL_TRAINER`); experience is 1.5 times; after winning, "You defeated X!", its defeat
text and the prize money (4 × its last Pokémon's level × its class's base money, `money_base`).

Beaten trainers come back for their defeat line, as B2W2's `BattleClient_ExitTrainerBattle`
(`btl_client.c:4638`): after "You defeated X!" the message window goes (the HP boxes stay) and the
trainer comes back on the layout's `foe_trainer` with effect 0x270 (`effects/063.s`): put 5.5 world
units to the right of the trainers' spot (view position 9, `TRAINER_SPOT`), unseen, it slides 2
units left and fades in over 16 frames while the camera moves 1 unit (`TBattleCamera.move_by`); a
foe position's x is mirrored (`BtlvMcss_MovePosition`). World units become stage pixels with
`TBattleCameraRig.stage_shift`. Its line shows, and with two trainers the first goes with 0x271
(`064.s`: the camera back to default over 16, the trainer 2 units right fading to 8/31) before the
second comes the same way, each on the same spot. The last one stays for the prize money. Measured
against the DS (a Youngster's defeat): the same entry from the right, in 16 frames, without the
message window; relative to the far platform Tessera's trainer ends about 104 stage pixels right of
it, the DS's about 90 (Tessera's view is wider than the DS screen).

A trainer is set on a character with its `Pokemon` component of kind Trainer (the map editor: name,
team "Species level", sight, intro and defeat texts, base money), or that component names a trainer
of the project (`trainer_id`: its name, class, team, money and texts; the character keeps its sight
and pair); talking to it runs `trainerbattle_single(THIS)`. Scripts can also name a trainer of the
project by its id. The project's trainers are one file each, `res://data/trainers/<id>.json` (older
projects: an entry of `res://data/trainers.json`): name, class, double, money, intro, defeat and a
party whose Pokémon are "Species level" or, as B2W2's trainer Pokémon (`res/trainers/data`), their
species, level, held `item`, `ability`, `gender`, `difficulty` (0-255; every IV is difficulty × 31 /
255) and `moves` (none: the last four learned by its level), and, beyond B2W2, `gigantamax` (its
Gigantamax form when it Dynamaxes), `tera_type` and `evs` (stat to effort values); what is left to chance (nature, an
unset ability or gender) is drawn from the trainer's id and slot, so it is the same every battle
(`TBw2Trainers.party_of`, `pokemon_from`). B2W2's trainer items (used in battle), AI flags, healing and
reward item are not read. Beaten, it is kept in the save (`TScript.set_trainer_defeated`) and only
says its defeat text.

A trainer file may name a `mechanic` its Pokémon use against the player, which B2W2 has not (its
trainers have no Mega Evolution, Z-Moves, Dynamax nor Terastallization): `mega`, `zmove`, `dynamax`
or `terastallize`. The battle's context gets `foe_mechanic` and the foe's AI (`TBw2WildAI.mechanic`)
adds it to its choice the first time the request allows it, so it happens on the first turn (a
Z-Move: one of the moves its Z-Crystal powers is picked; a Mega Stone, Z-Crystal or the
Gigantamax factor must be on the Pokémon). `dynamax` and `terastallize` also allow that mechanic in
the battle (context `dynamax` / `terastal`) without `FLAG_BATTLE_DYNAMAX` / `FLAG_BATTLE_TERA`, for
both sides. Primal Reversion needs no mechanic: a Groudon holding the Red Orb or a Kyogre holding
the Blue Orb reverts as it comes out. The Kuronia trailer's trainers use it
(`addons/tessera_kuronia/template/data/trainers/`).

A static or raid Pokémon of a script can have the same fields: `setwildbattle(ID)` and
`raidbattle(ID)` take the id of a wild Pokémon of the project, `res://data/wild/<id>.json`, written
as a trainer's Pokémon (`TBw2FieldEvents.wild_from`), in place of a species and a level: a Groudon
holding the Red Orb with its moves and EVs, a raid boss. Any other id is still a species.

Lines during the battle (a project trainer's `messages`, `TBw2Trainers.battle_lines`, translated:
`context.battle_lines`), as B2W2's trainer hints (`CheckTrainerHintMsg`, `btl_client.c`): in a
single battle against one trainer, when the player is about to choose (`TBattleScene.before_request`,
awaited before the menus open), the first time its Pokémon out is hurt (FIRST_DAMAGE, message 0x11:
not at full HP), when it is down to its last Pokémon (LAST_POKEMON_SENT, 0x13: more than one in its
team, one left standing) and when that one is at half its HP or less (LAST_POKEMON_LOW_HP, 0x14).
Each once; several due on one choice all count as said and only the last of that order is said.
`BattleClient_ActionTrainerHint` shows it: the trainer comes (0x270, `_trainer_back`), says it and
goes (0x271, `_trainer_away`). Not reproduced: B2W2's superior music when a Gym Leader is down to its
last Pokémon, and its 0x12 hint (any Pokémon at half its HP), which the editor does not offer.

Sight: after each step of the player, and when a trainer turns while the player stands still, a
trainer not yet beaten that sees them straight ahead (up to its `sight` cells, nothing blocking or
standing in between) runs its `Spotted` script. B2W2 checks every frame the player is free
(`EventTrainerEye_CheckAll` in `FieldEventProvider_Grid_CheckForEvent`, `fieldmap_event.c:264`, apart
from the step checks), so a trainer looking around spots a player waiting in its line; the step and
the turn are the only moments that can change what a trainer sees. Emerald only checks after the
player's steps (`CheckForTrainersWantingBattle`). One listener per map checks every trainer on it
(`TBw2Trainers.watch`, `step_finished` and `turned`); trainers of maps already freed by a warp are
dropped first (`_prune`). The trainer's name goes through the translations, so a map can give a key
(`WOODS_LYLE_NAME`). As B2W2's clash script
(`global_3000.s`) and trainer eye event (`event_trainer_eye.c`):

1. The eye music of its class starts over the field's, which the battle gives back at its end
   (`TrainerBGMPlayPush`; `TBw2WildBattle.keep_field_music`). Talking to a trainer not yet beaten
   plays it too, before its intro.
2. `trainerapproach`: the "!" bubble over it (`TBw2EmotionBubble`, `field/emotion_bubble.tscn`:
   B2W2's bubble, `SEQ_SE_FLD_07`, a hop of 7 frames and 30 frames on, its tail 22 pixels over
   the feet), a pause, then it walks up one cell at a time until it stands next to the player,
   8 frames, and the player turns to it. Those are the field's frames, which run at 30 a second:
   on the real game (DeSmuME) the bubble shows about 70 display frames, the trainer starts walking
   60 after it goes and the line shows 16 after the last step. Tessera waits 15 instead of those 60
   (the owner's choice, `TBw2Trainers.after_bubble_frames`; `B2W2_AFTER_BUBBLE_FRAMES` is the
   original's).
3. Its intro, and the battle with the class's battle music and, won, its victory music.

The class (`TBw2FieldEvent.trainer_class`, "youngster"; `class` in `data/trainers.json`) comes from
`battle/trainers/classes.json` (`TBw2TrainerClasses`): its eye, battle and victory music
(`field/music/`) and its front sprite (`battle/trainers/front/<sprite>/`), all made by
`tools/pokebw2/import_trainers.py`, which imports the sprites named (Youngster and Lass by default)
and the music of their classes.

In the battle (B2W2's trainer sequence of `btlv_scu.c`): before its first Pokémon the trainer
(`TBattleTrainerSprite`, the layout's `foe_trainer`, `battle_trainer.tscn`; drawn at x2, the
owner's choice, by the node's scale in `battle_scene.tscn`) stands as a black shape
while the camera goes from the foe's shot to the default framing (`trainer_intro`, 0x237; on the
flat stage it starts on the foe's shot instead of B2W2's low view behind the trainer), its colours
come back, it plays its appearing animation and "You are challenged by X!" shows; the battle goes on
once the animation is over (0x238) and it stands. The appearing and the going are
`TBw2WildBattle.trainers_appear(battle_scene, trainers, announce)` and `trainers_leave(battle_scene)`,
static so a battle between players (`TBw2LinkBattle`) opens the same way with the other player's
front sprite (`TBw2TrainerClasses.player_front_sprite`, `front/pkmn_trainer_nate` and `_rosa`,
imported with `tools/pokebw2/import_trainers.py`). "X sent out Y!" stays 88 frames once typed
(`trainer_send_hold`), the message window fades out over 6 (`hide_ui`) and the trainer throws
(0x239, effects/008.s, `TBattleEffects.send_out`): it shrinks to 0.8, moves a little and fades over
20 frames while the Ball (its own particle, resource 48 + 4 x (its number - 1), in
`effects/balls/throw/<ball>/`) shows 4 units over the Pokémon's place and spins there; it opens with the
Ball's own particles (`effects/balls/open/<ball>/`, resource 3 + the Ball's number - 1 as
`BtlvEffvm_GetBallParticleId` picks it, imported by `tools/pokebw2/import_battle_balls.py`; its
textures are a quarter of a spark and half a ray that `TSplEmitter` repeats mirrored, as spl_draw.c
does; drawn at `send_unit` pixels a unit; the rays' directions come from SPL's random state, seeded
once per session since the DS's has been moved on by every earlier particle) 4 units
over the Pokémon's place, with its cry. The Pokémon comes out there white (`McssPalFade` through the
silhouette shader), grows to 1.2, settles and comes down a unit while its colours come back, then
falls the other 3 units in 10 frames and lands with `SEQ_SE_TOUJOU_SMALL` (under 50 kg), `_MID` and
a shake of half a unit (from 50 kg) or `_LARGE`, a shake of a unit and the dust of particles 325
(from 150 kg). Diglett and Dugtrio (pokebw2's `underground` flag, `PERSONAL_NO_BOUNCE`) come out on
the ground with no sound. Then the window comes back. One unit is 30 pixels (`send_unit`): B2W2's
is 14.7 DS pixels and the stage here is about twice as big, a little less so the Pokémon stays on
screen with the camera framing the foe higher than the game. The times were measured
against the real game in DeSmuME (Route 20 youngster) and match it within a few frames. A class
without an imported sprite only says the line.
Each side's party shows as a ball gauge (`TBattleBallGauge`, `ball_gauge_foe.tscn` and
`ball_gauge_player.tscn` in the HUD at x2; B2W2's `btlv_b_gauge.c`): six places, a ball that can
fight, one with a status, a fainted one or an empty place (`TBw2WildBattle.gauge_states`, as
`BtlvScu_SetupBallGauge`). The foe's slides in with "You are challenged by X!" and goes at once
as its first Pokémon is thrown; the player's slides in before its first Pokémon is sent out (wild
battles too), which waits for it, and goes once that Pokémon is out. The bar comes at once and each
ball 6 frames after the one before, 12 pixels a frame, a little past its place and back 2 a frame,
rolling; as it stops it plays SEQ_SE_TB_KON (SEQ_SE_TB_KARA for an empty place) on one of two
players in turn, and the slide starts with SEQ_SE_TB_START. The art comes from 459.png, 461.ncer
and 462.nanr (`import_battle_ui.py`). SEQ_SE_TB_START plays on the PSG noise channel, which the
sound renderer lacks: it is a recording of the game in DeSmuME (channel 15 alone). The sounds play
at -15 and -17.5 dB, measured against the battle music in the same recording.
Double battles against trainers, as recorded on the real game (Twins Lia & Lily on Route 20,
Nursery Aide Rosalyn and Preschooler Ike in Pinwheel Forest):
- One trainer battling two at once (`TBw2FieldEvent.double_battle`, `"double"` in
  `data/trainers.json`; B2W2's `BTL_STYLE_DOUBLE`): the doubles layout's `FoeTrainer`, centred on the
  far platform as B2W2 places a lone trainer (`viewPos` 9); one line for both Pokémon and both
  thrown at once (effect 008 throws at every place). Those trainers are all pairs of people (twins,
  backers, hooligans), so their Spanish lines take the plural (`BW2_BATTLE_CHALLENGED_PAIR`,
  `BATTLE_MSG_SENT_OUT_PAIR`); B2W2's English has no verb to agree.
- Two trainers (`trainerbattle_two_trainers A, B`; each intro, then the battle; one already beaten
  leaves the other alone): each team is an AI partner of the foe side (`TBw2WildSetup`,
  `TBattleSetup.partner_teams` "p2a" and "p2b"), so each trainer fills its own slot from its own
  team; the layout's `foe_pair` (the first at the right, over the first slot, the second at the
  left: B2W2's places 11 and 13, measured); "You are challenged by A and B!", the gauge with three
  places of each (`BtlvScu_SetupBallGauge`), "A sent out X!", the window fading, "B sent out Y!",
  both thrown at once (`BtlvScu_StepEnemySendOutDoubleTwoTrainers`); won, "You defeated A and B!",
  each defeat line and the two prizes added.
- The field (`TBw2Trainers._spots`, as `EventTrainerEye_CheckAll` and global script 3000's
  `Script_817`): a double battle trainer only spots a player with two Pokémon able to fight; its two
  characters are linked by `TBw2FieldEvent.pair` (B2W2's second has script 5000 + the trainer's id;
  only one needs the team): when either sees the player both show "!" and walk up together, the
  second as many cells as the first, each says its intro and they battle as one. Two trainers
  seeing the player after the same step, with two Pokémon able: the first's "!", walk and intro,
  then the second's eye music, "!", walk and intro, and the battle against both
  (`_battle_spotted_two`); with one Pokémon only the first battles.
- The player's trainer (all battles, wild ones too, as `BtlvScu_StepPlayerSendOutSingle`): its back
  sprite (Nate's, Rosa's for a girl; `import_trainers.py back/pkmn_trainer_nate`), the layout's
  `near_trainer`, shows as its ball gauge slides in (effect 0x232); "Go!" shows while it throws
  (0x234, effects/003.s: its throw, 34 frames, the Ball flying 30 frames in an arc from its hand,
  the trainer darkening and fading 30 frames later over 16, the Ball opening 46 frames after the
  throw, the Pokémon growing to 1.4). B2W2's camera pulls far back for it (0x232's `CameraMove`);
  this stage keeps its framing, so the player's Pokémon open as high as the foe's
  (`TBattleEffects.near_unit` 1).
Not done yet for doubles: the trainers' field sprites (twins, nursery aide, preschooler) are not
imported (the tests use the lass and youngster ones), the camera's pull-back for the throw.
Not done yet: the trainer's throwing pose (it
fades with its standing frame), the Ball the Pokémon is really in (the scene uses the
Poké Ball's), the player's trainer throwing from behind, the trainer jumping out of grass, two
trainers at once.

The simulator runs a warm-up battle on the main thread before the first battle of a run
(`TShowdownEngine.warm_up`): started cold on the battle thread, its classes' static data was missing.
