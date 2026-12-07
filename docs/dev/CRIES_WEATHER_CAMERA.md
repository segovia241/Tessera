# Cries, weather and the cutscene camera

## Cries (Pokémon module)

`TBw2Cries` (addons/tessera_pokebw2/cries): a species' cry is `<id>.ogg` (or `.wav`, `.mp3`) in the
game's `res://assets/pokemon/cries` (the species graphics editor writes there), else in the module's
art: the cries of B2W2's 649 species from Pokémon Essentials, copied by `tools/pokebw2/import_cries_ex.py` (later species are not shipped, nor their overworld sheets). Forms use their base species'. One plays at a time, on the Voice bus.

- Scripts: `playmoncry SPECIES, MODE` (`SPECIES_PIKACHU`, a name, or a variable holding a dex number;
  `CRY_MODE_*`, the faint mode lower and slower) and `waitmoncry`.
- Battles: a Pokémon's cry when it comes in (`TBattlePresenter.cries`). When it faints it cries as
  pokebw2's faint effect does (`res/battle/animations/effects/010.s`): `PlayCry EFFVM_ATTACKER, -5120`
  (`PokeVoice_AdjustSpeed`, `pm_voice.c`: the wave's speed 32768 - 5120 of 32768, so 0.84375: lower by
  about 2.9 semitones and 1.19 times longer; `faint_cry_speed`), `Wait EFFVM_WAIT_CRY`, then the faint
  sound (`SEQ_SE_DEAD`) and the drop (`faint_after_cry`; the wait is the cry's length at that speed,
  at most `faint_cry_wait_limit`). Scripts' `CRY_MODE_FAINT` keeps pokeemerald's value
  (`FAINT_PITCH` 0.8: pitch 14440 against 15360, release 200). pokebw2 also cries lower (-0xa00, 0.92)
  when a Pokémon in the yellow comes in (`BtlvMcss_PlayCry`, speed 0x80000000): not done.
- The field move cut-in and the species graphics editor (which shows Tessera's cry when the project
  has none) use them too.

## Weather (runtime)

`TWeather` (addons/tessera_runtime/weather): a map starts with its properties' weather
(`TMapProperties.weather`). `TWeatherView`, a node in the map over everything on it, follows the view
and draws in the game's pixels: rain, downpour, thunderstorm (lightning flashes), snow, blizzard, fog (a pale veil only,
with no drifting blobs: the owner found them too visible), sandstorm, ash, harsh sun, cloudy and
overcast tints, underwater bubbles. A change fades over the map's
`weather_fade_time`.

Scripts: `setweather WEATHER_X` keeps one, `doweather` shows it, `resetweather` keeps the map's own
again; a script's weather lasts until another map. The debug menu's Effects section has **Weather**
(`TWeather.debug_cycle`, entry id `weather`): each press fades the map being played to the next
weather of `TWeather.DEBUG_CYCLE` (rain, downpour, thunderstorm, fog, snow, blizzard, sandstorm,
ash, harsh sun, cloudy, overcast), then back to the map's own; its state is the weather showing or
being faded to (`TWeather.heading`, `TWeatherView.target`), by its `TMapProperties.Weather` key (a
debug name, not translated). Like a script's, it lasts until another map. Test:
`tests/pokebw2/test_cries_weather_camera.gd`. Constants: Tessera's names and pokeemerald's
(`WEATHER_SUNNY_CLOUDS`, `WEATHER_RAIN_THUNDERSTORM`, `WEATHER_FOG_HORIZONTAL`…).

## Cutscene camera (runtime)

`TCutsceneCamera` (addons/tessera_runtime/cutscene) takes the view off the player's camera for a
script: `camerafree`, `cameramoveto X, Y[, SPEED]` (cells), `cameramovetoxy X, Y[, SPEED]` (map
pixels), `cameramoveby DX, DY[, SPEED]`, `camerawait`, `camerabind ID` (follow a character),
`camerareturn[ SPEED]` (back to the player), `camerashake POWER, FRAMES`, and pokeemerald's specials
`SpawnCameraObject` / `RemoveCameraObject`. SPEED is cells per second (3.75, a walking step's). It
keeps the player's camera's zoom and limits.

`emote ID, EMOTE_X` (Pokémon module) shows a balloon of the emote sheet over a character and waits.
