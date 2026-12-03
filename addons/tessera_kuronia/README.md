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
- This folder has no `tessera_boot.gd`: it registers nothing on its own, so a game without the
  setting below does not see it.

## Screens

| Screen id | Scene | State |
|---|---|---|
| `title` | `screens/title/kuronia_title_screen.tscn` | The forest clearing with the data key, made from the owner's pictures in `art/title/` (the owner's reference was `Kuronia Resources/Amber Data Key in Woodland.png`). Layout: the "Pokémon" logo and KURONIA at the top, the data key lying on the ground, Press Start at the bottom. Entrance `title_enter` (2.6 s): from black, then the logos, then Press Start; `title` loops Press Start fading in and out; a press fades to white and opens `title_menu`. Emerald's "Pokémon" logo and Press Start are used from `addons/tessera_pokebw2/art/emerald/title/`. |

What moves, and where to change it (shaders in `screens/title/shaders/`):

- `forest_background`: canopy and side plants swaying, light and leaf shadows moving on the ground.
- `light_rays` (node `LightRays`) and `SunGlow`: sun rays from the top right.
- `motes`: dust floating in the light.
- `plant_sway` (node `FernsFront`): the front plants.
- `data_key`: the lens pulsing, the three lights one after the other (its sheen on the shell is off). `KeyGlow` and
  `KeyGroundGlow` (`glow_pulse`) pulse with it. Its shadow keeps it on the ground: `KeyContactShadow`
  and `KeyCoreShadow` follow its bottom edge (turned -0.11 rad, from about (228, 325) to (360, 310)),
  `KeyShadow` is the soft shadow around it, and `KeyBackShadow` is under its raised back end. A shadow
  further below or offset from that edge made the key look as if it floated.
- `logo_shine` (nodes `Logo`, `LogoShadow`): the lettering floating, and a soft light crossing it once every 14 s.
- `vignette`: dark corners and the dark border.

The game snaps nodes to whole pixels (`snap_2d_transforms_to_pixel`, `snap_2d_vertices_to_pixel`), so
anything that moves slowly moves inside a shader, with decimals and linear filtering. Moving a node a
few pixels makes it jump one pixel at a time.

`data_key.png` and `kuronia_logo.png` are drawn smaller than they are (0.33 and 0.5), with mipmaps.

The title is 16:9: every piece is placed on the whole 640x360 screen.

A game shows Kuronia's title with, in its `project.godot`:

```
[tessera]
screens/title="res://addons/tessera_kuronia/screens/title/kuronia_title_screen.tscn"
```

and this folder copied to its `addons/`.

To try it in the test game without changing its settings (copy this folder into
`~/.cache/tessera_tests/test_game/TestGame/addons/` and import first):

- `TesseraTestKit/kuronia/title_shot.gd -- <out folder>`: pictures of the entrance, of the title over a
  few seconds, of the fade out after a press and of the menu opened next.
- `TesseraTestKit/kuronia/play.gd`: opens the title for the owner to try by hand.

## Left in Tessera

General features added to Tessera while making Kuronia (they stay after removing it): none yet.

## Removing Kuronia

1. Delete `addons/tessera_kuronia/`.
2. In any game that used it, remove its `tessera/screens/*` lines that point here (the screens go
   back to their own copies or the module's).
3. Check: `git grep -n tessera_kuronia` finds nothing.
