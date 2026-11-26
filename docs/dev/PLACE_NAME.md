# Place name and season banners

What shows over the map when the player arrives somewhere: the place name banner (any game) and
the season banner (Pokémon games). Ported from NoomEngine (`addons/nova_rpg/rpg_map_name_popup.gd`,
`addons/nova_rpg/season/`, its docs `NOMBRE_LUGAR.md` and `SEASONS.md`), which follows Black 2 /
White 2: `src/ov036/field_place_name.c` and `place_name_letter.c` for the place name,
`src/ov035/event_season_banner.c` and `src/system/season.c` for the seasons.

| Path | Class | Module |
|---|---|---|
| `addons/tessera_runtime/maps/t_map_travel.gd` | `TMapTravel.events().map_entered(map, entry)` | rpg |
| `addons/tessera_runtime/screens/place_name/t_place_name.gd` | `TPlaceName`: when to show, holds | rpg |
| `addons/tessera_runtime/screens/place_name/t_place_name_popup.gd` | `TPlaceNamePopup`: the banner's timing and bands | rpg |
| `addons/tessera_runtime/screens/place_name/place_name_popup.tscn` | the plain banner | rpg |
| `addons/tessera_runtime/screens/place_name/t_map_overlay.gd` | `TMapOverlay`: the layers the banners draw on | rpg |
| `addons/tessera_pokebw2/screens/place_name/` | `TBw2PlaceNamePopup` and `bw2_place_name_popup.tscn` | pokebw2 |
| `addons/tessera_pokebw2/season/` | `TBw2Season`, `TBw2SeasonBanner`, `bw2_season_banner.tscn` | pokebw2 |
| `templates/pokebw2/assets/bw2/ui/place_name/`, `.../season/` | art | pokebw2 |

Seasons stay in the module: the B2W2 month rule, the banner art, Deerling's forms and seasonal
encounters are Pokémon things, and a generic RPG that wants seasons would want its own rules.
The runtime only knows that something may hold the place name banner.

## Arrivals

`TesseraMap.build()`, for a map in the tree, calls `TMapTravel.enter(map, entry)` after
`map_ready`. `entry` is `START` (the map started without a warp or a connection: a new game, a
scene change by code), `WARP`, `CONNECTION` (walked in from a connected map) or `CONTINUE` (a
`START` on the map a saved game continues on, `TSave.is_continuing`). Systems connect to
`TMapTravel.events().map_entered` in their boot script; the map never names them. Builds off the
tree (network previews, neighbour maps prepared on a thread) report nothing.

## When the place name shows

`TPlaceName.on_map_entered` (B2W2 `PlaceName_OnZoneChange`, NoomEngine `RpgMap.show_place_name`):

1. The previous place is the previous map's `place_name_key`, whatever it showed (B2W2's
   `IsLocNameIdxChanged` compares zones; NoomEngine only remembered names it showed, which misses
   A → B (hidden) → A). It is updated on every arrival.
2. Nothing shows when the map has no key, `show_place_name` is off or `place_display` forbids it
   (never; only on continue; not on continue).
3. Nothing shows when the key is the previous one, except when continuing (B2W2
   `BeginContinuePlaceNameDisp`).
4. The request waits while anything holds the banner (`TPlaceName.hold(owner)` /
   `release(owner)`): an arrival through a warp holds it until the `TMapTravel` fade has ended
   (NoomEngine showed it on `arrival_finished`), and the season banner holds it while it shows.
   Otherwise it shows on the next frame.

The banner scene is the map's `place_name_scene`, else the scene registered for the screen id
`place_name` (`TGameScreens.register`; the project setting `tessera/screens/place_name` overrides
it), else the plain one. The runtime registers the plain banner and the pokebw2 module registers
the B2W2 one after it, so Pokémon games get B2W2's. One banner node is kept and reused; a request
for a different scene replaces it.

`TPlaceName.show_text(tree, text, icon, info, scene)` shows a name from code. `reset()` forgets
the previous place, pending requests and holds.

## The banner (`TPlaceNamePopup`)

The root of a 640x360 scene. The script reaches its nodes only through exports: `name_label`,
`icon_rect`, `band` (the part that moves), `band_plate` (a part inside the band that stays still:
B2W2's background seen through the band's shape), `default_icon`. Timing and motion are exports
too, B2W2's by default:

| Mode (B2W2 `PLACE_NAME_MODE_*`) | Frames at 30 fps | What happens |
|---|---|---|
| `REST` → `PREPARE` | 1 + 14 | takes the request; an empty name goes back to rest |
| `ENTER` | 10 (+ 2 to settle) | 60 % straight from `band_from`, then half a sine of `band_swing` |
| `WAIT` | until the counter passes 30 | |
| `LAUNCH` | 2 | |
| `LAND` | 12 (+ 2) | straight to `band_to` |
| `HIDDEN` | until the counter passes 5 | then `finished` |

85 frames from the request to rest, 2.8 s. The band arithmetic is B2W2's in integers
(`PlaceNameMover_Update` with C division, `FX_SinIdx` through a 4096-entry table, `>> 12`), with
NoomEngine's two findings kept: the slide starts at frame 1 (one step is skipped: −32, −22, −16,
−11, −6, 0) and the swing always starts at frame 0 (`PlaceNameSwing_Init` reads before it copies),
and since `FX_SinIdx(0x7fff)` is 6/4096 and `>> 12` rounds down, the top band rests 1 px up.
Interruptions (`PlaceName_Interrupt`): a new name while one is coming in sends it out from where
it is with the counter at `12 · (1 − t / 10)`; while waiting or leaving it leaves at once; while
preparing it is dropped. The new one comes in after.

The banner advances with the frame time (`frames_per_second`, at most 4 frames per process
frame); tests turn `auto_advance` off and call `step()`.

**Plain banner** (`place_name_popup.tscn`): a dark panel with the icon and the name in the theme
font, at the top left, coming down from 56 px above with a 4 px swing. Games restyle it in the
scene.

**B2W2 banner** (`bw2_place_name_popup.tscn`, `TBw2PlaceNamePopup`): NoomEngine's layout. A
`Stage` of 320x180 DS pixels drawn at 2x holds two bands. The top band (`Top`: the crest at (0, 0),
the name at (30, 3) in Power Clear 13 px with a one-pixel shadow) comes from −32, swings −3 and
leaves to −64; the bottom band (`Bottom`, 12 px higher than B2W2's because the stage is 180 tall,
with the season icon at anchor (290, 188) plus the icon's cell origin) comes from +32, swings +3
and leaves to +32. Each band is a `TextureRect` with the band's shape and `clip_children`, holding
the plate (B2W2's BG3 rows of that band); the plate is moved opposite to the band, so it stays put
as the OBJ window does in B2W2. B2W2's bands are 256 wide; NoomEngine's tool lengthened them along
their diagonal to 320. `version` switches the B2 (dark plates, white letters) and W2 (light
plates, black letters) looks. The season is `info.season` or `TBw2Season.current()`.

## Drawing over the map (`TMapOverlay`)

The banners are not game screens. `TGameScreens.open` locks every local player while a screen is
open, and B2W2 lets the player walk while the place name shows; the screen stack also expects
screens to be closed by someone. So the banners go on their own `CanvasLayer`s under the root
(`TesseraOverlay50` for the place name, `TesseraOverlay110` for the season), each with a
see-through `TesseraScreenHost`: the same 640x360 design size and the same scaling as screens, so
they line up with the map in any window, in the HD render mode and inside the Tessera app. The
host, its container and the banner scenes ignore the mouse and the host's viewport has
`gui_disable_input`, so taps reach the touch pad and the map. The place name layer (50) is under
the screens (60) and the travel fade (100); the season layer (110) is over the fade, because the
season banner starts black and takes the place of the fade-in, as in B2W2. The layers live under
the root, so a banner keeps animating while the player walks into a connected map (the scene is
swapped under it).

## Seasons (`TBw2Season`)

| | B2W2 | Tessera |
|---|---|---|
| Clock's season | `Season_GetRealTime`: `(month − 1) % 4`, a new season every month | `target()`; project setting `tessera/pokebw2/season/mode`: 0 B2W2 (default), 1 meteorological (north), 2 fixed (`.../fixed`) |
| World's season | `GameData_GetSeason`, saved | `current()`, the game var `pokebw2_season` (season + 1; 0 = a new game, which takes the clock's) |
| When it changes | only arriving through a warp at an exterior (`EventMapChange_LoadSeasons`) | `on_map_entered` with `WARP` and `TBw2MapProperties.is_seasonal()` (seasonal and not indoor) |
| Banner | `EventSeasonBanner` instead of the fade-in; one per season gone by, from `Season_GetNext(previous)` | `show_banner(map, first, last)`; setting `tessera/pokebw2/season/banner` (default on) |
| Music | per season | `TBw2MapProperties.season` follows `current()` and the map's music is chosen again after a change |
| Forcing | debug | `TBw2Season.forced`, `month_override` |

While the season banner shows, the local players are locked (`TPlayerController.lock`) and the
place name is held; both are released when it ends, and the place name of the new map comes in.

`TBw2SeasonBanner` is the root of `bw2_season_banner.tscn` (exports `fade_target`, `picture`,
`pictures`, the timings). States `INIT`, `LOAD`, `FADE_IN`, `STAY`, `FADE_OUT`, `END`, each lasting
its duration + 1 frame:

| Type | In | Stay | Out | Speed | Skip |
|---|---|---|---|---|---|
| Field, last season | 10 | 60 | 20, blends into the map (alpha) | 30 fps (one frame every 2 physics ticks) | interact (A) |
| Field, a season in between | 10 | 30 | 10, to black | 30 fps | interact |
| Standalone (game start) | 30 | 120 | 60, to black | 60 fps | no |

One season: 96 frames (3.2 s); spring to autumn: 150 (5 s); standalone: 216. The fade in is a
brightness from −16 to 0 (`G2x_SetBlendBrightness`), the last fade out an alpha blend
(`G2x_SetBlendAlpha`). The 256x192 picture is drawn at 2x, centred, with 12 rows of black cut at
the top and bottom.

## Not done

- The standalone banner at the start of a game (`EventGameOpening`): the type exists, nothing
  shows it yet.
- Tiles changing with the season (`season_textures`), Deerling and Sawsbuck forms, seasonal
  encounters in battles: the data is stored, the systems are not there yet.
- The floor number is not added to the name (Porymap's "B1F" suffix).
- No sound, as in B2W2.

## Tests

- `tests/ui/test_place_name.gd`: arrivals and their entry, the name change rule, hidden names,
  coming back, the display modes, continuing, the registered scene, holds, waiting for the warp
  fade, the plain banner's 85 frames and its real time, the overlay taking no input.
- `tests/pokebw2/test_bw2_place_name.gd`: the B2W2 banner replacing the plain one, the band offsets
  frame by frame against B2W2, still plates, the wait, the way out, the three interruptions, B2 and
  W2, the season rules, the season banner's timings (one season, a chain, skipping, standalone, 30
  fps), and a warp arrival at a seasonal route (indoor and connections do not change it, the
  banner on its layer, the player and the place name waiting, then the B2W2 place name).
- Pictures: `tests/ui/scene_lib/capture_place_name.gd` (needs a display):
  `godot --path . --resolution 1280x720 -s res://tests/ui/scene_lib/capture_place_name.gd -- <folder>`.

## Art credits

| Used for | Source | Credit |
|---|---|---|
| Band shapes, B2 and W2 plates, season icons, place crests (`templates/pokebw2/assets/bw2/ui/place_name/`) | NoomEngine's template `graphics/ui/place_name/`, made by its `tools/rpg/build_place_name.py` from pokebw2 `res/graphics/field_place_name/` (the shapes lengthened to 320) | Black 2 / White 2 |
| Season banners (`templates/pokebw2/assets/bw2/ui/season/`) | NoomEngine's template `graphics/ui/season_banner/`, composed by its `tools/rpg/build_seasons.py` from the banner's tiles, palette and screen | Black 2 / White 2 |
| Name font | `addons/tessera_pokebw2/fonts/power_clear.ttf` | Pokémon Essentials |
| Data tile set | drawn by `TDataTiles` | Tessera |

Files were copied as they are and renamed in English (`ventana_*` → `band_*_shape`, `placa_*` →
`plate_*`, `estacion_*` → `season_*`). NoomEngine's numbered crests (`emblema_NNN.png`) are the
same pictures as its named ones and were not copied, nor its reference renders (`banda_*`).
