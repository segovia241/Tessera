# Field animations

The player's poses on the map (raising a Poké Ball before a field move, holding up an item) and
the cut-in with the Pokémon that uses a field move. The generic part (a pose played from a sheet, a
picture over the head, the item pose of `finditem` / `giveitem`, script commands) is `rpg`; which
poses, their timing, the cut-in and the Pokémon are `pokebw2`. For game makers:
`docs/user/FIELD_ANIMATIONS.md`.

## What pokebw2 does

### Field move (Surf, Cut, Strength...)

`res/field/scripts/global_10000.s`, Surf by talking to the water (Script_3, `L_0232`):

1. `SystemMsg Global10000_Text_UsedSurf` ("{0} used Surf!{be01}": waits for a button), `SystemMsgClose`.
2. `L_005C`: `PlayerSetSpecialSequence 128` (bit 7: form 9, OBJ 237 Nate / 246 Rosa, the "use HM"
   sprite) and `ActorCmdExec 255` with `Move 162` (`ACMD_STAY_IDLE8_F`: 8 field frames), then
   `ActorCmdWait`. OBJ 237's billboard animation set 11: faces 0, 1, 2, 3, two field frames each, the
   last one held.
3. `PlayHMCutInEffect 0x8008` (the party slot; command 412,
   `Scrcmd_FldWipe3dobj_PlayHMCutInEffect` → `EventFieldEffect_CreatePokeSprite`,
   `src/ov036/fld3d_ci.c`, effect `FLD3DCI_POKE_SPRITE`): fades the top screen out to white
   (`GFL_FadeSet(FADE_ENGINE_A_WHITE, 0, 16, -1)`: 4 steps, every 2 frames), captures it as the
   background, builds a 3D scene (`res/field/cutins/3.json`: models 24 and 25, animations 26..28 of
   `a/1/1/6`) with the Pokémon's front sprite (96×96) pasted into the texture of model 24, fades back
   in from white and plays the animation. The cry plays on the 5th update (`cryDelay = 5`), holds 30
   frames, then its volume drops 16 a frame from 64 and it stops. The effect ends when the animations
   and the cry are done; the 3D layer is turned off at once (no fade back).
4. `PlayerSetSpecialSequence 1` (walking form; from the party menu, `L_006C`: sequence 8, the form
   of the current state), then `CallSurf` (`FieldSurfTCB_Callback`: the Pokémon on the water, wait
   15, jump).

Cut, Strength, Waterfall, Flash, Teleport, Dig and Dive use the same `L_005C`, `PlayHMCutInEffect`,
`L_006C`. Waterfall from the party menu skips the pose.

### Items

- An item ball (`global_7000` Script_401): when the player is in the walking form
  (`CheckPlayerFormModel`), `PlayerSetSpecialSequence 16` (form 4, OBJ 234 / 243) and `Move 154`
  (`ACMD_STAY_WALK_BOB`: 9 field frames lifting the actor 0, 0, 0, 0, 0, 4, 4, 3, 0 units) start at
  once, then "{player} found {item}!"; sequence 8 ends it after the message (`RTCallGlobal 2810`).
- Obtaining an item (`global_2800` `L_030F`, Script_16): the fanfare starts (`MEPlay SEQ_ME_ITEM`),
  `VMSleep 4`, the same pose, the message; after `MEWait` and `ActorCmdWait`, sequence 8 ends the
  pose, then the script waits for the button.
- Form 4's animation (billboard set 7, animation 1): face 0 for 5 field frames, face 1 for 4, held.
- **pokebw2 shows no item icon in the field**: the icon over the head comes from NoomEngine
  (`ObjectEvent.mostrar_icono_encima`), asked for here.

### Saving while surfing

Covered in `SURF.md` (port table, "Save and Continue").

## Port

| Behavior | pokebw2 | NoomEngine | Tessera |
|---|---|---|---|
| HM pose sheet | OBJ 237 / 246, 4 faces | `pose_mo.png` (128×32) | `<sheet>_field_move.png` beside the walking sheet (`nate_field_move.png`) |
| HM pose timing | set 11: 2 field frames a face, held | `poses.json` `mo`: [0,2]..[3,2] at 30 fps | `field/poses/field_move.tres`: frames 0..3, 4 ticks each, held |
| Item pose sheet | OBJ 234 / 243, 2 faces | `pose_objeto.png` (64×32) | `<sheet>_item_use.png` |
| Item pose timing and lift | set 7 anim 1 (5 + 4 field frames), `Move 154` lifts 4, 4, 3 | [0,5],[1,4]; no lift | `item_use.tres`: frames 0, 1, 1, 1 for 10, 4, 2, 2 ticks, lifts 0, 4, 3, 0 |
| Item pose start | item ball at once; obtained 4 field frames after the fanfare | with the message | `finditem` at once, `giveitem` after `item_delay_ticks` (8) |
| Item pose end | after the message (item ball) or after the fanfare and the pose (obtained) | when the message closes | once the pose has played, no fanfare plays and the text is printed |
| Item pose on the water | not in the walking form: no pose | — | no pose while `swimming` |
| Item icon | none | rises from 2 px over the frame to 12 in 0.25 s, until the message closes | `TFieldPose.show_overhead`: centre from 34 px over the feet up 10 px in 15 ticks; off with `TFieldPose.item_icon = false` |
| Cut-in | 3D scene (white fade out and in, the sprite on model 24, animations 26..28) | `CorteMOBW2`: dim, band opening, the sprite sliding right → centre → left (0.25 + 0.9 + 0.25 s) | `bw2_field_move_cut_in.tscn`: white out 8 ticks, white in 8, band and dim open while the sprite comes in 15, hold 54, leave 15, then gone at once |
| Cry | 5th update, 30 frames, fade 16/frame | `species_cry` on SFX | tick 10 of the scene, 60 ticks, fade 8 ticks, bus `Voice`; only when a cry file exists (`cry_dirs`) |
| Order | message closes → pose → cut-in → walking form → Surf | the same | `TBw2Surf.ask` → `TBw2FieldMove.use` → `TSurf.start` |
| Script | `PlayHMCutInEffect SLOT`, `PlayerSetSpecialSequence N` + `Move` | `finditem` pose | `playhmcutineffect` / `PlayHMCutInEffect(SLOT)`, `fieldmoveanim(SLOT)` (pose, cut-in, end), `playerpose(NAME)`, `itemuseanim(ITEM)`, `playerposeend` |

The 3D animation of the cut-in (models 24..28 of `a/1/1/6`) is not extracted, so its shape, slide
and length are unknown: the band is NoomEngine's 2D approximation, timed in ticks, inside pokebw2's
verified frame (white fade out and in, cry tick and length, abrupt end).

## Code

| File | What |
|---|---|
| `addons/tessera_runtime/field/t_pose.gd` | `TPose` (Resource): `sheet` or `suffix`, `frame_size`, `frames`, `ticks`, `lifts` |
| `addons/tessera_runtime/field/t_field_pose.gd` | `TFieldPose`: `register(name, pose)`, `named`, `can_play`, `sheet_for`, `play(node, pose)` (coroutine, holds the last frame), `end`, `show_overhead` / `hide_overhead`, `start_item(node, icon, delay)`, `end_item`, `is_item_starting`, `item_delay_ticks`, `item_icon`; names `FIELD_MOVE`, `ITEM_USE` |
| `addons/tessera_runtime/field/t_field_pose_script.gd` | `playerpose`, `itemuseanim`, `playerposeend` |
| `addons/tessera_runtime/nodes/tessera_actor.gd` | `set_pose_frame`, `clear_pose`, `is_posing`, `pose_frame`, `pose_lift`, `show_overhead`, `clear_overhead`, `overhead_risen` |
| `addons/tessera_runtime/inventory/t_item_script.gd` | `finditem` / `giveitem` hold the item up (`hold_up`) |
| `addons/tessera_runtime/screens/place_name/t_map_overlay.gd` | `FIELD_EFFECT_LAYER` (55) |
| `addons/tessera_pokebw2/field/t_bw2_field_move.gd` | `TBw2FieldMove`: registers the poses, the screen id `field_move_cut_in` and the commands; `use(player, pokemon)`, `play_cut_in`, `show_cut_in`, `cut_in()` |
| `addons/tessera_pokebw2/field/poses/` | `field_move.tres`, `item_use.tres` |
| `addons/tessera_pokebw2/screens/field_move/` | `bw2_field_move_cut_in.tscn` + `TBw2FieldMoveCutIn` (exports: `flash`, `dim`, `band`, `picture`, `cry_player`, timings, layout, `cry_dirs`) |

The cut-in is a game screen (module `SCREENS`, so a created project gets its own copy in
`res://screens/field_move_cut_in/`) shown on the field effect overlay, not on the screen stack: it
takes no input and the player is already locked. Debug sample `field_move_cut_in`.

## Tests

- `tests/core/test_field_pose.gd` (runtime, own sheets): frames per tick, held frame, lifts, end,
  abort, registry, the picture over the head and its rise, `finditem` / `giveitem` (start, delay,
  end, none on the water), the three commands.
- `tests/pokebw2/test_bw2_field_move.gd`: registration, Nate's and Rosa's sheets, the cut-in phase
  by phase (8, 8, 15, 54, 15 ticks; white; cry tick; gone at once), the order of the Surf start
  (message, four faces 4 ticks apart, cut-in right after, the Pokémon on the water, 15 ticks, hop),
  `fieldmoveanim`, `PlayHMCutInEffect`, `finditem` as Nate (lift 4, the Potion icon).
- Captures: `tests/ui/scene_lib/capture_field_moves.gd` (`hm_pose_0..3`, `cutin_white`,
  `cutin_enter`, `cutin_hold`, `cutin_leave`, `cutin_after`, `item_pose_0`, `item_pose_1`,
  `continue_surfing`).

## Not ported

- The 3D cut-in itself (models, particles, its exact motion); see above.
- Cries: Tessera has none; the cut-in plays `<cry_dirs>/<species id>.ogg|wav` when present.
- Other field moves (Cut, Strength, Waterfall, Flash, Dive...) and using them from the party menu:
  only Surf exists; `fieldmoveanim` is ready for them.
- The Pokémon Center poses (sequence 64) and the "put in the pocket" message of item balls.

## Art credits

| Used for | Source | Credit |
|---|---|---|
| `templates/pokebw2/assets/bw2/characters/nate_field_move.png`, `rosa_field_move.png` | NoomEngine's template `graphics/characters/bw2/<nate|rosa>/pose_mo.png` (pokebw2 OBJ 237 / 246), copied unchanged by `tools/demo/make_bw2_characters.gd` | Black 2 / White 2 |
| `nate_item_use.png`, `rosa_item_use.png` | NoomEngine's `pose_objeto.png` (OBJ 234 / 243), unchanged | Black 2 / White 2 |
| Item icons over the head | `templates/pokebw2/assets/bw2/items/` (already in the template) | Black 2 / White 2 |
| The Pokémon in the cut-in | the battle sprites of the module's sprite provider | Black 2 / White 2 |
