# Tile behaviors: soft ground

The behavior registry itself (`TBehavior`, ids, rule flags, how to add one) is in `CORE.md`; the
step effects file and its Effects tab in `MAP_EDITOR.md`; water and lava in `WATER.md`. This page is
about the soft grounds: `deep_snow`, `mud` and `deep_sand`.

## What they do

| Behavior | Id | Flag | Sinks | Speed | Leaves |
|---|---|---|---|---|---|
| `deep_snow` | `TBehavior.DEEP_SNOW` (29) | `F_SINK` | 10 rows, 2 soft rows over the cut | 0.5 | footprints that fade |
| `mud` | `TBehavior.MUD` (30) | `F_SINK` | 6 rows | 0.75 | a ripple at each step |
| `deep_sand` | `TBehavior.DEEP_SAND` (31) | `F_SINK` | 7 rows | 1.0 | tracks that fade |

`F_SINK` (bit 16) only marks the cell as soft ground; `F_CUSTOM_START` moved to bit 17 for it
(modules use it by name, so `TBw2Encounters.F_ENCOUNTER` followed). No rule of passability changes.
In the map editor they get a tile of the Behavior atlas like any built-in behavior (`TDataTiles`: labels
`DEEP SNOW`, `MUD`, `DEEP SAND`, colours of their own); the generic template's
`templates/game_base/tilesets/collision_tiles.tres` was rebuilt with `TDataTiles.build` for them.

## Where the values live

`TSoftGround` (`addons/tessera_runtime/field/t_soft_ground.gd`, a Resource) holds one behavior's look,
every value an exported property; `TSoftGrounds` (`t_soft_grounds.gd`) is the list. The game's list is
`res://data/soft_grounds.tres` (`TSoftGrounds.file`); without one the runtime's
`addons/tessera_runtime/field/soft_ground/soft_grounds.tres` (`TSoftGrounds.DEFAULT`) is used. It is
read once, again when `file` changes or after `TSoftGrounds.reload()`; tests can give a list with
`TSoftGrounds.use(list)`. A behavior a module registers after the list was read is not in it until
`reload`.

| Property | Default (snow / mud / sand) | What it is |
|---|---|---|
| `behavior` | `deep_snow` / `mud` / `deep_sand` | The behavior's name |
| `sink_depth` | 10 / 6 / 7 | Rows of the character's frame, from its bottom, not drawn |
| `sink_lowers` | on | The character is also drawn that many pixels lower |
| `sink_edge` | 2 / 0 / 0 | Rows over the cut that fade into the ground |
| `speed_factor` | 0.5 / 0.75 / 1.0 | How fast walking and running are, 0.1 to 1 |
| `footprints` | on / off / on | Leaves a mark on each cell of it walked off |
| `footprint_sheet` | `snow_footprints.png` / none / `deep_sand_tracks.png` | 16x16 marks |
| `footprint_directions` | on | The sheet has rows down, up, left, right; off: one picture turned |
| `footprint_frame_size` | 16x16 | |
| `footprint_color` | white | A tint; with no sheet, the colour of two made prints (`TSoftGround.made_print`) |
| `footprint_seconds` | 0.53 | Seconds the mark stays |
| `footprint_fade` | 0.53 | Seconds it then takes to fade out |
| `splash_sheet` | none / `mud_ripple.png` / none | Frames in a row |
| `splash_frame_size`, `splash_frames`, `splash_seconds` | 16x16, 4, 0.1 | |
| `splash_front` | off | Drawn over the feet instead of under the character |
| `splash_offset` | (0, 6) for mud | Pixels it is moved, without changing how it sorts |
| `splash_on_arrival` | on | Waits, unseen, until the character has walked onto the cell |

## How it is done

- **Sinking** (`TesseraActor`): `sink_pixels()` is the depth of the actor's cell; during a step it
  goes row by row from the depth of `motion_from` to that of `motion_to`; 0 while swimming, riding or
  jumping, and for `sinks_in_ground() == false` (`TBw2WildActor`: Pokémon that fly, float or swim).
  `_apply_sink` puts `field/soft_ground/sink.gdshader` on the body sprite (bottom `depth` rows of each
  frame not drawn, `edge` rows over them faded) and lowers the sprite by the depth when
  `sink_lowers`. It is hooked in `_apply_frame` and `_apply_pose_frame`, so the player, every
  character of a map and the followers (all `TesseraActor`) get it. The material is removed when the
  depth is 0, and the wild Pokémon's own water shader is left alone.
- **Speed** (`TWorld`): `force_step` stores `TActor.motion_rate = step_rate(...)`, the slower
  `TSoftGrounds.speed_factor` of the step's two cells for walk and run motions (`TMotion.is_walk`),
  1 for jumps, steps in place and swimming. `_advance` adds the rate to `motion_carry` each tick and
  advances a frame of the motion only when it reaches 1: a step of 16 frames takes 32 ticks at 0.5,
  22 at 0.75. The motion tables are not changed, so the pixels walked are the same.
- **Footprints and splashes** (`TStepEffects._on_cell_entered`): besides the effect of the file, a
  soft ground's `splash_effect()` plays on the cell entered and the `footprint_effect()` of the cell
  just left plays there (not after jumps, teleports or while swimming), as `TStepEffectSprite`s under
  the characters. New in `TStepEffects.Effect` for them: `directions` (a row per way; also read and
  written in `step_effects.json`), `color` (a tint), `on_arrival` and `shift`.

## From Black 2 / White 2 and La Base de Sky

- Black 2 / White 2 (pokebw2): deep sand sinks a character 7 pixels (`field_actor_tool.c`,
  `ActorTerrainEffect_DeepSand`: a draw offset of -7), hence `sink_lowers`. Marks are left on the tile
  the actor leaves (`ActorTerrainEffect_Footmark` with the original position's tile class,
  `Footmark_SetActor` at `FldAct_GetInitGPos`), stay 16 frames and fade out in 16 more
  (`fldeff_footmark.c`, `FootmarkTask_Update`, alpha 31 down by 2), 0.53 s each at the field's 30
  frames a second. A swamp step starts the big ripple (`ActorTerrainEffect_SplashOrSwamp`,
  `FldeffRipple_Start(..., 1, 0)`: texture 46, 4 frames of 3 ticks, set lower and further back).
  The art comes from its field effect textures through `tools/pokebw2/import_soft_ground_art.py`:
  snow footprints nf_mark_u/d/l/r (files 29-32), deep sand tracks nc_mark_u/l (33-34), the big ripple
  (46). Black 2 / White 2 has no deep snow nor mud that sinks: their depths and speeds are Tessera's
  choice, and only the bike is slowed in deep sand there (`FieldPlayerGrid_UpdateBikeMove`).
- La Base de Sky: its bush depth (`Sprite_Character.update_bitmap`, `BushBitmap.pbBushDepthBitmap`)
  hides the bottom rows of a character and draws the two rows over the cut at 2/3 and 1/3, which is
  `sink_edge`; `Game_Character.calculate_bush_depth` keeps the depth 0 while jumping. Its footprints
  (`update_footsteps`, `FootprintsSettings.FADE_OUT_SPEED`) fade a mark left on the cell walked off.
  Only the ideas were taken; no code or art.

## Not reproduced

- Black 2 / White 2's turning pieces of the tracks (nc_mark_ul/ur/dl/dr, sc_mark_*) and the
  per-character choice between footprints and tracks (`footprintType`); the seasons (mud leaving snow
  footprints in winter).
- The luminance table Black 2 / White 2 applies to the marks (`FieldEffects_ApplyLuminanceTable`).
- A sunk character's shadow is still drawn.
- A small character (a follower Pokémon) sinks the same rows as a person, so in deep snow little of
  it shows.

Test: `tests/run.sh test_soft_ground` (a map made in the test with a lane of each ground; the player,
a character of the map and a companion that follows).
