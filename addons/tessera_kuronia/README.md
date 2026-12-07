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
  game): the Pokémon B2W2 template with this folder, Kuronia's screens (`SCREENS`: the night title
  and its menu, ejected to the project's `screens/title/`, and the pause menu, to `screens/start_menu/`)
  and Kuronia's translations set. Try a project made from it with TesseraTestKit
  `kuronia/template_check.gd` (made with `tests/app/make_project.gd ... kuronia`).

## Maps

- [MAP_DESIGN.md](MAP_DESIGN.md): how to design a good Kuronia map, the owner's rules with their
  reasons, the method, the tools, the checklist before showing a map and the log of the owner's
  remarks.
- [TERRACES.md](TERRACES.md): how the terraced snowy summit was built.
- The neighbours' texts of the trailer maps are keys of `i18n/kuronia.csv` (`KURONIA_NPC_<MAP>_<NAME>`);
  the chimney smoke is `art/tiles/chimney_smoke.png` (4 frames, one tile animation per cell).
- Trailer battles in the maps (TRAILER.md, blocks B5 to B7), each played again every time:
  five visiting trainers in Pueblo Farol (`maps/trailer_town.pks`, trainers
  `data/trainers/kuronia_*.json` with their `mechanic`, texts `KURONIA_TRAINER_*`), each using its
  mechanic on its first turn; two wild Primals, Groudon at the crags' east cave mouth
  (`maps/trailer_crags.pks`) and Kyogre at the end of the coast's pier (`maps/trailer_coast.pks`),
  both `setwildbattle` with a wild Pokémon file (`data/wild/kuronia_primal_*.json`: the Orb held, its
  moves and EVs; texts `KURONIA_EVENT_*`), invisible events (no overworld sprite of either exists; Kyogre stands on the pier's last cell, as a cell of the sea
  is at another elevation than the pier and could not be talked to from it);
  and a raid den in Prado Susurro (`maps/trailer_meadow.pks`, `raidbattle(kuronia_raid_kyurem)`,
  `assets/characters/raid_den.png` drawn with PixelMath: a ring of the sheets' grey rocks with a red
  beam, the beam brighter on the idle frame). Before each trainer battle its beaten flag is cleared;
  every one sets `battlecanlose` and heals the party after it (`HealPlayerParty`, which also makes
  that place the respawn point). A Primal or the raid beaten or caught hides until the map is
  entered again. The trainers' front sprites and eye music are B2W2's
  (`tools/pokebw2/import_trainers.py`). They stand still and only battle when talked to (no
  sight). The kit's map scripts (`TesseraTestKit/trailer/maps/*.py`) do not place any of them: a map
  rebuilt with the kit loses them. Every Pokémon has the best IVs and 252 EVs in two stats.

  | Who | Map, cell (talk from) | Pokémon | What it does |
  |---|---|---|---|
  | Veteran Bruno (`veteran_m`) | town (13, 12), south-west corner of the plaza | Lucario 55 @ Lucarionite: Close Combat, Meteor Mash, Extreme Speed, Swords Dance | Mega Evolves |
  | School Kid Lani (`school_kid_f`) | town (22, 13), south-east corner of the plaza | Pikachu 55 @ Pikanium Z: Volt Tackle, Iron Tail, Knock Off, Quick Attack | Catastropika (Volt Tackle's Z-Move) |
  | Artist Vera (`artist`) | town (10, 17), the green south of the street | Zoroark 55, Tera Dark: Night Daze, Flamethrower, Sludge Bomb, Nasty Plot | Terastallizes |
  | Pokéfan Galo (`pokefan_m`) | town (25, 18) | Zekrom 55: Bolt Strike, Outrage, Crunch, Dragon Dance | Dynamaxes |
  | Backpacker Kira (`backpacker_f`) | town (13, 18) | Charizard 55, Gigantamax factor: Flamethrower, Fire Blast, Air Slash, Focus Blast | Gigantamaxes (G-Max Wildfire from its Fire moves) |
  | Primal Groudon | crags (24, 4), the east cave mouth (24, 5) | Groudon 65 @ Red Orb: Precipice Blades, Heat Crash, Stone Edge, Swords Dance | wild; Primal Reversion as it comes out |
  | Primal Kyogre | coast (21, 22), the pier's end, beside the fisherman (21, 21) | Kyogre 65 @ Blue Orb: Origin Pulse, Water Spout, Ice Beam, Thunder | wild; Primal Reversion as it comes out |
  | Raid den | meadow (17, 22), west of the path from the town (17, 23) | Kyurem 50: Freeze-Dry, Dragon Pulse, Earth Power, Focus Blast | Dynamax raid (long HP box, barrier) |

## Screens

| Screen id | Scene | State |
|---|---|---|
| `title` | `screens/title_night/kuronia_night_title_screen.tscn` | The night title (below); the template's. |
| `title_menu` | `screens/title_night/kuronia_night_title_menu.tscn` | Its menu with the save's previews (below). |
| `start_menu` | `screens/start_menu/kuronia_start_menu.tscn` | The pause menu (below). |
| `challenge` | `screens/challenge/kuronia_challenge_screen.tscn` | The New Game rules (Nuzlocke, randomizer, level cap), script `TBw2ChallengeScreen`, row `kuronia_challenge_row.tscn` (one value label per kind: on, off, other), tab `kuronia_challenge_tab.tscn` (a look for the current tab and one for the rest). First the mode (Normal, Nuzlocke, Randomlocke: `kuronia_challenge_modes.tscn` with one `kuronia_challenge_mode_card.tscn` each), then only that mode's tabs; Start asks first (`kuronia_challenge_confirm.tscn`), then goes on to `bw2_intro`. The rules of a mode are one list with a heading per section (`kuronia_challenge_heading.tscn`), not tabs; Normal has none (no level caps) and goes straight to the question. Mouse over a card, row or answer selects it, a click chooses; a finger taps once to select, twice to choose. The actions are buttons with their key (`screens/common/kuronia_action_button.tscn`), no bar of hints. The Options screen's sounds and the title's music. The template's `tessera/game/start` is `challenge`. Modes, question and touch made on 2026-12-06, not yet seen by the owner (see docs/dev/pokebw2/CHALLENGE.md). |
| `capture_zones` | `screens/zones/kuronia_zones_screen.tscn` | The capture zones and their state (not visited, pending, caught with the Pokémon, failed), script `TBw2ZonesScreen`, row `kuronia_zone_row.tscn` (`TBw2ZoneRow`, one group of nodes per state). Opened from the pause menu, not a row: L and the bottom left button `ShortcutButtons/ZonesButton` (icon `art/start_menu/capture_zones_button.png`), only while the Nuzlocke is on. By touch: a finger dragged on the rows (or the wheel) scrolls them, Volver is the action button with its key B; sounds of the Options screen (`select1` scrolling, `cancel1` closing). |
| `pokedex` | `screens/pokedex/kuronia_pokedex_screen.tscn` | The National Pokédex (script `TBw2PokedexScreen`, row `kuronia_dex_row.tscn`, the owner's Sword / Shield icons): filters All, Seen, Caught, the entry of the selected species; X plays the cry, A asks for the details (`details_requested`, nothing yet). Opened from the pause menu's POKÉDEX row. Approved and wired; see docs/dev/pokebw2/POKEDEX.md. |
| `bag` | `screens/bag/kuronia_bag_screen.tscn` | The bag in Sword / Shield's layout with Kuronia's look (below), the runtime's `TBagScreen`. Opened from the pause menu's MOCHILA row and by the party's Give. Approved and wired. |
| `box` | `screens/box/kuronia_box_screen.tscn` | The PC boxes in Sword / Shield's layout with Kuronia's look and Emerald's font (below), the module's `TBoxScreen`. Opened by the PC. Approved and wired. |
| `save` | `screens/save/kuronia_save_screen.tscn` | The save screen in Sword / Shield's layout with Kuronia's look (below), the runtime's `TSaveScreen`. Opened by the pause menu's Save row. Made 2026-12-07, wired, not yet seen by the owner. |
| `link` | `screens/link/kuronia_cgear_screen.tscn` | The connection screen as Black 2 / White 2's C-Gear at x2 (below), the module's `TBw2LinkScreen` with its hub and skins. Opened from the pause menu's Link button, with L or the C-Gear button on the field. Made on 2026-12-07; x2, skins and the shortcut after the owner's first look. |
| `bw2_intro` | `screens/intro/kuronia_intro_screen.tscn` | The template's Professor Juniper intro (an instance of the module's scene) ending in Pueblo Farol (`start_map` `res://maps/trailer_town.tscn`, the player in the square where the map places it) instead of the truck; `fallback_map` is the truck while the game has no Pueblo Farol. The four trailer maps ship in `template/` (`maps/trailer_{town,meadow,coast,crags}.tscn`, the tile set `tilesets/kuronia_last.tres` with its sheets in `assets/tiles/atlases/`, the wild tables `assets/encounters/trailer_*.tres`, the people and the Pokémon they use, their names `PLACE_TRAILER_*` in `i18n/kuronia.csv`), so a new project starts in Pueblo Farol. |
| `dexnav` | `screens/dexnav/kuronia_dexnav_screen.tscn` | The DexNav (script `TBw2DexNavScreen`, the owner's two levels): a tab per kind of encounter of the place ("Cueva" on a cave map; no fishing tab, the water one holds the rods' species), inside the list of its species (seen ones as a pale silhouette) with search level, chain and chances. A on a seen species closes the menus and starts the search on the map (`TBw2DexNavSearch`): the Pokémon hides, shaking grass or bubbles mark it, the player walks into it; HUD `kuronia_dexnav_hud.tscn` (a silhouette named ??? until caught). Opened from the pause menu's DEXNAV row; see docs/dev/pokebw2/POKEDEX.md. |
| (first title, unused) | `screens/title/kuronia_title_screen.tscn` | The forest clearing with the data key, made from the owner's pictures in `art/title/` (the owner's reference was `Kuronia Resources/Amber Data Key in Woodland.png`). Layout: the "Pokémon" and KURONIA titles at the top (`LogoGroup`, drawn at 0.56), the data key lying on the ground, Press Start at the bottom. Entrance `title_enter` (2.6 s): from black, then the titles, then Press Start; `title` loops Press Start between full and 82 %; a press fades to white and opens `title_menu`. |

Every Kuronia screen that shows a Pokémon (pause menu plates, bag cards, title party, save screen,
Pokédex, DexNav, capture zones) instances `screens/common/kuronia_pokemon_picture.tscn`: the template's
`pokemon_picture.tscn` with Kuronia's sprites (`art/pokemon/kuronia_sprite_provider.tres`), so all of
them show the same icon and sprite. The PC boxes give the same provider to their slots.

### Night title (v2, the template's title)

`screens/title_night/kuronia_night_title_screen.tscn` is the second title, made from the owner's
reference `Kuronia Resources/titlescreen-v2/objetivo.png`: the moonlit valley with the river and the
city, the glowing tree on the left, the grass and broad leaves at the bottom, the titles in the empty
sky on the right. It keeps the first title's `PressStart`, animations and script; its own title is below. The Kuronia template points
`tessera/screens/title` to it.

Its menu (Continue, New Game, Options) is drawn over it, under the titles:
`screens/title_night/kuronia_night_title_menu.tscn` (the runtime's `TTitleMenuScreen`, `opaque` off,
no background) with one `kuronia_night_title_menu_row.tscn` per entry, in the Press Start lettering;
the selected row has Press Start's thin side lines and a soft glow behind it. With a save, the save shows on the
right under the titles (`SavePanel`), all at 1:1 (640x360):

- `kuronia_night_save_preview.tscn`: the name and place at the top and, at the bottom over the grass,
  a row of play time, money (`kuronia_night_bag_preview.tscn`, `TBagSavePreview`) and Pokédex seen
  (`kuronia_night_pokedex_preview.tscn`, `TBw2PokedexSavePreview`; hidden until the Pokédex records
  them, M2-21). The two are inside it (`inner_previews`), so the row centres itself.
- `kuronia_night_party_preview.tscn`: the player's front sprite (Nate or Rosa by the save's sheet,
  `TBw2PlayerSavePreview`) in the middle, in front, and the party behind, half on each side in
  order (`balance_rows`), each a front sprite (`kuronia_night_party_front.tscn`). They rise away
  from the player in a U (`rise`), the nearest stand in front, each overlaps its neighbour by
  `overlap_share` of the narrower one, and a side wider than `row_widths` (to the menu on the left,
  to the screen's edge on the right) packs its outer Pokémon towards the player.

The menu shows them instead of the template's through its `preview_scenes` (ids `tessera.state` and
`pokebw2.party`; the money and the Pokédex are inside the first one, not previews of their own). The
menu's lettering is Pokémon Diamond's (`pkmndp.ttf`), which has no space: Power Clear is its
fallback. Its `Warning` (before a
new game over a save) covers the screen in night blue. `title_leave` only fades Press Start out and
`title_return` brings it back when the menu is cancelled. It opens only where
`tessera/screens/title_menu` points to it.

- Layers (`art/title_night/`): `sky_valley.png` (the valley under a clear sky), `cloud_bank_a.png`, `cloud_bank_b.png`, `falling_leaves.png`, `trunk.png`, `leaves.png` (and its mask `leaves_sway.png`), `grass.png`, all 1664x936 and drawn over
  the whole screen, and the title's `logo.png`, `logo_streak.png`, `logo_plate.png`, `logo_ghost.png`, `pokemon.png`. They are made from the owner's three pictures by `tools/make_title_night.py`
  (run it again after changing a picture).
- `night_valley` (node `SkyValley`): the city's lights twinkle (`city_*`), the river ripples and
  glints (`river_rect`, `ripple_*`, `shimmer`), faint stars in the dark sky (`star_*`).
- `falling_leaves` (node `FallingLeaves`, between the trunk and the canopy): now and then a leaf comes
  out from behind the canopy, starting only where the leaves are thick (`canopy`, inside `from_rect`), one of the owner's five loose leaves (`falling_leaves.png`, its empty pixels filled with the leaves' colour so no dark rim shows when
  it is drawn small), swinging,
  drifting, turning and flipping over on the way down, and fading out before `ground`. `count` 4
  leaves, each falling for `fall_seconds` 9 s once every 11 to 19 s (`period_min`, `period_max`),
  `leaf_pixels` 17.
- Clouds (the owner's own, apart from the sky): `cloud_bank` sends each cloud across the sky from
  right to left, behind the tree and the title, tinted to the night (`cloud_tint`, its alpha how
  much it shows). Five clouds from the owner's two banks (`CloudBankA` to `CloudBankE`, two of them
  mirrored with `flip`): the higher ones bigger and faster, the ones near the horizon small, faint
  and slow (`top`, `cloud_size`, `period` 150 to 320 s); `phase` spreads them so the sky has clouds
  from the first frame. The owner's arcs of clouds (nubes2.png, nubes4.png) are not used: standing
  still they looked pasted on.
- `Trunk` stands still; `canopy_sway` (node `Leaves`, the owner's branch with its leaves): only the lit
  leaves move, a little (`amplitude` 1.6, `speed` 0.7), where `leaves_sway.png` is white; the branch
  is black in it and stands still;
  the glowing leaves breathe (`glow_breath`).
- The title (`LogoGroup`, from the owner's "titulo objetivo.png"): `Logo` ("KURONIA VERSION"),
  `Streak` (the blue energy streak), `Plate` (a soft dark shade made from the shape of the owner's
  `bgtitle.png`, fading into the sky: the owner found the black plate with its silver rim too hard) and `Ghost` (a grey echo up and to the left, hidden since the
  plate came: `visible = false`), pictures of one size made by the same tool, `LogoGlow`, all inside `LogoGroup/Kuronia` (scale 0.82), and
  `Pokemon` (the first title's "Pokémon" lettering in silver, `pokemon.png`, scale 0.95) above it
  with a small gap: the two sizes are set on `Kuronia` and `Pokemon` so the words match in width. The title stands still (`float_pixels` 0, at the owner's
  request). `logo_shine` (first title's) sends a light across the lettering every 9 s;
  `energy_streak` makes light flow through the streak and pulses.
- `PressStart` has a dark outline (`outline_size`, `font_outline_color`) and a thin line on each side
  (`LineLeft`, `LineRight`, fading outwards, each over a dark `...Border` line), children of the label
  so they blink with it. Entrance (`title_enter`): the plate fades in at 0.75-1.05 s, the streak comes in from the right with a flash at
  0.85-1.2 s, then the lettering (1.1-1.8 s), and "Pokémon" comes down onto it (1.5-2.0 s).
- `plant_sway` (node `Grass`) and `motes` (node `Fireflies`, a few pale blue lights over the valley)
  are the first title's shaders with other values.

Try it with `TesseraTestKit/kuronia/night_frames.gd -- <out folder> [frames]` in a copy of the game
with this folder in its `addons/`.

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

### Pause menu (the template's start menu)

`screens/start_menu/kuronia_start_menu.tscn` (the runtime's `TStartMenuScreen`): the entries in a
column on the left: Pokédex, DexNav, Bag, Town Map, Trainer Card, Save and Options. Pokédex, DexNav,
Town Map and Trainer Card are rows of this scene only (`own_entries`) and open nothing until those
screens exist. Each row has its icon at 1:1: Black 2's field menu icons (Pokédex, Bag, Trainer Card,
Save, Options; a girl's Pokédex and Bag by `TBw2GenderIcons`; the pale one while selected), and
DexNav's and Town Map's drawn with PixelMath in their style, cut on the left as theirs
(`art/start_menu/dexnav.png`, `town_map.png` and their `_selected`; the documents are
`Kuronia Resources/pause-menu/dexnav.pxm.json` and `town_map.pxm.json`). Pokémon, PC Storage (the
`box` screen), Link and the capture zones are not rows: they open with the `page_next` action (R),
`box_mode` (Y), `multiplayer_menu` (−) and `page_previous` (L). The last three are touch buttons too,
at the bottom left (`ShortcutButtons`: `ZonesButton`, `BoxButton`, `LinkButton`, icon and name with
the key at their right, icons `art/start_menu/*_button.png` drawn with PixelMath); "[R] Pokémon" is
the only hint written at the bottom right (the party is touched on the panel). A button whose entry
is hidden by its `visible_when` hides: Link without a network, the zones without the Nuzlocke.
Pokémon, Pokédex, DexNav, Town Map, PC Storage and Link also wait for a flag each (`entry_flags`):
`FLAG_SYS_POKEMON_GET` (R, the "[R] Pokémon" hint and the party plates, `TKuroniaPartyLink.hidden_without_entry`),
`FLAG_SYS_POKEDEX_GET`, `FLAG_SYS_DEXNAV_GET`, `FLAG_SYS_TOWN_MAP_GET`, `FLAG_SYS_PC_GET` (Y and its
button) and `FLAG_SYS_LINK_GET` (− and its button). They are the Pokémon module's flags, on by default,
so the template's menu, which does not name them, is as before; a project made from the Kuronia
template starts with the six off (`app/module.gd`, `FLAGS`), and its scripts turn each on as the player
gets it (`setflag(FLAG_SYS_POKEDEX_GET)`). With all of them off the menu lists Bag, Trainer Card,
Save and Options. On the right the party in 2x3 (`TPartyPanel`, `kuronia_party_plate.tscn` on
`TPartyPlate`: icon, name and gender, level always shown, status under the name, HP bar with the
numbers beside it), filled again whenever a screen above closes. The art is drawn with PixelMath at
1:1, at most 15 colours each (documents in `Kuronia Resources/pause-menu/`):
- each row is `art/start_menu/menu_row.png` (170x34; `menu_row_selected.png` while selected and for
  the press blink), shaped like Black 2's field menu buttons (a tab on the top left that steps down
  at 45 degrees, the same line parting the dark and the lighter fill) and ending in a point with an
  accent chevron; its title is `pkmnems.ttf` at 26, the icon against the left edge;
- each plate is `party_plate.png` (208x44; `party_plate_fainted.png` through a `TPartyPlateSkin`),
  slanted one pixel every four rows, with the accent stripe, a dark icon zone, a lighter right zone
  behind the level and HP with a halftone edge, and an accent line on top;
- the HP bar is the `hp_frame.png` nine-patch (an `HP` tag, a rim, a dark trough); the fill is in
  its `Track`.

Behind them a white `Background` and the
`Pattern` (`art/start_menu/pattern.png`: the owner's `Kuronia Resources/pause-menu/fondo_formas.webp`
made white with its darkness as opacity by `tools/make_pause_background.py`), tinted by the
player's gender (`TBw2GenderTint`: navy for a boy, maroon for a girl); the white is not tinted. It opens only where
`tessera/screens/start_menu` points to it. Try it with TesseraTestKit `kuronia/night_pause.gd`.

### Party (the pause menu's second state)

`screens/party/kuronia_party_screen.tscn` (the Pokémon module's `TPartyScreen`, screen id `party`): what
the pause menu turns into when the `page_next` action (R) is pressed. It draws the same background and
the six plates where the pause menu has them, so only the left side changes: the entries give way to
the front sprite of the Pokémon under the cursor (`cursor_picture`, `pokemon_picture_large.tscn` at 2x)
and, once a plate is chosen, to the party menu's entries (Summary, Switch, Item, Cancel:
`kuronia_party_menu_button.tscn`, `art/party/menu_button*.png`). The message is written in the bottom
bar. Cancel goes back to the pause menu. Being the game's `party` screen, the Bag and anything else that
asks for a Pokémon open it too.

### Menu animations

Both screens have a `StateAnimations` player, edited in the scene:

- pause menu: `enter` on opening (0.26 s: the background comes in from the right, then the entries
  slide in from the left and the party and the place fade in); `to_party` and `from_party` (0.14 s)
  when the party screen opens right over it and when it closes: the entries leave to the left and
  come back, and the menu's own party and place hide meanwhile (`TKuroniaMenuStates`);
- party: opened over the pause menu it does not cover it and hides its own background
  (`TKuroniaPartyOverMenu`), so only the left side changes; `enter` brings the front sprite in from
  the left and fades the quick facts in, `leave` takes them out before the screen closes on cancel
  (`TPartyScreen.leave_player`).

The quick facts (`kuronia_pokemon_info.tscn`, `TKuroniaPokemonInfo`) follow the cursor through the
screen's `cursor_shown` signal: types, ability, held item, experience to the next level with its bar
and the four moves with their PP.

### Menu sounds

`audio/se/`: La Base de Sky's interface sounds, as the owner asked (2026-12-05), played where its
scripts play them (`048_UI/002_UI_PauseMenu.rb`, `007_UI_Party.rb`, `020_Audio/003_Audio_Play.rb`):

| File | Sky's file | Pause menu | Party |
|---|---|---|---|
| `menu_open.ogg` | `GUI menu open` | opening | |
| `menu_close.ogg` | `GUI menu close` | closing | going back to the pause menu |
| `sel_cursor.ogg` | `GUI sel cursor` | moving the cursor | moving the cursor, over the plates and in a menu |
| `sel_decision.ogg` | `GUI sel decision` | choosing an entry | entering, choosing a Pokémon or a menu entry |
| `sel_cancel.ogg` | `GUI sel cancel` | | cancelling a menu or a switch |
| `party_switch.ogg` | `GUI party switch` | | two Pokémon switching places, leaving and coming back |

Sky plays them at 80 % volume; here they play at the UI bus's volume. A row clicked or touched, a
bottom button and a shortcut key play `sel_decision` too (before 2026-12-06 only the pad did).

The other screens use the Options screen's sounds, Black 2 / White 2's (`addons/tessera_pokebw2/audio/se/`):
`select1` for the cursor, `decide1` for a choice, `cancel1` for going back and closing, `open1` for a
question opening:

| Screen | Sounds |
|---|---|
| Title (night) | `decide1` on the press that leaves it; music `title.ogg` |
| Title menu | cursor, choice (also by click or tap), `cancel1` closing; the warning opens with `open1` and is left with `cancel1`; music `title.ogg`, stopped when Continue loads the game |
| New Game rules | cursor, tabs, cards, `decide1` for a value, a mode and Begin, `cancel1` back, `open1` the question; music `title.ogg` until the opening plays its own |
| Bag (and its party) | cursor, pockets, toss count; `decide1` an item or entry; `cancel1` leaving its menu and closing |
| Pokédex | cursor and filters; `decide1` details; `cancel1` closing |
| DexNav | cursor and sections; `decide1` entering a section, searching; `cancel1` leaving a section, closing |

`title.ogg` is B2W2's title music (`SEQ_BGM_TITLE`, rendered by `tools/pokebw2/import_music.py
--only title` into the Pokémon module): the sequence has no loop of its own, so the 45 s track loops
whole.

### Battle

`screens/battle/kuronia_battle_scene.tscn` inherits the template's `battle_scene.tscn` and only
restyles it: HP boxes with type chips (`art/types/`, icons of 10x10 in a 16x16 canvas in
`art/types/icons/`), the Mega / Primal / Dynamax icon left of the name (`art/battle/`), and
Kuronia's own transitions on the `Effects` node: `kuronia_mega_effect.tscn` (with the primal and
Rayquaza variants in `species_scenes`), `kuronia_dynamax_effect.tscn`, `kuronia_tera_effect.tscn`
and `kuronia_z_power_effect.tscn`. They are drawn after later games' sequences, not B2W2's, and
hide the HP boxes and the message box while they play. Dynamax and Terastallization need the
flags `FLAG_BATTLE_DYNAMAX` and `FLAG_BATTLE_TERA`.

Dynamax HP boxes: while a Pokémon is Dynamaxed its box shows a red plate of the same size
(`art/battle/hpbox_dynamax_foe.png` 104x24, 6 colours; `hpbox_dynamax_player.png` 114x25, 8
colours), set on every box of `kuronia_battle_scene.tscn` as `plate` and `dynamax_plate_texture`
(`TBattleHpBox`). The plates are made by `tools/make_dynamax_hp_box.py` from the foe plate and
B2W2's player plate, Kuronia's greys and blues mapped to reds. A raid's foe box is longer
(`hpbox_raid_foe.png`, 152x24, `raid_stretch`, `raid_extra_width` 48); the player's box keeps its size. Under it the raid
barrier (`screens/battle/raid_shield.tscn`, a `TBattleRaidShield` with eight
`raid_shield_segment.tscn`, each `art/battle/raid_shield.png`, 8x8, drawn for Kuronia: Sword and
Shield's barrier has no B2W2 picture) shows the segments still standing.

### Bag

`screens/bag/kuronia_bag_screen.tscn` follows the owner's Sword / Shield picture at 640x360, 1:1:

- the background is its own scene, `kuronia_bag_background.tscn`: the Pokédex's moving grid (the
  `Scroll` parallax) drawn at x2 with nearest filtering, so its squares are 16 pixels, without the
  Pokédex's chevron band; a pale blue panel over the right side, cut by a diagonal from (300, 0) to
  (232, 360) with a blue and white edge, and a faint Poké Ball (`art/bag/emblem.png`) at the bottom
  right;
- every text is in `power_clear` / `power_clear_bold` 26 at 0.5 through `LabelSettings` in `fonts/`
  (`clear_text_dark`, `_muted`, `_light`, `clear_bold_dark`, `_muted`, `_light`), each with the
  box's three stacked one-pixel shadows (right, down, diagonal): `#d8d8d8` under dark text, dark grey
  under light text;
- top left the bag icon (`art/bag/bag_icon.png`, 24x24, drawn with PixelMath in the pocket icons'
  style: white outline, the screen's blues) on a dark rounded plate, and MOCHILA in `power_clear_bold`
  52 at 0.5 (`fonts/clear_bold_title.tres`: the font's pixels at exactly x2, its shadow two pixels);
  the give and choose prompts start at x 152, after it; under it the party as
  six cards (`kuronia_bag_party_card.tscn`, a `TPartyPlate`: menu icon, name, gender picture from
  the battle's `gender_male.png` / `gender_female.png`, HP bar and numbers, level, status), filled by
  a `TPartyPanel`;
- top right TU DINERO in a white pill; under it the pockets as icons (`kuronia_bag_pocket_icon.tscn`,
  the pictures of `kuronia_bag_pockets.tres`, 32x24, the same open or not): the category icons of the
  battle's bag menu (La Base de Sky's PBS pictures, `tessera_pokebw2/art/pbs/ui/bag_*.png`), the Poké
  Ball for Items and the potion for Medicine cut from them; the TM disc, the berry and the key drawn
  with PixelMath in their style (white outline, grey corners, one colour and its light; documents in
  `Kuronia Resources/ui/bag/`, with `bag_icon.pxm.json`). Each sits on
  a dark rounded plate (`Plate`); the open pocket's plate is blue with a white border (`Current`);
  then ◄ ► buttons, and the pocket's name on a slanted dark tab;
- the items (`kuronia_bag_item_row.tscn`): white pills, the selected one a black pill with white text
  and its quantity on a blue cap (two looks, `normal_frame` and `more_name_labels`), the registered
  item's Y mark; 7 rows show, a blue arrow above or below (`more_above`, `more_below`) when the list
  goes on;
- under the list the item's name on a slanted strip and its description;
- the item's menu (`kuronia_bag_action_button.tscn`: the current entry a black pill with a chevron) and
  the toss count are white pop-ups beside the selected row (`beside_row_panels`);
- the bottom bar: A Confirmar, ◄► Bolsillo, B Volver (no Sort or Favourite: Tessera has neither).

Use and Give pick the Pokémon on the cards themselves: the bag's `own_screens` gives the `party`
screen the scene `kuronia_bag_party.tscn` (a see-through `TPartyScreen`, one column,
`vertical_step` 1) whose cards lie exactly over the bag's, with the cursor (a blue frame,
`selected_frame`) starting on the first and the question in a dark pill beside the title. The
party's Give and a choose prompt show beside the title too.

### PC boxes

`screens/box/kuronia_box_screen.tscn` follows the owner's Sword / Shield pictures at 640x360, 1:1:

- the background is its own scene, `kuronia_box_background.tscn`: the bag's as it was before
  2026-12-06's restyle (the Pokédex's moving grid and chevrons, the pale blue panel, the faint Poké Ball) with the diagonal moved left, from
  (170, 0) to (122, 360), so the party cards cross it as Sword / Shield's do;
- every text is in Emerald's font, `fonts/power_red_and_blue_intl.ttf` (La Base de Sky's
  "power red and blue intl", with ñ, accents and ¿), 26 at 0.5, through `LabelSettings` in
  `fonts/`: `emerald_text_dark`, `_muted`, `_light`, and `_red`, `_blue`, `_green` for the mode's
  name (`TBoxScreen.mode_label_settings`: coloured text with a pale shadow of its colour, as
  Emerald's coloured text; a tint would darken the shadow with the text). Each draws Emerald's shadow as pokeemerald's glyphs have it
  (`graphics/fonts/latin_normal.png`): one pixel right, one down and one diagonal, `#d8d8d8` under
  dark text (pokeemerald's), dark grey under light text (chosen, not measured);
- top left the Black 2 Pokémon icon and CAJAS PC; under it EQUIPO on a slanted dark tab and the
  party as six white cards (`kuronia_box_party_slot.tscn`, a `TBoxSlot` with `name_label` and
  `level_label`);
- in the middle the box's name over its wallpaper's banner (`wallpaper_header`, Black 2's 112x19
  banner at 1:1 in a thin white frame) between ◄ ►; the box's wallpaper fills the whole pale blue
  side behind everything (`BackWall`, a `Polygon2D` the shape of the background's panel that clips
  its child `wallpaper`; `wallpaper_region` 6, 39, 156x114 is the picture's body without the banner),
  drawn at x4 so it covers the side, with a pale blue veil at 4 % over it (`Veil`). The owner chose it
  on 2026-12-06, after the body at x2 inside the box's frame: an exception to 1:1 (the body at 1:1 is
  far smaller than the screen). The 6x5 slots (`kuronia_box_slot.tscn`: a see-through rounded square
  and the icon) sit in a see-through white frame;
- the cursor is Sword / Shield's V (`art/box/cursor.png`, drawn with PixelMath in white so the mode's
  colour tints it: red select, blue move, green group move), above the slot or the card;
- top right the mode in a white pill (Y MODO and the mode's name); under it the Pokémon's panel
  (`info_group`, hidden on an empty slot): name and level on a slanted dark strip, the sprite, and
  Tipo, Habilidad, Naturaleza, Objeto as caption and value rows (`*_format` keys give the values bare);
- the Pokémon's menu is the party's (`kuronia_party_menu_button.tscn`) over the panel; the box list
  (X) is a white window of 24 entries (`kuronia_box_list_entry.tscn`, `TBoxListEntry`: name, a bar
  that fills, the count, a blue frame on the current box); the messages show in a white pop-up with
  a blue border over the box;
- the box's Fondo option (A on the box's name) opens the wallpaper picker (`WallpaperPicker`): a
  white window on the left with FONDOS and the 24 wallpapers, 4 by 6
  (`kuronia_box_wallpaper_entry.tscn`, `TBoxWallpaperEntry`: a 56x32 part of each picture at 1:1, a
  blue frame on the current one). The wallpaper under the cursor fills the side behind at once; the
  box, its name and the Pokémon's panel hide meanwhile (`hidden_while_picking`). A keeps it, B puts
  the old one back;
- the bottom bar: A Confirmar, X Lista de cajas, L/R Caja, B Volver (no Search: Tessera has none). Y is
  named only once, in the mode's pill (the owner, 2026-12-06: it showed twice, and X's pill under the
  box went down to the bar);
- by touch (the pad hides here): invisible `Button`s (`touch` style, empty) over the mode pill
  (`Mode/Touch`), the box's arrows and name (`Box/Header/PreviousTouch`, `NextTouch`, `NameTouch`), X
  and B in the bottom bar (`BottomBar/List/Touch`, `BottomBar/Back/Touch`); slots, cards, the box
  list, the wallpaper picker and the menus are tapped as docs/user/pokebw2/POKEMON_STORAGE.md says;
- sounds: the Options screen's (`select1` moving, `decide1` choosing, `cancel1` putting back and
  closing);
- releasing is Emerald's: the icon shrinks to 1/16 in 120 frames, then two messages (no cry).

The scenes are made by TesseraTestKit `kuronia/make_box_scenes.py` (`KURONIA_BOX_OUT` names the folder
it writes to; by default the main repository's).

Not yet: Sword / Shield's stats and moves in the panel, and a hand that lifts the carried Pokémon (they
are drawn over the cursor's slot).

### Save screen

`screens/save/kuronia_save_screen.tscn` (the runtime's `TSaveScreen`, the same flow and timings as
Black 2: ask, overwrite warning with No selected, saving, done after 150 frames, error) follows Sword /
Shield's save screen (the owner's `pokemon_sword_save_functions_4.webp`) at 640x360, 1:1:

- the background is one picture, `art/save/background.png`: on the left a pale pastel gradient (pink
  at the bottom left to the bag's grey at the top right, six diagonal bands) with the Pokédex's 8 px
  grid in each band's darker tone; Kuronia's white and blue edge; a darker pale blue diagonal band; the
  bag's pale blue panel on the right. Over it the save icon as a faint watermark
  (`art/save/watermark.png` in the accent blue at 16 %, as the bag's Poké Ball);
- top left the notebook and pen icon (`art/save/icon.png`, 32x32) and GUARDAR;
- on the right the party on six slots (`kuronia_save_party_slot.tscn`: the flat Poké Ball
  `art/save/ball_slot.png` and Kuronia's picture standing on it), filled by `TPartySavePreview`'s
  `slot_pictures` from the game being played (`save_previews`); an empty place shows only the Ball;
- Hora actual (date and time), Ubicación actual, Tiempo de juego; the message in the white pop-up
  with the blue border of the bag and the boxes (the question, the warning, saving, done);
- the two answers as pills (`kuronia_save_button.tscn`: `art/save/pill.png` white with the bag's
  grey rim; selected `pill_selected.png` black with an accent rim, light text and the chevron cursor
  `art/save/cursor.png` at its left). "Guardar tu progreso" / "Volver a la aventura"; over a save of
  another game "Guardar encima" / "Conservar la anterior";
- bottom right "Último guardado" with the date and time of the save in the slot, hidden on a first save;
- every text in Emerald's font through `fonts/emerald_text_dark`, `_muted` and `_light`, at 26 by 0.5.
  The title is small (13 px) where Sword / Shield's is big: the font is kept at its native size;
- pad: up and down between the two pills, A chooses, B is No; by touch each pill is a `Button`;
  sounds `select1` moving and `decide1` choosing (the Options screen's).

The art was drawn with PixelMath (documents in `Kuronia Resources/ui/save/`: `background`,
`save_icon`, `watermark`, `pill`, `pill_selected`, `cursor`, `ball_slot`). The screen used to be the
module's `bw2_save_screen.tscn`, whose party preview (`party_save_preview.tscn`) draws Black 2's icons
with the battle's provider: a Kuronia project ships only the Black 2 icons of a few species, so the
owner's Charizard showed as "?" there.

### C-Gear (connection screen)

`screens/link/kuronia_cgear_screen.tscn` is the C-Gear of Black 2 / White 2 (`src/ov079/c_gear_sw.c`)
at 640x360, written by `~/Documents/GitHub/TesseraTestKit/kuronia/make_cgear_scene.py` (run it to
remake the scene, or edit the scene by hand and stop using it).

**Drawn at x2.** Every picture of the C-Gear has `scale = Vector2(2, 2)` (nearest, no smoothing) and
the text is power_clear 26 at scale 1: the owner chose it on 2026-12-07 because at 1:1 it looked too
wide and empty. An exception to 1:1, as the boxes' wallpaper. The DS screen at x2 is 512x384, so the
hub shows its middle: the rings centred, cut at the top and bottom.

- **Hub**: the ground and the rings (`Backdrop`, `Rings`: the skin's pictures), the GEAR title, the
  clock (`kuronia_cgear_clock.gd`, `TKuroniaCGearClock`: four digit cells of `clock_digits.png`, the
  AM / PM plate, the blinking colon, 12-hour time) top left with RADAR under it, the battery and the
  signal icon (green connected, red not) top right with edit, help and power under it, the dots bar in
  the middle. The three markers are the C-Gear's: IR (left) asks for an address, ONLINE (right) opens
  the internet page (dark without the WebRTC plugin), WIRELESS (bottom) opens the local network page.
  Edit opens the skin picker, power closes. Each marker is `kuronia_cgear_marker.tscn` (lamp, marker,
  the selected ring, name). The corners at the bottom are left to the touch pad.
- **Sections** (`Lan`, `Internet`, `Room`), with `Menu` over them: the IR menu's striped backdrop
  and glow (`src/ov036/ircbattlemenu.c`), the header bar (`menu_header_narrow.png`) and the return
  button. Plates are `kuronia_cgear_plate.tscn` (the IR menu's red, blue and orange plates, 360x144 on
  screen); rows of rooms and players `kuronia_cgear_row.tscn` (the IR menu's bar as a nine-patch, 64
  high, as wide as its list). The lists are in `ScrollContainer`s: three rooms or players show, the
  cursor scrolls to the rest. The internet page's two plates are staggered, as the IR menu's.
- **Wallpapers (skins)**: `kuronia_cgear_skin_<name>.tres` (`TBw2LinkSkin`: the pictures of
  `Hub/Backdrop`, `Hub/Rings` and `Hub/Dots`, and a thumbnail). The first, Classic, is the C-Gear's
  rings; the other 16 are downloaded C-Gear wallpapers from the owner's picture (Pikachu, Minccino,
  Munna, Purrloin, Audino at the Pokémon Center, Croagunk, Piplup, Venusaur, Charizard, Blastoise,
  Victini, Porygon-Z, Pokémon Café, Reshiram, Zekrom, Worlds 2011). A wallpaper takes the rings'
  place at x2, centred, over the plain dark ground (`wallpapers/ground.png`), and hides the dots bar;
  the markers, clock, GEAR, battery, signal and icons stay on top. The edit button opens
  `SkinPicker`: a strip 82 high along the bottom, one `kuronia_cgear_skin_entry.tscn` per skin (a
  64x48 thumbnail at 1:1, a thin cyan frame when selected, its name in one small line at native
  size), scrolling left and right. The wallpaper under the cursor shows behind at once, A keeps it,
  B puts the old one back. The choice is the save's variable `LINK_SKIN`.
- **On the field**: `kuronia_cgear_shortcut.tscn` (`TBw2LinkShortcut`, set as the template's
  `tessera/link/shortcut_scene`): L (the action `link_screen`, changed in the controls menu) or the
  round button at the top right open the C-Gear in one press, where the map has a Network and the
  player stands free. It asks no flag (`required_flag` is empty; the pause menu's Link button still
  needs `FLAG_SYS_LINK_GET`). B or power on the hub go back to the map.
- Text: power_clear 26 at scale 1 (`kuronia_cgear_text_{light,teal,dim}.tres`); texts
  `KURONIA_CGEAR_*` in `i18n/kuronia.csv`.
- Art: `art/cgear/`, made by `tools/pokebw2/import_cgear_art.py` from `res/graphics/c_gear`,
  `gsync_menu` and `wm_icon` (Black 2's male C-Gear, scheme 0). The wallpapers
  (`art/cgear/wallpapers/`: 256x192 each with 166 rows of picture in the middle, their thumbnails and
  the ground) are cut by `~/Documents/GitHub/TesseraTestKit/kuronia/cut_cgear_wallpapers.py` from the
  owner's picture (`~/Downloads/gear/34518.png`): a grid of 256x174 cells at 1:1, the site's blue bar
  of their first 8 rows dropped, the octagon corners left transparent. Their top and bottom 9 rows
  are not in the picture. The thumbnails are the only pictures made smaller (averaged 4 by 4).
  Drawn with PixelMath for 16:9: `wide_backdrop.png` (the rings past the DS screen), `wide_frame.png`
  (unused since x2) and `menu_header.png` (documents in `Kuronia Resources/cgear/`);
  `menu_header_narrow.png` is `menu_header.png` cut to 320 (its ends and its middle).
- Sounds: the Options screen's (`select1`, `decide1`, `cancel1`); the C-Gear's own are not
  imported.
- Differences from the C-Gear: the wallpapers are drawn as they are, not blended over the ground as
  the game does (CGearSw_SetSkinBlend), and miss 9 rows at the top and bottom; the C-Gear's own colour
  schemes and markers' shapes (round, hexagon, heart...) are not here; the radar and help icons do
  nothing, no battery level, the IR marker means "address" (Tessera has no infrared), the markers do
  not light up when a friend is near.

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

- Save previews and the screen stack (2026-12-04, night title): `TBw2PlayerSavePreview`,
  `TBagSavePreview`, `TBw2PokedexSavePreview`, `inner_previews` on the state and party previews,
  the party preview's rows (`per_row`, `balance_rows`, `rise`, `overlap_share`, `row_widths`),
  `TPokemonPicture.fit_width`, the title's `return_animation`, and each screen drawn above the one
  under it (`TGameScreens.SCREEN_Z_STEP`). Tests: `tests/pokebw2/party/test_party_screens.gd`,
  `tests/ui/test_title.gd`, `tests/ui/test_game_screens.gd`.
- In-game menu (2026-12-04): `TStartMenuScreen.entry_ids`, `own_entries` (`TStartMenuItem`),
  `shortcuts`, `entry_icons`, `entry_selected_icons`; `TBw2GenderIcons`, `TBw2GenderTint`;
  `tools/pokebw2/import_field_menu_icons.py`; `TPartyPanel`; `TPartyPlate.level_with_status` and `hp_fill_width` 0; `TTitleMenuScreen.preview_scenes`; the play button checks the import (`TProjectRunner`). Tests:
  `tests/ui/test_start_menu.gd`, `tests/pokebw2/party/test_party_screens.gd`.
- Step effects (2026-12-06), made with PixelMath from Kuronia's own tiles (`Kuronia
  Resources/tilesets/last/`), 16x16 frames in a row: `art/step_effects/tall_grass.png` (5 frames: the
  lower rows of the tall grass tile itself, cut with blade tips, over the feet; a few blades of it fly
  up as the step lands, the cut piece stays while the character stands), `dry_grass.png` (the same
  from the dry grass tile, behavior `dry_grass`), `ripple.png` (5 frames, a ring made of the water
  tile's own light wave dashes, on `water`), `sand_footprints.png` (1 frame in the sand tile's shadow
  colour and one step darker, that lingers 1.5 s fading, turned the way the character walks,
  behavior `sand`). `template/data/step_effects.json` lists them, and the module copies `template/`
  over the new game (the Pokémon template keeps Emerald's tall grass only). The wild Pokémon's
  rustling grass uses the cell's effect. Test: `tests/ui/test_step_effects.gd`.
- A game's own screen effects scene (2026-12-06): the project setting `tessera/effects/scene`
  (`TScreenEffects.SCENE_SETTING`, `scene_path`). Kuronia's template sets
  `effects/kuronia_screen_effects.tscn`, the runtime's scene inherited with a darker night and dusk
  (`day_tint`: night 0.34, 0.39, 0.62 instead of 0.56, 0.61, 0.82). Docs: `docs/user/SCREEN_EFFECTS.md`,
  `docs/dev/GAME_SHELL.md`; test: `tests/ui/test_screen_effects.gd`.
- Bag (2026-12-06): `TGameScreen.own_screens`; `TBagScreen.more_above`, `more_below`,
  `beside_row_panels`, `beside_row_offset`, `beside_row_limits`; `TBagItemRow.normal_frame`,
  `more_name_labels`, `more_count_labels`; `TBagActionButton.normal_frame`, `more_title_labels`;
  `TPartyScreen.vertical_step`; `TPartyPlate.gender_icon`, `male_texture`, `female_texture`,
  `selected_frame`. Docs: `docs/dev/INVENTORY.md`, `docs/dev/GAME_SHELL.md`,
  `docs/dev/pokebw2/PARTY.md`; tests: `tests/ui/test_bag.gd`,
  `tests/pokebw2/party/test_party_screens.gd`.
- Save screen (2026-12-07): `TSaveScreen.save_previews`, `date_label`, `clock_label`, `place_label`,
  `play_time_label`, `last_saved_group`, `last_saved_date_label`, `last_saved_clock_label`,
  `yes_labels`, `no_labels`, `ask_yes_key`, `ask_no_key`, `overwrite_yes_key`, `overwrite_no_key`,
  `date_key`, `clock_key`, `date_text` (texts `SAVE_DATE`, `SAVE_CLOCK`);
  `TPartySavePreview.slot_pictures`. Docs: `docs/dev/TITLE.md`, `docs/dev/pokebw2/PARTY.md`,
  `docs/user/TITLE.md`; tests: `tests/ui/test_save_screen.gd`, `tests/pokebw2/party/test_party_screens.gd`.
- PC boxes (2026-12-06): `TBoxSlot.provider`, `name_label`, `level_label`, `level_format` and icons
  cut by `TBattleSpriteProvider.icon_frame_count` (not as squares); `TBoxScreen.sprites`,
  `wallpaper_region`, `wallpaper_header`, `wallpaper_header_region`, `wallpaper_picker`, `wallpaper_picker_grid`, `wallpaper_entry`,
  `hidden_while_picking`, `mode_label_settings`, `info_group`, `level_format`, `item_format`, `ability_format`, `nature_format`, `box_list_entry`;
  `TBoxListEntry`, `TBoxWallpaperEntry`. Then (fix-box) the touch paths (`back_button`, `mode_button`,
  `list_button`, `previous_button`, `next_button`, `header_button`, `touch_press`, `touch_drag`,
  `touch_release`), the sounds (`move_sound`, `choose_sound`, `cancel_sound`) and Emerald's release
  (`shrink_away`, `release_frames`, `release_end_scale`, `release_cry`, text `BOX_BYE_BYE`);
  `TBw2ZonesScreen.drag`, `drag_step`. Docs: `docs/user/pokebw2/POKEMON_STORAGE.md`,
  `docs/dev/pokebw2/CHALLENGE.md`; tests: `tests/pokebw2/box/test_box_screen.gd`,
  `tests/pokebw2/test_challenge.gd`.
- Pokédex record, level cap, Nuzlocke and randomizer (2026-12-06, for Kuronia's trailer):
  `TBw2Pokedex` (save section `pokebw2.pokedex`, which `TBw2PokedexSavePreview` now shows),
  `TBw2LevelCap` (`setlevelcap`, `clearlevelcap`, `getlevelcap`; Exp. Candies XS..XL), `TBw2Nuzlocke`,
  `TBw2ChallengeSection`, `TBw2Randomizer`, the battle's `TBw2BattleEvents`, `TPokemon.dead` and
  `TItemScript.found_item_filter`. Docs: `docs/dev/pokebw2/CHALLENGE.md`; test:
  `tests/pokebw2/test_challenge.gd`. Then the capture zones (`TBw2CaptureZones`,
  `TBw2MapProperties.capture_zone` and `capture_zone_areas`, the editor's
  "Capture zone" field and Capture zones tab (`TCaptureZonesPanel`, areas drawn on `TMapView`), `data/capture_zones.json`), the mark of the dead (`TPartyPlate.dead_mark`,
  `TSummaryHeader.dead_icon`, `art/start_menu/dead_mark.png`), the question after a wipe
  (`TBw2WildBattle.keep_rules_answer`), the rules screen's script `TBw2ChallengeScreen` /
  `TBw2ChallengeRow` and La Base de Sky's Exp. Candy icons (`tools/pokebw2/import_sky_item_icons.py`).
  The runtime has no step between New Game and the opening, so the rules screen is the project's
  `tessera/game/start` (set by Kuronia's template) and opens the opening itself.

- Menus' sounds, flags and the New Game modes (2026-12-06): `TGameScreen.music`, `TAudio.last_ui`,
  `TTitleScreen.press_sound`, `TTitleMenuScreen.warning_open_sound`, `warning_back_sound`,
  `stop_music`; `TStartMenuScreen.entry_flags`, `is_shown`, `is_entry_shown` and the choose sound on
  clicked rows, buttons and shortcut keys; `TBagScreen.cancel_sound` and its sounds by touch;
  `TBw2PokedexScreen.choose_sound`, `TBw2DexNavScreen.choose_sound`, `cancel_sound`;
  `TBw2Flags.MENU_FLAGS`; `TBw2ChallengeMode`, `TBw2ChallengeModeCard`, `TBw2ChallengeConfirm`, the
  rules screen's `modes`, `confirm`, touch buttons and sounds, `TBw2ChallengeRow.button`,
  `TBw2ChallengeTab.button` and `chosen`; `addons/tessera_pokebw2/audio/bgm/title.ogg`. Docs:
  `docs/dev/START_MENU.md`, `docs/dev/TITLE.md`, `docs/dev/pokebw2/CHALLENGE.md`,
  `docs/dev/FLAGS.md`, `docs/user/START_MENU.md`, `docs/user/TITLE.md`, `docs/user/FLAGS.md`; tests:
  `tests/ui/test_start_menu.gd`, `tests/ui/test_title_menu.gd`, `tests/ui/test_bag.gd`,
  `tests/pokebw2/test_challenge.gd`, `tests/pokebw2/test_pokedex_screen.gd`.

- Connection screen hub (2026-12-07): `TBw2LinkScreen`'s group Hub (`hub_page`, `lan_button`,
  `lan_page`, `internet_button`, `internet_page`, `join_button`, `hub_close_button`, `menu_frame`),
  `online_icons`, `offline_icons`, the selected button's hint, lists that scroll; its group Skins
  (`skins`, `skin_button`, `skin_picker`, `skin_list`, `skin_entry_scene`, `skin_var`) with
  `TBw2LinkSkin` and `TBw2LinkSkinEntry`; the field shortcut `TBw2LinkShortcut` (action
  `link_screen` on L, setting `tessera/link/shortcut_scene`); `TBw2LinkRow.hint`,
  `disabled_frame`, `set_enabled`; `tools/pokebw2/import_cgear_art.py`. Docs:
  `docs/dev/START_MENU.md`, `docs/user/MULTIPLAYER.md`; test: `tests/ui/test_link_screen.gd`.

## Removing Kuronia

1. Delete `addons/tessera_kuronia/` (its project template leaves the app with it).
2. In any game that used it, remove its `tessera/screens/*` and `tessera/effects/scene` lines and its two `kuronia.*.translation`
   entries that point here (the screens go back to their own copies or the module's), and point its
   `data/step_effects.json` back to `res://assets/emerald/step_effects/tall_grass.png`.
3. Check: `git grep -n tessera_kuronia` finds nothing.

## Field obstacles

`art/field/rock_smash_rock.png` and `strength_boulder.png` are the rock Rock Smash breaks and the boulder
Strength pushes in Kuronia's projects (the template sets `tessera/field/obstacle_sheets/<kind>` to them),
made by `tools/make_field_obstacles.py` from `Kuronia Resources/tilesets/last/rocks.png`: the cracked
small rock (column 1, row 5) and the whole small rock beside it (column 0, row 5), one 16 x 16 cell
each. The tree Cut cuts down is still the Pokémon template's (B2W2's): the tile sheets have no tree
that fits one cell; Kuronia's own is left for PixelMath.
