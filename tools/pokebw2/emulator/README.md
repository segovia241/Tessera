# Black 2 in an emulator

Scripts that run the user's own Black 2 ROM in DeSmuME (py-desmume, in a venv) to compare Tessera with the game and to
capture art the game only draws in 3D. A copy of the ROM is patched in place (`ndsfs.py` finds the archives): the
opening scene's field script gives the party and starts the battle, and a move's animation script is replaced by a
capture script.

- `to_battle.py ROM STATE`: a new game up to the battle's command menu, saved as a state.
- `play.py STATE OUT FRAMES EVERY [KEYS] [--top] [--rom ROM]`: loads a state, presses keys at given frames and saves
  screenshots.
- `make_stage_rom.py SRC DST STAGE`: every battle uses stage STAGE (5 is the grass).
- `capture_pano.s` (with `pano_views.json`): replaces Thunderbolt's animation; it hides the Pokémon and shows eight
  camera views, each with the field hidden for a while.
- `pano_stage.py FRAMES_DIR OUT_PREFIX`: reprojects those views onto the default camera and cuts out the two platforms
  at x2 (`<set>_base0.png` near, `_base1.png` far), printing their centres for `<set>_bases.json`.
