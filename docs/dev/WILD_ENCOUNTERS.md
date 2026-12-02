# Wild encounters

Wild Pokémon while walking in tall grass and while surfing, ported from pokebw2 (Pokémon Black 2 /
White 2): when an encounter happens (`src/ov036/field_encount.c`), which Pokémon appear and what
they are like (`src/ov036/enc_pokeset.c`, `src/system/poke_tool.c`), and the screen effect before
the battle (`src/ov036/enceff.c`, `src/ov148`..`ov154`). Roadmap: M2-11, M2-12, M2-13. Guide for
game makers: `docs/user/WILD_ENCOUNTERS.md`. The battle itself is `TBw2WildBattle`
(`addons/tessera_pokebw2/battle/wild/`, `docs/dev/pokebw2/BATTLE.md`); this side only starts it.

Everything is in the `pokebw2` module. The runtime needed no change: the world's `step_started`,
`step_finished` and `bumped` signals and `TMapTravel.events().map_entered` are the hooks.

## Files

| File | What |
|---|---|
| `addons/tessera_pokebw2/encounters/t_bw2_encounters.gd` | `TBw2Encounters`: hooks maps, the walking rate (`State`), the roll, the context, plays the transition and starts the battle; table lookup |
| `addons/tessera_pokebw2/encounters/t_bw2_wild_pokemon.gd` | `TBw2WildPokemon`: `Setup` (B2W2's `EncountManager`), lead abilities and items, Repel, slot and level, PID, gender, ability, shiny, nature, Synchronize, held item |
| `addons/tessera_pokebw2/encounters/t_bw2_encounter_random.gd` | `TBw2EncounterRandom`: B2W2's 64-bit LCG (`GFL_RandomLC`, `GFL_RandomLCAlt`) |
| `addons/tessera_pokebw2/encounters/t_bw2_encounter_table.gd`, `t_bw2_encounter_slot.gd` | The table resource and its slots, slot odds, rate settings |
| `addons/tessera_pokebw2/encounters/t_bw2_encounter_import.gd` | `TBw2EncounterImport`: pokebw2 and pokeemerald data to tables, pokebw2's wild held items |
| `addons/tessera_pokebw2/encounters/t_bw2_encounter_debug.gd` | The debug menu's "Wild encounters" |
| `addons/tessera_pokebw2/encounters/tessera_late_boot.gd` | Registers behaviors, the screen id and the map hook |
| `addons/tessera_pokebw2/screens/encounter/` | The transition: `bw2_encounter_transition.tscn`, `TBw2EncounterTransition` (screen id `encounter_transition`) |
| `addons/tessera_pokebw2/flags/t_bw2_flags.gd` | `FLAG_NO_ENCOUNTERS`, `VAR_REPEL_STEP_COUNT` |
| `tools/pokebw2/import_encounters.gd` | Command line importer; `--demo <pokeemerald>` writes the demo's tables |
| `templates/pokebw2/assets/encounters/*.tres` | The demo's tables (`res://assets/encounters/` in a project): `route_102`, `route_104`, `test_map` |
| `tools/maps/make_test_map.gd` | Gives the test map its table and switches Route 102 and Route 104 (both copies) to `TBw2MapProperties` with theirs (`ENCOUNTER_TABLES`) |

## How a step becomes a battle

pokebw2 checks the field's events every frame (`FieldEventProvider_Grid_CheckForEvent`,
`src/ov036/fieldmap_event.c`). When the player's motion has just ended (`walking`: a step or a turn
in place, `PLAYER_OBSERVE_END`) it runs, in this order: trainer sight, `EncSys_Update` (the rate),
the step's scripts and warps, the per-step events (Repel wearing off, phenomena...), then
`CheckCallRandomEncounter` → `EventWildBattleCall_CreateRandom`. Tessera does the same from the
world's `step_finished`, connected after `TesseraMap`'s own warp check:

1. `TBw2Encounters.attach(map)` on `map_entered` (any entry: start, warp, connection, Continue)
   connects the world's signals and resets the rate to the tile under the local player
   (`GameData_LoadEncountZone` → `EncountState_SetTerrain`).
2. `_on_step_finished`: only the local player (`local_player`: a `TesseraPlayer` whose actor's
   controller is its own `TPlayerController`; remote players have none), not a bump. `moved` = the
   cell changed (a turn in place has `moved` false, as B2W2's `stepped`).
3. `on_motion_ended`: nothing unless `is_active` (flag off, the map's Wild Encounters on, a
   table). `update` = `EncSys_Update`. Then a warp that took the step (`TMapTravel.is_traveling()`)
   ends it, Repel counts down (`CheckRepelEvent`; the step it wears off says "Repel's effect wore
   off..." and has no encounter), and a locked player (script, talk, message, screen, Surf's start,
   a battle) has none.
4. `try_encounter` → `roll` = `EventWildBattleCall_CreateRandom`, then `play`: lock the player, the
   transition, `TBw2WildBattle.start(map, player, wild, context)` once the screen is covered, wait
   for `finished`, fade the cover away, unlock, reset the rate on the current tile.

### The rate (`State`, `update`, `update_rate`, `check_roll`)

`EncountState`: `terrain`, `step_counter`, `block_counter`, `step_increment`, `rate` (starts at 1).
Each table kind has a rate setting 1..12 that picks a row of `ENCOUNT_RATE_CONFIGS`
(`[increase, threshold, max, steps]`, `TBw2EncounterTable.RATE_CONFIGS`; 0 or above 12 use the
first row). On each motion end: once `step_increment` is set (after the first step) the rate
updates even on turns; `step_counter` counts up, and after `steps` steps `block_counter` grows by
`step_increment` until `threshold`, when `rate` climbs by `increase` up to `max`. The roll is
`GFL_RandomLC(100) <= rate` (so a rate of 1 is a 2 % chance), never while `step_counter <= steps`.
Changing terrain resets it (`EncountState_UpdateTerrain`): from encounter ground to other ground or
the reverse, or between grounds of a different kind (grass to water); grass to dark grass keeps the
climb. After every encounter it starts again (`EncountState_SyncToPlayer`).

Setting 1 (most B2W2 routes): 1, 1, 4, 7, 10, 13, 13... Setting 10 (B2W2's Surf): 1 for 14 steps,
then +1 every 12 steps up to 7.

### The kind of encounter (`kind_of`, `FieldEncount_DecideTypeByTerrain`)

| Under the player | Kind | Terrain for the battle | Transition |
|---|---|---|---|
| water (`TBehavior.F_WATER`, surfing) | `surf` | `TERRAIN_WATER` | water ripple |
| `dark_grass` (module behavior 64, `F_GRASS`) | `dark_grass` (40 % doubles) | `TERRAIN_DARK_GRASS` | grass, or dark grass when double |
| tall grass (`F_GRASS`) | `grass` | `TERRAIN_GRASS` | grass |
| `encounter_floor` (module behavior 65, flag `F_ENCOUNTER`: cave and indoor floors) | `grass` | `TERRAIN_CAVE` | cave |
| anything else | none | | |

The context given to `TBw2WildBattle.start`: `terrain`, `double`, `environment` (the map's
`battle_background`, else `ground`, `cave` or `indoor` from `TBw2MapProperties.environment()`),
`table` (the id), plus `kind` and `partner` (the companion's trainer when paired).

## Wild Pokémon (`TBw2WildPokemon`)

| pokebw2 | Tessera | Notes |
|---|---|---|
| `CreateEncountManager` | `make_setup` | Lead = party slot 0 even if fainted; an Egg first has no ability effects. Repel level = first able Pokémon. Dark grass: 40 % double with 2+ able Pokémon; a paired companion always double |
| `SetupEncountFlagsByPartyPokeAbil` | `_ability_flags` | Illuminate, Arena Trap, No Guard ×2; Stench, White Smoke, Quick Feet ÷2; Sand Veil (sandstorm), Snow Cloak (snow, blizzard) ÷2; Sticky Hold, Suction Cups (fishing ×2); Compound Eyes (items); Cute Charm 67 %; then a 50 % roll for Magnet Pull, Static, Pressure / Hustle / Vital Spirit (higher level), Intimidate / Keen Eye (weaker ones flee), Synchronize. Every other ability still takes that 50 % roll, as in B2W2 |
| `FieldEncount_CalcEncountRate` | `encounter_rate` | Cleanse Tag / Pure Incense give `base * 2 / 3` (overriding the ability), capped at 100. No Pass Powers |
| `FieldEncount_CheckLevelRepelled` | `is_repelled` | Repel: below the lead's level (not fishing); Intimidate / Keen Eye: 5+ levels below |
| `FieldEncount_PrepareActiveSlots`, `ENCOUNT_SLOT_RANDOMIZE_FUNCS` | `choose`, `slot_by_odds` | Grass 20/20/10/10/10/10/5/5/4/4/1/1, Surf 60/30/5/4/1 (`RND5T1`), fishing 40/40/15/4/1 (`RND5T2`). The Lucky Encounter rows are in the table (`lucky`), Pass Powers are not in Tessera |
| `GetEncountIndexForPreferredType` | `_slot_of_type` | Magnet Pull (Steel), Static (Electric) |
| `FieldEncount_SetupFromData` | `_from_slot` | `min + LC(100) % (range + 1)`; random forms (`form` 31) |
| `FieldEncount_CheckApplyHighLevelWilds` | `_higher_level` | |
| `FieldEncount_GenPID`, `PML_GenPID` | `wild_pid`, `make_pid` | Cute Charm's gender, ability argument 2 (bit 16 is always flipped, as in B2W2), bit 31 from the ID's parity |
| `FieldEncount_CreateWildPkm` | `make` | Shiny Charm (`shinycharm` in the bag) adds 2 PID rolls; gender from the PID's low byte against the species' ratio byte; ability from PID bit 16; shiny from the ID; nature `LC(25)`; held item; OT name; Synchronize last |
| `FieldEncount_SetRandomHeldItem` | `held_item` | 50/5/0 %, Compound Eyes 60/20/0, dark grass 50/5/1 and 60/20/5. Same two items: always held |

Every roll uses the shared `TBw2EncounterRandom` in pokebw2's order, so a seeded run gives
pokebw2's results; the test checks it against an independent Python port of the C. IVs come from
B2W2's other generator (`GFL_RandomMTRange`); Tessera uses a Godot `RandomNumberGenerator`
seeded with the same seed (`mt`) through `TPokemon.create`, which also gives the level-up moves.

Species data B2W2 keeps that Showdown's dex does not: the gender ratio byte (from Showdown's
`gender` / `gender_ratio`: 1/8 → 31, 1/4 → 63, 1/2 → 127, 3/4 → 191, 7/8 → 225) and the wild held
items (`TBw2WildPokemon.held_items`, read from `held_items.json` beside the tables; the importer
writes it from pokebw2's `res/pokemon/*/data.json`). Tessera has no trainer ID yet:
`TBw2WildPokemon.trainer_id` (0) is the one the shiny check uses.

## Tables

`TBw2EncounterTable` (`.tres`) mirrors `EncData` / `res/field/encounters/*.json`:

- Rates: `grass_rate`, `dark_grass_rate`, `surf_rate` (settings 1..12), `shaking_grass_rate`,
  `rippling_surf_rate`, `rippling_fishing_rate` (on when above 0), `fishing_rate` (percent).
- Slots (`TBw2EncounterSlot`: Showdown `species`, `min_level`, `max_level`, B2W2 `form`): `grass`,
  `dark_grass`, `shaking_grass` (12), `surf`, `rippling_surf`, `fishing`, `rippling_fishing` (5).
  Missing slots are empty; an empty slot that is rolled gives no Pokémon.
- Forms: a slot of a form names it in `species` ("Rattata-Alola"); `form` 31 is a random form of
  the species, picked among `TBw2WildPokemon.wild_forms` (the Dex's `formeOrder`, without Mega,
  Primal, Gigantamax, Totem and `battleOnly` forms: `can_be_wild`). The editor (`TEncountersPanel`)
  lists each species once and gives a slot of a species with wild forms a Form picker with those
  forms and Random. Before (until 2026-12-01) the random form picked among all `other_formes`, so a
  random Charizard could be a Mega. Tried in the test game: Route 101's grass set with the panel to
  Rattata, Rattata of Alola and Random gave both forms with their sprites (TesseraTestKit
  `creatures/encounter_forms/`). Tests: `tests/pokebw2/test_wild_forms.gd`, `tests/app/test_map_encounters.gd`.
- Other games: `old_rod`, `good_rod`, `super_rod` (Emerald's three rods, kept by its importer).
- Seasons: one table per season, named by the map's `season_encounter_tables` (empty entries fall
  back to `encounter_table`), as pokebw2 picks one `EncData` of four (`EncData_Load`).
- Versions: the pokebw2 importer takes `--version black2|white2`; a game with variants keeps one
  table per version.

Lookup: `TBw2Encounters.table(id)` loads `<id>.tres` from `res://assets/encounters/` (a project)
or `res://templates/pokebw2/assets/encounters/` (this repository), cached (`clear_cache`).

### Importers (`TBw2EncounterImport`, `tools/pokebw2/import_encounters.gd`)

- pokebw2: `from_pokebw2(data, season, version)`, `pokebw2_seasons(data)`. Species constants go
  through the battle dex (`SPECIES_MR_MIME` → Mr. Mime); a form number picks Showdown's
  `other_formes` (Basculin 1 → Basculin-Blue-Striped). `SPECIES_NONE` slots stay empty in place.
- pokeemerald: `from_emerald(data, land_map, water_map)`. Emerald's land slots have the same odds
  as B2W2's grass and its water slots the same as Surf, so slots map one to one. Its encounter rates
  (20 land, 4 water) have no B2W2 equivalent: land gets setting 1 and water 10, the ones most B2W2
  routes use (`EMERALD_GRASS_RATE`, `EMERALD_SURF_RATE`); fishing keeps the three rods and the
  Super Rod's slots as B2W2's fishing at 50 %.
- Held items: `pokebw2_held_items(res/pokemon)`.

The demo's tables come from pokeemerald's `src/data/wild_encounters.json`: Route 102 and Route 104
their own, the test map Route 102's land Pokémon and Petalburg City's water (its pond is
Petalburg's).

## The transition (`TBw2EncounterTransition`)

`EventBattleCall_DecideEnvWild` picks the effect: water → effect 2 (white ripple, ov151), tall
grass → effect 0 (model 7, ov149) or 1 (model 9) when double, sand → 4, anything else → 3 (cut-in
25). Legendary species have their own (not used yet). All start with two white flashes; the model
and ripple effects capture the screen after them.

| Effect | B2W2 | Tessera |
|---|---|---|
| `GRASS`, `DARK_GRASS` | 3D plane skinned with 3 joints and textured with the capture, 30-frame animation (`ee_yasei1`), white fade 20 frames before its end | the capture zooms to 1.9x and turns (18° or -40°), white fade from tick 10 over 24 ticks |
| `WATER` | 33x25 mesh of the capture; a drop of 0.25 in the middle every 8 frames, 7 drops; neighbours average; white fade at frame 50; 6 more frames | ported as it is, projected like NoomEngine's (`_ripple_point`: camera at 33, 40°) |
| `CAVE` | cut-in 25 (3D models and particles, not extracted) | the cells of `encounter_effect_cells.c` (each turns and shrinks, one after another), black fade |
| `TRAINER` | model 5 (`ee_trnor`), a trainer battle outdoors (`EventBattleCall_DecideEnvTrainer`; in caves and buildings trainers get `CAVE`) | measured on the real game (DeSmuME): after the two flashes the capture zooms in for 6 frames and back over 8, then its middle shrinks toward the player to 0.3 with the screen's border held, so the map streaks into a tunnel (a grid of the capture, `trainer_zooms`); the white fade starts at frame 22 and takes 28, and the battle comes in from white over 28 frames |

Flashes: 2, 8 ticks each half (16 brightness levels at the field's 2 updates per frame, the same
reading as the field move cut-in). The cover stays until `release()` (after the battle) and fades
in 16 ticks. It is drawn on `TMapOverlay.FIELD_EFFECT_LAYER` (55), under game screens (60), so a
battle opened as a screen shows over it. The capture is the root viewport's last frame (a plain
green image in headless runs). Every node is exported; the timings are exported properties; the
scene is copied to `res://screens/encounter_transition/` in projects (module `SCREENS`). Debug
samples: `encounter_transition · grass / dark grass / water / cave`.

## Flags, debug, multiplayer

- `FLAG_NO_ENCOUNTERS` (switch, off): on, walking never meets wild Pokémon. `VAR_REPEL_STEP_COUNT`
  (0..255): Repel's steps; nothing sets it yet (no Repel item effect in Tessera), scripts and the
  debug menu can.
- Debug menu (`TBw2EncounterDebug`, section Pokémon, order 260): "Wild battle now"
  (`TBw2Encounters.force`: the tile's kind, else the table's grass, Surf or dark grass; no roll),
  the on/off switch, "This map's table" (a section per kind with its rate and climb, a row per slot
  with its chance), "Encounter chance now" (the current rate and step counter).
- Multiplayer (roadmap Q8, X-05): encounters run on the player's own peer only. Remote players are
  actors without the local controller, so their steps never reach `on_motion_ended`; nothing is
  sent over the network.

## Differences from B2W2

- A bump into a wall ends no motion here (B2W2's stop animation does not count either, as far as
  `PLAYER_OBSERVE_END` goes for walking into walls; not verified).
- An empty party, or one with no Pokémon able to fight, has no encounters (B2W2 always has one).
- No swarms, roaming Pokémon, N's Pokémon, Pass Powers, phenomena (below); their RNG rolls do not
  happen, which matches B2W2 only while they are off (no roamers, swarm flag off, N's flag off).
- The grass transitions are 2D approximations; the cave one is the cells effect.
- Repel has no item yet (M4-28); the wore-off message is a plain message, not B2W2's script asking to use
  another (`Scrcmd_Encount_RepelRearm`).
- No trainer ID (0) and no secret ID.
- The battle music does not start with the encounter yet (`SEQ_BGM_VS_NORAPOKE`): the battle side
  owns music.

## Other encounter kinds (not yet)

The user asked to write these down; none is implemented. Each has its table kind reserved where
B2W2 has one.

| Kind | In B2W2 | pokebw2 source | Table | Roadmap |
|---|---|---|---|---|
| Fishing (B2W2 has one rod, the Super Rod) | Use the rod facing water; bite chance is the fishing rate (50 %); press A in time | `src/ov033/event_fishing.c`, `src/ov036/fldeff_fishing.c`, `field_encount.c` `BtlSetup_CreateFishing`, `src/ov142/itemmenu.c` `ItemMenu_UseSuperRod` | `fishing`, rate in % | M4-09 |
| Old / Good / Super Rod (Gen 3-4 games) | Not in B2W2 | pokeemerald `fishing_mons` (2/3/5 slots) | `old_rod`, `good_rod`, `super_rod` | M4-09 |
| Shaking grass | A phenomenon near the player every 20 steps at 10 % (setting 0/1) or 5 steps at 15 % (setting 2); stepping in starts a battle (`ENCOUNT_MODE_EFFECT`, `ENCTYPE_GRASS_SHAKING`) or gives an item | `src/ov036/effect_encount.c` (`sPhenomenonStepChances`, `CreateRandomPhenomenonEvent`), `fldeff_encount.c` | `shaking_grass` | M4-22 |
| Rippling water (surfing) | Same phenomenon on water: `ENCTYPE_SURF_RARE` | `effect_encount.c` | `rippling_surf` | M4-22 |
| Rippling water (fishing) | Fishing on a rippling spot always bites | `event_fishing.c`, `BtlSetup_CreateFishing(rare)` | `rippling_fishing` | M4-09 |
| Dust clouds (caves) | Phenomenon on cave floors (`ENCOUNT_EFFECT_DUST_CLOUD`): a battle from the shaking grass slots, or an item | `effect_encount.c` | `shaking_grass` | M4-22 |
| Flying shadows (bridges) | Phenomenon on bridges (`ENCOUNT_EFFECT_FLYING_SHADOW`): a bird from the shaking grass slots, or a feather | `effect_encount.c` | `shaking_grass` | M4-22 |
| Dark grass, double battles | Done: 40 % doubles with two able Pokémon | `enc_pokeset.c` `CreateEncountManager` | `dark_grass` | M2-11 |
| Swarms (mass outbreaks) | After the swarm flag, one zone a day; 40 % of grass encounters there are its species at 40-55 (every slot alike) | `enc_pokeset.c` `createSwarm`, `SWARM_DATA`, `getSwarmDataPtr` | none (code data) | M4-23 |
| Hidden Grottos | A daily Pokémon or item in each grotto | `src/ov012/hidden_hollow.c`, `src/ov036/hidden_hollow_generate.c`, `scrcmd_hidden_hollow.c` | none (grotto data) | M6-01 |
| Hordes | Not in B2W2 (Generation 6) | none | none | none |
| Honey / Sweet Scent | Both force an encounter on the current tile (`ENCOUNT_MODE_SWEET_SCENT`: no rate roll, Repel ignored) | `src/ov033/event_sweet_scent.c`, `src/ov142/itemmenu.c` `ItemMenu_UseHoney` | the tile's kind | M4-26 |
| Caves and indoors | Floors with `TILE_FLAG_ENCOUNT` use the grass slots | `field_encount.c` | `grass` (behavior `encounter_floor`) | done |
| Legendary and static encounters | Script battles with fixed species, level, shiny lock, hidden ability, gender, special music and transition | `field_encount.c` `EventWildBattleCall_CreateStatic`, `enceff.c` `EventBattleCall_DecideEnvWild` | none | M4-25 |
| Roaming Pokémon | Move between routes on a clock; 50 % on any encounter in their zone | `enc_pokeset.c` `FieldEncount_RndCheckRoaming`, `src/ov012/field_encount_st.c` `ROAMING_POKEMON_ZONES` | none (save data) | M4-24 |
| N's Pokémon | After a flag, 40/20/10/5 % by how many were caught, in fixed zones | `enc_pokeset.c` `FieldEncount_RndCheckNPoke`, `N_POKEMON_INFO` | none | M4-27 |

## Tests and pictures

- `tests/pokebw2/test_wild_encounters.gd`: the LCG; a seeded 60-step walk in Route 102's grass and
  one on the test map's pond with turns, step by step (rate, counter, slot, species, level, PID,
  nature) against vectors from an independent port of the C
  (`~/.cache/tessera_tests/encounters/reference.py` when it was made; the numbers are in the test);
  slot histograms of 100 000 rolls (exact for the seed, within 1 % of the odds); level ranges;
  generated fields; Cute Charm, Synchronize, held items; the lead's rate changes, Repel,
  Intimidate, dark grass doubles, the companion; terrain detection and resets; season tables, the
  map's switch and the flag; both importers; then on the test map: the flag off, a remote player,
  a walk into an encounter with the grass transition and `TBw2WildBattle.start`'s context, nothing
  more while busy, the player locked and freed, Surf on the pond, the debug entries.
- `tests/pokebw2/test_debug_screens.gd` and `tools/check_project_screens.sh` open the four samples.
- `tests/ui/scene_lib/capture_encounters.gd`: walking in grass, the grass transition (flash,
  effect, fade), the water ripple, the dark grass and cave effects, the debug entry and table.
