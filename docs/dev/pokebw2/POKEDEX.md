# Pokédex and DexNav

Kuronia's Pokédex is wired: the Kuronia template sets `tessera/screens/pokedex` to
`kuronia_pokedex_screen.tscn` (`app/module.gd`, `SCREENS`), so the pause menu's POKÉDEX row opens it
(the module registers no default Pokédex screen: a game without that setting has no row). It reads the
player's record (`TBw2Pokedex.shared()`). The DexNav is wired the same way (`tessera/screens/dexnav`
to `kuronia_dexnav_screen.tscn`): the pause menu's DEXNAV row opens it, and searching a species starts
a search on the map (`TBw2DexNavSearch`, below).

## What Black 2 / White 2 draws

From pokebw2's Pokédex graphics archive (`res/graphics/pokedex_gra`, `ARCID_POKEDEX_GRA`):

- **List** (`src/ov299/pokedex_list_main.c`, `PokedexListMain_LoadGraphics`): a red grid of 8x8 cells
  and a band of grey chevrons (touch screen: screen 064, characters 058, palette 049; top screen:
  065 and 071, characters 059, palette 051). Seven rows of 192x24 at x 64 (screens 068 caught,
  069 seen, 070 not seen; palette 049 bank 1): a dark plate slanted on the right, a yellow hexagon,
  a Poké Ball or an empty circle. The cursor's row takes bank 2 and 3 (it pulses).
- **Background motion** (`src/ov302/pokedex_common.c`, `PokedexCommon_ScrollBGs`; the detail pages'
  `PokedexDetailBackground_Update`): the background moves one pixel to the left every 4 frames
  (15 pixels a second).
- **Entry page** (`src/ov296/pokedex_info.c`; screens 032 and 041, characters 026, palette 009): a
  grey band with ruler ticks behind the Pokémon, a red hexagon, a white window for the name, a
  footprint box, tabs with yellow stripes, a dark band for the text.
- **"?" Pokémon** (`res/pokemon/none`): front and back used as the placeholder of a species without
  art. Its menu icon uses the shared icon palette 0 (`poke_icon.c`, `sPokeIconPalettes[0]`), a
  yellow disc with a pink "?"; Tessera's icon was drawn with PixelMath in the front sprite's colours
  instead (`art/bw2/pokemon/unknown/icon.png`).

`tools/pokebw2/import_pokedex_art.py` cuts these into `addons/tessera_pokebw2/art/bw2/pokedex/`
(the game's colours) and `addons/tessera_kuronia/art/pokedex/` (Kuronia's colours): `grid.png`,
`row_{caught,seen,unknown}[_selected].png`, `ball.png`, `tab.png`, `ruler.png`. With `--reference`
it also lays out the game's list and entry screens (without text) for comparison.

## Kuronia's mix

`addons/tessera_kuronia/screens/pokedex/` and `screens/dexnav/`: B2W2's pieces with the light look
of Kuronia's pause menu (white background, dark plates, blue accents), Kuronia's bars, tabs and fonts.

- `kuronia_dex_background.tscn`: the grid (white and pale blue) in a `Parallax2D` (`autoscroll`
  (-30, 30), from the top right to the bottom left) and B2W2's chevron band in another
  (`autoscroll` (-30, 0), to the left, y 262 to 332). B2W2 moves its background 15 pixels a
  second to the left; the owner asked for twice that and the diagonal. Speeds and textures are the
  nodes' properties, changed in the editor.
- Rows (`kuronia_dex_row.tscn`, 200x48, six in view with a separation of -4, running over the
  chevron band): a plate drawn with PixelMath for Kuronia's icons (`art/pokedex/row_plate.png`,
  `row_plate_selected.png`: B2W2's dark row with a 60x40 hexagon), the menu icon standing on the hexagon's bottom (in its colours for a
  caught species, a dark silhouette for one seen, `seen_icon_modulate`; none for one never seen; icons
  up to 40 pixels tall stay inside the row), the Poké Ball (`ball.png`, only when caught)
  over the plate's empty circle, then the number and the name. The top bar counts seen and caught
  against the National Pokédex's 1025 (`BW2_DEX_COUNT`: `{seen}`, `{caught}`, `{total}`).
- A seen species' icon is a flat pale silhouette in both lists (`seen_icon_material` on
  `kuronia_dex_row.tscn`, `screens/pokedex/kuronia_seen_silhouette.tres`, which reads on the dark
  plate); a caught one keeps its colours.
- Kuronia's menu icons are the owner's Sword / Shield icons (`art/pokemon/icons/`, one still frame
  of 72x56 each, 210 files for species up to 251, regional forms, Pikachu's caps, Gigantamax),
  copied and renamed by `tools/import_swsh_icons.py` without scaling. The rows (the Pokédex's and the DexNav's) and the HUD
  draw them through `art/pokemon/kuronia_sprite_provider.tres`: the pokebw2 provider with Kuronia's
  folder first in `icon_dirs`, so a species without one shows Black 2's two-frame icon, then the
  "?" icon. A still icon is told from a two-frame one by its shape (`icon_frames` 0) and drawn at its
  size standing on the middle of the picture's bottom edge.
- Entry: the light
  band with the ruler and the sprite, a hexagon with the number, the footprint box (hidden when the
  species has no footprint; the print at twice its size, the node's `scale`, nearest filter), the white window with name, category, Kuronia's 16x16
  type icons and names, height and weight, the dark text band (hidden for a species never seen, `known_part`).
- The entry spans x 236 to 620 (a 30 pixel gap from the rows) and the `Entry` group is moved 50
  pixels down, so it sits in the middle between the tabs and the footer; the chevron band shows
  under and around it.
- Buttons: A asks for the details (`details_action`, `details_requested(species_id)`; the details
  view with base stats and abilities is a later block and nothing listens yet), X plays the cry
  (`cry_action`, the game action `menu`), left and right change the filter, B closes. The footer
  says "A Detalles · X Grito · ◄► Filtro · B Volver".
- DexNav (`kuronia_dexnav_screen.tscn`, the owner's design: two levels, the background's chevron band
  hidden, `Background/Chevrons` `visible = false`):
  - the sections: one tab (`kuronia_dexnav_section.tscn`, `TBw2DexNavSection`: name and "seen /
    total") per kind of encounter the place's table has (grass, dark grass, shaking grass, water,
    rippling water; `section_keys`). There is no fishing section (the owner's choice): the water section
    holds Surf's and every rod's species, the rippling water one rippling Surf's and rippling
    fishing's (`TBw2DexNavSearch.kinds_of`). The tabs are in the place of
    the Pokédex's filters; the list shows the section's species and a window its counts. Left and right
    move, A enters, B closes. A cave's ground uses the grass slots; on a cave map
    (`TBw2MapProperties.environment()` is `CAVE`) that section is named "Cueva" (`cave_key`,
    `BW2_DEXNAV_CAVE`).
  - inside: the list (`kuronia_dexnav_row.tscn`, the Pokédex's row) and the selected species' search
    level, chain, chances and the Search button. Up and down move, A searches a seen species, B goes
    back to the sections. Each section keeps its own cursor while the screen is open. A species never
    seen shows the smaller "?" panel, moved 56 pixels down to the middle (`unknown_offset`).
  The search panel on the map (`kuronia_dexnav_hud.tscn`, 300 pixels wide) is a slim dark bar at
  the top right (icon, name, chain in a hexagon) with a second line under it: the search level on
  the left, the hint on the right. A species not caught yet shows as a silhouette
  (`unknown_icon_material`) named "???"; a caught one in its colours with its name (`hud_scene` of
  the screen; it lives on the map overlay layer 52, under the game screens).

Sounds (UI bus, Kuronia sets the Options screen's `select1`, `decide1`, `cancel1`): the Pokédex
plays `move_sound` when the cursor or the filter moves (keys, a row or a tab touched),
`choose_sound` on A (the details) and `close_sound` on closing; the DexNav `move_sound` when the
section or the cursor moves, `choose_sound` when a section is entered or a search starts,
`cancel_sound` when B leaves a section, `close_sound` on closing. A search closes every menu, so the
last sound heard is the pause menu's closing one.

## The search on the map (`TBw2DexNavSearch`)

Omega Ruby / Alpha Sapphire's DexNav search, simplified (B2W2 and La Base de Sky have none). Choosing
a seen species closes every screen and calls `TBw2DexNavSearch.begin(map, species, kind, hud_scene)`:

- The Pokémon is made from the section's slots with that species (a level of one of them; gender,
  nature, shininess and held item as a random encounter there), then gets the DexNav's chances
  (`TBw2DexNav.chances`, `apply_chances`): the hidden ability, one egg move (its own or its first
  stage's, in place of its first move) and that many perfect IVs (stats chosen at random).
- It hides 4 to 6 cells from the player (`MIN_DISTANCE`, `MAX_DISTANCE`, Chebyshev), at most 4 rows
  up or down so it is in view (`MAX_ROWS`), on a free cell of the section's ground (`fits_kind`):
  tall grass, dark grass, a cave's encounter floor, water. On water, when the player is not surfing,
  only water next to the shore (`cells_for`).
- The Pokémon is not shown (the owner's choice). A `TBw2DexNavMarker` marks its cell: on land the
  cell's step effect (the tall grass one in Kuronia, `TStepEffects`) loops shaking side to side in
  bursts (`BURST_MS`, `REST_MS`), or drawn leaves when the ground has no step effect; on water the
  cell's step effect (Kuronia's ripple) loops and three bubbles rise, drawn (no bubble art exists:
  B2W2's phenomena are 3D models in `res/field/effects/encount_effect_model`).
- Sneaking: walking is careful enough. Going faster than walking (`is_hurrying`: running, and the
  faster speeds a bike would use; Tessera has no bike yet) within `CLOSE_DISTANCE` (3) cells scares it:
  it is gone in a puff (`TBw2WildPuff`) and the chain breaks. The HUD's hint is "¡Está cerca! Camina
  despacio." within 3 cells, else "Buscando…".
- Stepping into its cell (`TWorld.cell_entered`), or walking against it from the shore (`bumped`),
  starts its wild battle (`TBw2Encounters.play`, the cell's transition). When the battle is over,
  whatever its end, `TBw2DexNav.record_battle`: the species' search level +1 and the chain +1.
- No random encounters happen while a search goes on (`TBw2Encounters.on_motion_ended`). Visible
  wild Pokémon (`TBw2WildOverworld`, Visible and Mixed modes) still come out.
- The search ends (`ended`): `BATTLED`; `FLED`; `LOST` (the player `LOSE_DISTANCE` (13) cells away or
  `LIFE_TICKS` (two minutes) gone by; the chain breaks); `CANCELLED` (another search, the map left).
  The HUD goes with it. Searching a species other than the chain's breaks the chain first.

Not reproduced from ORAS: the sneaking by tilting the pad, the Pokémon's head showing out of the grass
when close, the timer, the shiny odds by chain, the extra chances at chain 5 and 10 (TBw2DexNav's own
tables).

Footprints: pokebw2 draws them with palette index 4 (401 species) or 1 (99), both black;
`import_species_extras.py` took index 4 only, which left 5 of the template's prints empty
(Poochyena, Nincada, Slakoth, Taillow, Wurmple). Snivy's is three pixels wide in the game's data.

Pictures: TesseraTestKit `trailer/dex/dex_shots.gd`, `dex_wired.gd` (the Pokédex from the pause menu)
and `dexnav_levels.gd` (in the test game); the search driven, in a project made from the Kuronia
template, the player walking through the game's own controller: `dexnav_search.gd` (`grass`, `water`,
`flee`); for the owner to play: `dexnav_play.gd` (`grass`, `water`). Tests: `tests/pokebw2/test_pokedex_screen.gd` (screens) and
`tests/pokebw2/test_dexnav_search.gd` (the search, seeded). Entry texts:
`templates/pokebw2/data/pokedex/entries.json` (`tools/pokebw2/import_species_extras.py --dex-only`):
Unova's species have pokebw2's English entry and NoomEngine's Spanish one.
