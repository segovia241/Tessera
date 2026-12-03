# Kuronia

The owner's own game, made on Tessera. Everything that belongs to Kuronia only (its screens, art,
texts, data) lives in this folder and nowhere else, so that Tessera can be left with its templates
alone by deleting it.

## Rules

- Nothing of Kuronia is written outside `addons/tessera_kuronia/`. Tessera's templates
  (`templates/`), the runtime (`addons/tessera_runtime/`) and the Pokémon module
  (`addons/tessera_pokebw2/`) are not changed for Kuronia's look.
- What Kuronia needs that any game could use (a new kind of node for a title, an option of a
  screen's script) goes into Tessera as a general feature, with its own test and docs, and stays
  when Kuronia is removed. Such changes are listed below under "Left in Tessera".
- Kuronia replaces Tessera's screens through the game's project settings
  (`tessera/screens/<id>`), never by editing the original scenes. The Emerald title
  (`addons/tessera_pokebw2/screens/title/emerald_title_screen.tscn`) stays as it is.
- This folder has no `tessera_boot.gd`: it registers nothing in a game on its own, so a game without
  the setting below does not see it. In the Tessera app it adds one project template,
  **Pokémon Kuronia** (`app/module.gd`, found by `TModuleRegistry` in addons; not copied into the
  game): the Pokémon B2W2 template with this folder, Kuronia's title ejected to the project's
  `screens/title/` and Kuronia's translations set. Projects made from it show Kuronia's title.

## Screens

| Screen id | Scene | State |
|---|---|---|
| `title` | `screens/title/kuronia_title_screen.tscn` | The forest clearing with the data key, made from the owner's pictures in `art/title/` (the owner's reference was `Kuronia Resources/Amber Data Key in Woodland.png`). Layout: the "Pokémon" and KURONIA titles at the top (`LogoGroup`, drawn at 0.56), the data key lying on the ground, Press Start at the bottom. Entrance `title_enter` (2.6 s): from black, then the titles, then Press Start; `title` loops Press Start between full and 82 %; a press fades to white and opens `title_menu`. |

The titles (`LogoGroup`): `pokemon_title.png` (the owner's `titlemon.png`) and `kuronia_lettering.png`
(the owner's KURONIA lettering), both black and white pictures coloured by `title_metal.gdshader`:
silver metal from white to `#B4C2D8`, Ink-navy lines and sides (`#131F30`), a navy outer border
(`PokemonRim`, `KuroniaRim`: `title_rim.gdshader`) and a soft shadow. The earlier lettering, with
leaves, trees and a clock, is kept as `kuronia_lettering_ornate.png`. Turned off in the scene
(`visible = false` or `textured = 0`), to turn back on: the moving blue light inside the border in the
manner of the Diamond and Pearl title (`title_border.gdshaderinc`, base `#0659AD`), the fill between
the two titles (`BorderBridge`, made by `tools/make_title_bridge.py`) and the thin light outline
(`*Outline` nodes).

Press Start is a Label (`PressStart`) in `fonts/m5x7.ttf` at 32 (imported without antialiasing,
hinting or subpixel positions), White with a 1 px Ink shadow, its text the key
`KURONIA_TITLE_PRESS_START` of `i18n/kuronia.csv` (en, es).

What moves, and where to change it (shaders in `screens/title/shaders/`):

- `forest_background`: canopy and side plants swaying, light and leaf shadows moving on the ground, and
  the palette's cool grade over the picture (`grade_*`, `keep_saturation`; PALETTE.md).
- `light_rays` (node `LightRays`) and `SunGlow`: sun rays from the top right.
- `motes`: dust floating in the light.
- `plant_sway` (node `FernsFront`): the front plants.
- `data_key`: the blue lens pulsing, the three white lights turning blue one after the other. The parts
  are found by colour inside rects in pixels of `data_key.png`: change `lens_rect`, `lights_rect`,
  `first_light` and `light_step` if the picture changes. So that the key belongs to the picture it
  takes the scene's light: drawn in game-sized pixels (`texels_per_pixel`), the forest's grade
  (`grade_amount`), the same moving spots of light as the ground (`noise`, `dapple_*`, keep them equal
  to the background's), the sun from the top right (`sun_*`) and the ground's darkness on its lower
  side (`ground_*`). `KeyGlow` and `KeyGroundGlow` (`glow_pulse`) pulse with it. Its shadow keeps it on
  the ground: `KeyContactShadow` and `KeyCoreShadow` follow its bottom edge (turned -0.074 rad, from
  about (221, 310) to (366, 299) on the screen), `KeyShadow` is the soft shadow around it, and
  `KeyBackShadow` is under its raised back end.
- `title_metal` (nodes `Pokemon`, `Kuronia`): the titles floating 1 px, the forest's light passing over
  the metal, a bevel on the letters (`bevel_*`) and a short sparkle every 8 s, on the tip of the K's
  leaf and then on the accent of the é (`spark_a`, `spark_phase`, in pixels of the pictures).
  `texels_per_pixel` is 1 / (the node's scale × `LogoGroup`'s scale): change it with either scale.
- `title_rim`: the borders and shadows of the titles, floating with them.
- `vignette`: dark corners and the dark border.

The game snaps nodes to whole pixels (`snap_2d_transforms_to_pixel`, `snap_2d_vertices_to_pixel`), so
anything that moves slowly moves inside a shader, with decimals and linear filtering. Moving a node a
few pixels makes it jump one pixel at a time.

The title pictures are bigger than they are drawn, with mipmaps: they are meant for a game drawn in HD
(Tessera's `canvas_items` drawing, see "Left in Tessera"), where they stay sharp. In a game drawn in
Pixel mode they are reduced to 640x360 and the small details of the lettering are lost.

The title is 16:9: every piece is placed on the whole 640x360 screen. The old `kuronia_logo.png` and
`logo_shine.gdshader` are no longer used by the scene.

A game shows Kuronia's title with, in its `project.godot`:

```
[internationalization]
locale/translations=PackedStringArray(..., "res://addons/tessera_kuronia/i18n/kuronia.en.translation", "res://addons/tessera_kuronia/i18n/kuronia.es.translation")

[tessera]
screens/title="res://addons/tessera_kuronia/screens/title/kuronia_title_screen.tscn"
```

and this folder copied to its `addons/`.

To try it in the test game without changing its settings (copy this folder into
`~/.cache/tessera_tests/test_game/TestGame/addons/`, add the translations above and import first):

- `TesseraTestKit/kuronia/title_frames.gd -- <out folder> [frames] [hd]`: frames of the title after its
  entrance (`hd` draws it at the window's resolution in a game set to Pixel).
- `TesseraTestKit/kuronia/title_shot.gd -- <out folder>`: pictures of the entrance, of the title over a
  few seconds, of the fade out after a press and of the menu opened next.
- `TesseraTestKit/kuronia/play.gd`: opens the title for the owner to try by hand.

## Left in Tessera

General features added to Tessera while making Kuronia (they stay after removing it):

- Addons' own app modules (2026-12-03): `TModuleRegistry` also finds `addons/<addon>/app/module.gd`.
  Docs: `docs/dev/UI.md` (App modules); test: `tests/app/test_project_service.gd`
  (`tests/fixtures/addon_modules/`). `tests/app/make_project.gd` takes a template id.
- HD drawing (2026-12-03): new projects choose **HD** (`display/window/stretch/mode="canvas_items"`,
  the default and the template's) or **Pixel** (`viewport`) in the new project dialog, and
  `TesseraScreenHost` renders the screens at the window's resolution in HD. Docs:
  `docs/dev/ARCHITECTURE.md` (Display), `docs/user/GETTING_STARTED.md`; tests:
  `tests/ui/test_game_screens.gd`, `tests/app/test_project_service.gd`.

## Removing Kuronia

1. Delete `addons/tessera_kuronia/` (its project template leaves the app with it).
2. In any game that used it, remove its `tessera/screens/*` lines and its two `kuronia.*.translation`
   entries that point here (the screens go back to their own copies or the module's).
3. Check: `git grep -n tessera_kuronia` finds nothing.
