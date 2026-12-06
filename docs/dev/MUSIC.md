# Music loops

Every music loops by Godot's own means, set in its `.import`; no script forces a loop
(`stream.loop = true` was removed from the wild battle, the trainers' eye music, the link battle and
the evolution scene: it made a track with no loop point start again from 0).

- **OGG / MP3**: `loop=true` and `loop_offset` (seconds). Godot goes back to `loop_offset` only when
  it reaches the file's end, so the file must end where the loop ends.
- **WAV**: `edit/loop_mode=2` (forward), `edit/loop_begin` and `edit/loop_end` (in samples of the
  file), so the file may go on after the loop; `compress/mode=2` (QOA) keeps it small in the game.

## Tessera's tracks

- B2W2's music (`tools/pokebw2/import_music.py`, NoomEngine's `nds_sseq.py` renderer) is the intro
  and one turn of the loop played after the first one (with its notes' tails), with the loop point
  in the `.import`. The tool now writes the point unrounded; the template's tracks were written with
  4 decimals (up to 1.6 samples at 32 kHz off, not audible).
- `battle_wild.ogg` (`SEQ_BGM_VS_NORAPOKE`) loops from 13.8947 s and `win_wild.ogg` (`SEQ_BGM_WIN1`)
  from 1.5789 s: NoomEngine's values (`data/music/battle_wild.tres`, `battle_win_wild.tres`), lost
  when the files were copied.
- `art/evolution/evolution.ogg` comes from La Base de Sky with its loop in its tags (`LOOPSTART`
  1014045, `LOOPLENGTH` 997436 at 65456 Hz: 15.492 → 30.730 s); it was cut at the loop's end
  (`ffmpeg -af atrim=end_sample=2011481`, tags kept) and loops from 15.492 s.
- Labo and Pokémon Center loop from 0: their sequences loop from their first tick.

Test: `tests/pokebw2/test_music_loops.gd` decodes every music past its end
(`AudioStreamPlayback.mix_audio`) and checks it goes on from its loop point, within 4 samples (a
sought playback starts a couple of samples off from where a loop lands).

## Changing map music (`TMapMusic`)

A map with other music than the one playing changes it as pokebw2 does (`field_sound.c`):

- **Walking into a connected map** (`FieldSnd_ChangeZoneBGM`): the old music fades out in 60 frames
  (`TMapMusic.fade_out_seconds`, 1.0) over the new map, then the new one starts at full volume
  (`fade_in_seconds`, 0: `FieldSnd_FadeInImmediate`). Cycling (pokebw2: 60 in, 60 out) and surfing
  (pokebw2 keeps the surf music) are not told apart.
- **A warp** (doors, Pokémon Center, Mart; `FieldSnd_SetZoneBGM` + `EventWaitFieldSound` in
  `EventMapChangeCore`): `TMapTravel` loads the next map on a thread while the screen fades out,
  reads its music (`TMapProperties.resolve_music` of the scene's root), and when it differs keeps the
  screen black while the old music fades out (60 frames); the new map starts its music at full
  volume as it fades in. Same music: no fade and no wait. `TMapTravel.wait_for_music = false` lets the
  old music fade over the new map instead. pokebw2 starts that fade at the door, before the screen
  fades, so its black lasts less; some entrances with a camera move use 30 out / 6 in
  (`entrance_camera.c`), not reproduced.
- A map without music keeps the current one; scripts, battles and fanfares use `TMapMusic.play`,
  which changes at once.

Measured in a Kuronia game (`--fixed-fps 60`, volumes printed each frame): Littleroot → Route 101
by the connection: t_01 fades from 0 dB to silence in frames 64-123 after the crossing, r_a at 0 dB
on frame 124 (before: cut on frame 64). Oldale Town → Pokémon Center → Oldale Town: black at frame
8, old music fades frames 8-68, the new map and its music (pokecen / t_02, 0 dB) on frame 69, black
until about frame 77 (before: cut on frame 9, black 8 frames). The template's Mart has the town's
music: nothing changes.
Test: `tests/core/test_map_properties.gd` (`_test_music_fade`).

## The music loop tool (Tools module)

The editor's Tools module (`TEditorScreen.MODULE_TOOLS`) has Music loops (`TMusicLoopsPanel`,
`TMusicLoops`), which needs no audio editor and runs where the editor runs (Android too):

- It works on the audio files of the project's `assets/audio/loop_work/` (OGG, MP3, WAV), which has
  a `.gdignore`: the game never imports them. Add file copies one there; Open folder shows it.
- The chosen file is decoded by Godot (`mix_audio`, at the audio server's rate) and shown as a
  waveform. Its loop starts as its tags say (`LOOPSTART` / `LOOPLENGTH`, read with `get_tags`, over
  the file's own rate), else the whole file; it is set with two fields or by clicking the waveform
  (left the start, right the end). Listen to the join plays the last 3 s before the end, then on
  from the start (an `AudioStreamWAV` looping in memory).
- Make music writes to `assets/audio/music/` (where the maps' and the Music tab's pickers look): an
  OGG or MP3 whose loop ends at its end is copied as it is with `loop_offset`; anything else becomes
  a WAV ending at the loop's end with its loop in the `.import` (QOA). Made again, the same output is
  replaced; a music of the project the tool did not make is never overwritten (`_2`). What was made
  is in `data/music_loops.json` ({output: {source, start, end}}).
- Tried in the test game on the original evolution track (40.5 s, loop 15.492 → 30.730 s): a 30.73 s
  WAV (5.4 MB, 1.1 MB once imported as QOA) that Godot loops from 15.492 s with no difference from the
  loop point past its end.

Test: `tests/app/test_music_loops_tool.gd` (fixture `tests/fixtures/audio/loop_tagged.ogg`: 3 s at
32 kHz, loop 1.0 → 2.5 s in its tags).
