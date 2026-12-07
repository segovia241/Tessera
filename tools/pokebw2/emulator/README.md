# Black 2 in an emulator

Scripts that run the user's own Black 2 ROM in DeSmuME (py-desmume, in a venv) to compare Tessera with the game and to
capture art the game only draws in 3D. A copy of the ROM is patched in place (`ndsfs.py` finds the archives): the
opening scene's field script gives the party and starts the battle, and a move's animation script is replaced by a
capture script.

- `to_battle.py ROM STATE`: a new game up to the battle's command menu, saved as a state.
- `play.py STATE OUT FRAMES EVERY [KEYS] [--top] [--rom ROM]`: loads a state, presses keys at given frames and saves
  screenshots.
- `DS_HOUR=<0-23>` before `to_battle.py` and `play.py` (`ds_clock.py`): the DS clock at that hour of today, so B2W2 lights
  the battle for it (evening, night). Used for `bw2_grass_eve` (18) and `bw2_grass_night` (23).
- `make_stage_rom.py SRC DST STAGE`: every battle uses stage STAGE (5 is the grass).
- `capture_pano.s` (with `pano_views.json`): replaces Thunderbolt's animation; it hides the Pokémon and shows eight
  camera views, each with the field hidden for a while.
- `pano_stage.py FRAMES_DIR OUT_PREFIX`: reprojects those views onto the default camera and cuts out the two platforms
  at x2 (`<set>_base0.png` near, `_base1.png` far), printing their centres for `<set>_bases.json`.
- `place_capture.py`: a whole battle place, field (the background) and stage (the platforms), for any
  `BtlvEffectBgData` row. `rom` writes a ROM whose every battle uses the field and stage asked for (their animations
  taken out, so all views agree) and whose Thunderbolt plays a capture script (13 camera views turned from the default
  camera's place; in each, the field alone, a black mark, the stage alone); `build` finds the marks in the frames and
  reprojects them into `<prefix>_backdrop.png` (1280x680, the whole area the battle camera shows) and the two
  platforms with their centres. The steps for a place:

  ```
  python3 place_capture.py rom test.nds place/cave.nds --type 5 --field 5 --stage 4
  venv/bin/python to_battle.py place/cave.nds place/cave_cmd.dst
  venv/bin/python play.py place/cave_cmd.dst place/cave/f 3200 1 "A@150,A@250,A@350,A@450" --top --rom place/cave.nds
  python3 place_capture.py build place/cave place/cave.nds.views.json place/cave/out
  ```

  (`test.nds`: the opening scene gives Pikachu, Thunderbolt first, and starts a wild battle; the four presses open
  Fight and choose it.) Then `out_backdrop.png` becomes `<set>_backdrop.png` with a `<set>_bg.tscn`, the platforms
  `<set>_base0/1.png` and the centres `<set>_bases.json`, in `addons/tessera_pokebw2/battle/scene/art/battlebacks/`.
  Done for `bw2_cave` (type 5, field 5, stage 4), `bw2_water` (type 8, field 8, stage 8) and `bw2_cave_water`
  (type 5, field 5, stage 9: only its platforms are used).
