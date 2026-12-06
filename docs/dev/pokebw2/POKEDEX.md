# Pokédex and DexNav

Kuronia's Pokédex is wired: the Kuronia template sets `tessera/screens/pokedex` to
`kuronia_pokedex_screen.tscn` (`app/module.gd`, `SCREENS`), so the pause menu's POKÉDEX row opens it
(the module registers no default Pokédex screen: a game without that setting has no row). It reads the
player's record (`TBw2Pokedex.shared()`). The DexNav screen is in its design stage, not registered: the
pause menu's DEXNAV row stays hidden (UI.md: wired once the design is accepted).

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
    rippling water, fishing, rippling fishing, the rods of other games; `section_keys`), in the place of
    the Pokédex's filters; the list shows the section's species and a window its counts. Left and right
    move, A enters, B closes. A cave's ground uses the grass slots, so it shows as "Hierba".
  - inside: the list (`kuronia_dexnav_row.tscn`, the Pokédex's row with `seen_icon_material`: a seen
    species as a flat pale silhouette, `screens/pokedex/kuronia_seen_silhouette.tres`, which reads on
    the dark plate) and the selected species' search level, chain, chances and the Search button. Up
    and down move, A searches a seen species, B goes back to the sections.
  The search panel on the map (`kuronia_dexnav_hud.tscn`) is a slim
  dark bar at the top right (icon, name, search level, chain in a hexagon) with the hint under it.

Footprints: pokebw2 draws them with palette index 4 (401 species) or 1 (99), both black;
`import_species_extras.py` took index 4 only, which left 5 of the template's prints empty
(Poochyena, Nincada, Slakoth, Taillow, Wurmple). Snivy's is three pixels wide in the game's data.

Pictures: TesseraTestKit `trailer/dex/dex_shots.gd`, `dex_wired.gd` (the Pokédex from the pause menu)
and `dexnav_levels.gd` (in the test game). Tests: `tests/pokebw2/test_pokedex_screen.gd`. Entry texts:
`templates/pokebw2/data/pokedex/entries.json` (`tools/pokebw2/import_species_extras.py --dex-only`):
Unova's species have pokebw2's English entry and NoomEngine's Spanish one.
