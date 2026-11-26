# The party menu and the summary

Pokémon projects come with two screens for the player's Pokémon: the party menu (the entry
**Pokémon** of the in-game menu) and the summary of one Pokémon. Both are ordinary scenes: you
change how they look by editing them in the editor, without touching code.

| Screen | Scene |
|---|---|
| Party menu | `addons/tessera_pokebw2/screens/party/party_screen.tscn` |
| Summary | `addons/tessera_pokebw2/screens/summary/summary_screen.tscn` |

## How the player uses them

- Party menu: the directions move between the six plates, **A** opens the menu of a Pokémon
  (Summary, Switch, Item, Cancel), **B** goes back, **X** closes every menu. Everything can also
  be clicked or tapped.
- Summary: left and right (or **L** and **R**, or the tabs at the bottom) change page; up and down
  (or the arrows) change Pokémon; **A** enters the moves or the markings; **X** reorders moves or
  switches between IVs, EVs and stats; **B** goes back.

## Restyling a screen

Open the scene and move, resize, recolor, replace or delete nodes. The scripts only know the
nodes listed in the inspector of the root node (and of each part), so:

- A node that is not listed there is decoration: do anything with it.
- A listed node can be moved or restyled freely. If you delete it, clear its entry in the
  inspector; that piece of information is then simply not shown.
- To keep the original, duplicate the scene and point the game at your copy in
  **Project Settings**: `tessera/screens/party` or `tessera/screens/summary` with the path of
  your scene.

Everything inside the node `Stage` is drawn at twice its size (the art is Nintendo DS sized), so
positions there are in DS pixels: the screen is 320×180 of them. Text keeps its sharpness because
the labels are half scale with a double font size; copy an existing label when you add one.

### Repeated parts

Parts that appear several times are their own small scenes; edit one and all change:

| Part | Scene |
|---|---|
| A party plate | `screens/party/party_plate.tscn` |
| A party menu entry | `screens/party/party_menu_button.tscn` |
| A row of the summary (name and value) | `screens/summary/summary_row.tscn`, `summary_row_dark.tscn`, `summary_row_plain.tscn` |
| A stat | `screens/summary/summary_stat.tscn`, `summary_stat_plain.tscn` |
| A move plate | `screens/summary/summary_move_slot.tscn` |
| A page tab | `screens/summary/summary_page_dot.tscn` |
| A type or category badge | `party/ui/type_badge.tscn`, `party/ui/category_badge.tscn` |

The screen says which scene it uses for each (for example **Plate Scene** on the party screen),
so you can also make your own and select it there.

### Plate backgrounds, badges and icons

- Plate backgrounds are in `screens/party/plate_skin.tres` and `plate_skin_leader.tres` (the
  first Pokémon's): one image per state (normal, selected, fainted, switching, empty).
- Type badges, category icons, Poké Balls, status badges and markings are lists of images in
  `party/ui/*_icons.tres`. Replace an image, or add one for a new key (a new type, a new ball).
  A type without an image shows a coloured box with its name.

## Icon or front sprite

The picture of a Pokémon is one component, `party/ui/pokemon_picture.tscn`. Select it where it is
used (for example `Content/Picture` inside the party plate) and change **Kind**:

- `Icon`: the small menu icon, two frames.
- `Front`: the animated battle sprite seen from the front.
- `Back`: the battle sprite seen from the back.

The sprite stands on the node `Feet` of the picture, so give the picture room and move `Feet` to
where the Pokémon should stand. The summary uses `screens/summary/summary_picture.tscn`, the same
component already set to `Front`; set it to `Icon` for a lighter summary. Turn **Animated** off for
a still picture.

## Choosing which fields show

- Every row of the summary has a **Field** (species, dex number, ability, nature, item, experience,
  original trainer, where it was met, friendship, ball, Tera type...) and a **Name Key** (the
  translation key of its label). Change the field of a row, duplicate a row to show one more, or
  delete one. A new row must be added to **Parts** of its page, or of the screen for the rows
  outside the pages; that list is what gets filled with the Pokémon.
- The memo is made of lines with a **Field** and a **Sentence Key**: a translated sentence with
  `{value}` where the value goes.
- **Hide When Empty** hides a row or a line for Pokémon without that data (the egg lines).
- Pages are scenes too. **Pages** on the summary screen lists them in order: remove one, reorder
  them, or add your own (a scene whose root has the script `t_summary_page.gd` and its parts
  listed in **Parts**).

## Texts

Every text is a translation key in `addons/tessera_pokebw2/i18n/pokebw2.csv` (`PARTY_...`,
`SUMMARY_...`, `POKEMON_...`). Species, move, ability and item names are the English ones of the
battle data. Move and ability descriptions come from
`assets/bw2/ui/summary/texts_en.json`; a `texts_es.json` with the same keys is used in Spanish.

## From your own scripts

```gdscript
var party: TParty = TParty.current()
party.add(TPokemon.create("Pikachu", 5))

var chooser: TGameScreen = TGameScreens.open(get_tree(), &"party", {"mode": "choose"})
var index: Variant = await chooser.closed

TGameScreens.open(get_tree(), &"summary", {"party": party, "index": 0})
```

`index` is the position chosen, or `null` when the player cancelled.
