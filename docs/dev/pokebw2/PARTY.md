# Party, party menu and summary

The Pokémon the player carries, how they are saved, and the two screens that show them. Code:
`addons/tessera_pokebw2/party/` (data, save, shared parts), `addons/tessera_pokebw2/screens/party/`,
`addons/tessera_pokebw2/screens/summary/`. Art: `addons/tessera_pokebw2/art/bw2/ui/party/`,
`ui/summary/`, `ui/common/status/`. Tests: `tests/pokebw2/party/`. Guide for game makers:
`docs/user/pokebw2/PARTY.md`.

Ported from NoomEngine (`docs/EQUIPO.md`, `docs/FICHA_POKEMON.md`, `PartyPokemon`, `PartyScreen`,
`SummaryScreen`), in English, typed, without `@tool`, on the game shell (`docs/dev/GAME_SHELL.md`).

## Data

| Class | File | Role |
|---|---|---|
| `TPokemon` | `party/t_pokemon.gd` | One Pokémon (`RefCounted`). |
| `TParty` | `party/t_party.gd` | Up to six, in order. `TParty.current()` is the game's. |
| `TPartySection` | `party/t_party_section.gd` | The save section `pokebw2.party`. |
| `TPokemonGrowth` | `party/t_pokemon_growth.gd` | The six experience curves and each species' curve. |
| `TPokemonText` | `party/t_pokemon_text.gd` | Translated names (move: `move_name`, `move_label`, from `i18n/moves.csv`; nature, stat, type, category), characteristic, Judge, dates, B2W2 descriptions. |
| `TPartyItems` | `party/t_party_items.gd` | How the party menu reaches the bag. |

### `TPokemon`

Fields: `species` (Showdown name with its form: "Rotom-Wash"), `nickname`, `level`, `experience`,
`nature`, `ability` (id), `item` (id, "" none), `moves` / `move_pp` / `pp_ups` (up to four),
`ivs` / `evs` (`Dictionary[String, int]` by `hp, atk, def, spa, spd, spe`), `gender` ("M", "F",
"N"), `shiny`, `hp`, `status` ("", `brn`, `par`, `slp`, `frz`, `psn`, `tox`), `friendship`, `egg`,
`ot_name`, `ot_id`, `ot_gender`, `met_location`, `met_level`, `met_date` ("YYYY-MM-DD"),
`egg_location`, `egg_date`, `ball` (item id), `markings` (bits: circle, triangle, square, heart,
star, diamond), `pokerus` (strain in the high nibble, days left in the low one, as B2W2),
`personality`, `tera_type`, `dynamax_level`, `gigantamax`.

- Dex: `dex_species()`, `species_id()`, `species_name()`, `base_species()`, `form()`,
  `dex_number()`, `types()`, `base_stats()`, `ability_name()`, `item_name()`, `move_name(i)`.
  Everything comes from `BattleDex` (`addons/tessera_pokebw2/battle/showdown/data/`).
- Stats: `stat(id)`, `stats()`, `max_hp()`, static `compute_stat(stat, base, iv, ev, level,
  nature)`. HP is `(2·base + iv + ev/4)·level/100 + level + 10` (1 for a base HP of 1), the rest
  `(2·base + iv + ev/4)·level/100 + 5`, then ×1.1 or ×0.9 by nature, all floored. They are the
  simulator's numbers: `test_party_battle` checks the maximum HP against a real battle.
- Moves: `move_max_pp(i)` (base + base·ups/5), `restore_pp()`, `learn_move(id, replace)`,
  `swap_moves(a, b)`, `knows_move(id)`. `heal()` restores HP, status and PP.
- Experience: `growth_curve()`, `experience_at(level)`, `experience_to_next()`,
  `experience_progress()`, `set_level(n)` (keeps the damage taken), `add_experience(n)` (returns
  the levels gained).
- Other: `is_fainted()`, `is_able()`, `status_key()` (`fnt`, the status, `pkrs` or ""),
  `has_pokerus()`, `is_pokerus_cured()`, `has_marking(i)` / `set_marking(i, on)`,
  `characteristic()` (stat of the highest IV starting at `personality % 6`, and that IV mod 5).
- `TPokemon.create(species, level, rng)`: as a wild one (last four level-up moves of the newest
  generation with data, random nature, regular ability, gender by the species' ratio, random IVs).
- `to_dict()` / `from_dict(data)`: the save shape, plain data. IVs and EVs are arrays of six in
  `STATS` order (dictionaries by stat name are read too). `from_dict` keeps the defaults for
  missing or wrongly typed keys, clamps what is out of range and returns null without a species.

### Showdown packed team

`to_packed()` writes one entry and `from_packed(entry)` reads one:
`NICKNAME|SPECIES|ITEM|ABILITY|MOVES|NATURE|EVS|GENDER|IVS|SHINY|LEVEL|HAPPINESS,HPTYPE,POKEBALL,GIGANTAMAX,DYNAMAXLEVEL,TERATYPE`
(species empty when the name is the species, EVs empty for 0, IVs empty for 31, level empty for
100, happiness empty for 255, the ability may be a slot `0` / `1` / `H`). `TParty.to_packed()`
joins the entries with `]` and `TParty.from_packed(team)` reads a team; that string is what
`TBattleSetup.teams` takes. Eggs are left out (`battle_indices()` tells which members went, in
order; `to_packed(true)` leaves the fainted out too).

The packed format has no current HP, status or PP, so a battle starts every Pokémon healthy
(see Not done). What a battle changes comes back with
`TParty.apply_battle_request(request, indices)`: call it with the player's requests (at least the
last one). It sets HP and status of every member and the PP of the active ones (a request lists
moves only for the active Pokémon; the simulator counts PP with three PP Ups, so the PP *spent* is
what is written). Members are matched to the request by name, species, level, gender, shiny and
moves, so two identical Pokémon are told apart only by their order.

### `TParty`

`members`, signal `changed`; `size()`, `is_empty()`, `is_full()`, `at(i)`, `index_of(p)`,
`add(p)`, `remove(i)`, `swap(a, b)`, `move(from, to)`, `clear()`, `first_able()`, `able_count()`,
`heal_all()`, `to_data()` / static `from_data(list)`, `summary()`, static `from_list(list)`.
`MAX_SIZE` is 6.

## Save

`TPartySection` (`id` `pokebw2.party`, `version` 2), registered by `TPartySection.shared()`, which
`TParty.current()` and the boot script call.

- `write()`: `{"members": [TPokemon.to_dict(), ...]}`. `read()` fills the same `TParty` object (a
  new game or a load never replaces it, so references stay valid) and accepts missing keys.
- `summary()`: `{"members": [{"species": base species id, "form", "shiny", "level", "female",
  "egg"}, ...]}`, what a Continue screen needs (under 600 bytes for six).
- `migrate()`: version 1 is NoomEngine's shape (`party` instead of `members`, `happiness`,
  `poke_ball`, IVs and EVs by name). No Tessera build ever wrote version 1; it is there so the
  migration path is exercised.

## Boot

`party/tessera_boot.gd` registers the section, the screens `party` and `summary`, the start menu
entry (`party`, order 20, `PARTY_MENU_TITLE`), the save preview (`pokebw2.party`, order 10) and
the game actions `page_previous` (L) and `page_next` (R).

## Shared parts (`party/ui/`)

- `TPokemonPicture` (`pokemon_picture.tscn` 32×32, `pokemon_picture_large.tscn` 64×64,
  `screens/summary/summary_picture.tscn`): `kind` is `ICON`, `FRONT` or `BACK`. The icon's two
  frames alternate every `icon_frame_ticks`; an icon file that is not twice as wide as tall is a
  still icon of any size (`TBattleSpriteProvider.icon_frames`: 0 by shape, 1 always still, 2 always
  two frames), drawn at its own size standing on the middle of the picture's bottom edge; the sprites are `TAnimatedSpeciesSprite` with their
  shadow, standing on the `Feet` node. Art comes from `provider` (the battle's
  `sprite_provider.tres`). `show_pokemon(p)`, `show_species(name, shiny, female)`, `clear()`,
  signal `pressed` when `clickable`. `pixel_scale` is 1 inside a part drawn at 2x.
- `TPartySavePreview` (`party_save_preview.tscn`): `show_save(slot_info)` adds one picture per
  member of the party summary. With `slot_pictures` (pictures placed by hand in a scene, one per
  party place, as Kuronia's save screen has six on Poké Ball slots) it shows the members on them in
  order and clears the rest instead of adding pictures. The pictures' scene decides the provider:
  `party_save_preview.tscn` uses the battle's `sprite_provider.tres`, so a game with its own icons
  (Kuronia) gives the screen its own preview scene or slots.
- `TPokemonBadge` (`type_badge.tscn`, `category_badge.tscn`): a texture by key from a
  `TPartyTextureSet`, or a coloured box with the name for a key without art (Fairy, Stellar).
- `TPartyTextureSet` (`type_icons.tres`, `category_icons.tres`, `ball_icons.tres`,
  `status_icons.tres`, `marking_icons.tres`): key to texture.
- `party_theme.tres`: Power Clear at 13. Text is drawn at the device's pixel size: inside the 2x
  stage labels have scale 0.5 and font size 26 (18 for Power Green Small), with a 2-pixel shadow.

## Party menu (`screens/party/`)

`TPartyScreen` (`party_screen.tscn`, screen id `party`). The scene has a `Stage` of 320×180 drawn
at 2x; `plate_slots` are six nodes where `plate_scene` is added.
`move_sound`, `choose_sound`, `cancel_sound` and `switch_sound` play on the UI bus for the cursor,
a choice, a cancelled menu or switch and two Pokémon switching places; the B2W2 scene leaves them
empty.
`hover_moves_cursor` (off in the B2W2 scene) moves the cursor to the plate under the pointer.
`vertical_step` (2, the two columns) is how far up and down move the cursor: 1 for a single column of
plates (Kuronia's bag cards). A plate can show its gender as a picture (`TPartyPlate.gender_icon`,
`male_texture`, `female_texture`) for a font without the symbols, and its selected look as a node of
the scene (`selected_frame`, shown while SELECTED or MARKED_SELECTED) instead of a texture per state.
The signal `cursor_shown(pokemon)` follows the cursor; `leave_player` plays `leave_animation` before
the screen closes on cancel and the screen waits for it.
The optional `cursor_picture` (a `TPokemonPicture`) shows the Pokémon under the cursor, its front
sprite in Kuronia's party screen; B2W2's list has none.
A plate (`TPartyPlate`) shows its optional `shiny_mark` node on a shiny Pokémon; B2W2 has no such
mark, so `party_plate.tscn` leaves it empty and Kuronia's pause menu plate sets it.

- `args`: `mode` ("field" or "choose"), `party`, `cursor`, `can_cancel`, `prompt`, `on_choose`
  (`func(screen, index) -> bool`, awaited with the screen open and taking no input; true keeps it
  open to pick again: a medicine used on one Pokémon after another), `filter`
  (`func(pokemon, index) -> bool`), `validate` (`func(pokemon, index) -> String`: a translation key
  with the reason, or ""), `menu_entries` (`func(index, entries)` appends `{"id", "text",
  "action"}` before Cancel). Choose mode closes with the index (`int`), or null when cancelled.
- States: `CHOOSING`, `MENU`, `ITEM_MENU`, `SWITCH_TARGET`, `SWITCHING`. Directions move the
  cursor (up and down by row, left and right by column, wrapping, skipping empty slots; a held
  direction repeats), Interact opens the menu (or chooses), Cancel goes back or closes, Menu
  closes every screen (field mode). A click on a plate is the cursor plus Interact.
- Menu: Summary (opens `summary` with the party and the index; coming back, the cursor is on the
  Pokémon last seen), Switch (marks the plate; Interact on another slides both out, swaps them in
  the party, slides them back; signal `switched(a, b)`), Item (Give, Take), Cancel.
- Items go through `TPartyItems`: Give opens the screen `bag` with `{"mode": "give", "pokemon":
  index}` and takes its result (an item id or `{"item": id}`); Take calls `TPartyItems.store`
  (`func(item_id) -> bool`). Without a bag both say so. Signals `item_given`, `item_taken`.
- `TPartyPlate` (`party_plate.tscn`, 126×46): states `NORMAL`, `SELECTED`, `MARKED`,
  `MARKED_SELECTED`; backgrounds from a `TPartyPlateSkin` (`plate_skin.tres`,
  `plate_skin_leader.tres` for the first). Level or, with a status or fainted, the status icon;
  the icon hops while selected, animates faster with more HP, holds still when fainted and blinks
  with a status (NoomEngine's timings).
  `bob_height` (0 in B2W2) moves every picture up and down in time with its icon frames, for still
  icons, as pokeemerald bounces the selected icon (`SpriteCB_BouncePartyMonIcon`, -3 and +1);
  `status_blink` off keeps a picture with a status shown. Kuronia's pause menu plate bobs 2 pixels
  and does not blink.
- `TPartyMenu` / `TPartyMenuButton` (`party_menu.tscn`, `party_menu_button.tscn`): the column of
  entries; the active one pulses.

## Summary (`screens/summary/`)

`TSummaryScreen` (`summary_screen.tscn`, screen id `summary`). `args`: `party` or `pokemon`
(`Array[TPokemon]`), `index`, `page`. Closes with the index last shown.

- Always visible: the title bar, the name plate (`TSummaryHeader`: ball, name, gender, level,
  status or PKRS, cured Pokérus face, shiny star), the sprite with its shadow, the markings
  (`TSummaryMarkings`), the held item, and the bottom bar: one tab per page, the enter and extra
  buttons, the arrows to change Pokémon, X (close everything) and back.
- Pages (`pages`, each a scene whose root is a `TSummaryPage`):
  1. `summary_page_status.tscn`: Dex No., Name, Type, OT, ID No., Exp. Points, To Next Lv., the
     EXP bar, and the trainer memo (nature, date and place met, met level, characteristic; for a
     hatched Pokémon the egg's date and place and the hatching, without the level).
  2. `summary_page_stats.tscn`: HP with its bar, the five stats (the nature's raised and lowered
     ones tinted), the ability with its description, the four move plates.
  3. `summary_page_moves.tscn`: the move plates and, for the selected one, category, power,
     accuracy and description.
  4. `summary_page_training.tscn`: IVs with the Judge's rating, EVs or stats on a radar chart,
     and the Tera type.
- Overview: left and right (or L and R, or a tab) change page; up and down (or the arrows) change
  Pokémon, skipping eggs; Interact enters the page (`TSummaryPage.can_enter()`), or the markings
  when the page has nothing to enter; Menu (X) is the page's own action; Cancel closes. Inside a
  page the actions go to `page_action`; Cancel comes back.
- Moves (`TSummaryPageMoves`): up and down pick, Menu marks one and Menu or Interact on another
  swaps them (`TPokemon.swap_moves`), Interact or a click on a plate of the stats page opens the
  details page on that move.
- A page fills every node in its `parts` that has `show_pokemon(pokemon)`: `TSummaryRow` (a name
  and one `Field`), `TSummaryMemoLine` (a sentence with a value), `TSummaryStat`, `TSummaryBar`
  (HP or experience), `TSummaryTypes`, `TPokemonPicture`. Pages and the screen emit
  `action_done(id, data)`: `markings_changed`, `move_selected`, `move_chosen`, `moves_swapped`,
  `stats_view`.

## Ported and different from NoomEngine

| NoomEngine | Here |
|---|---|
| `PartyPokemon` (Resource) | `TPokemon` (RefCounted, plain save data); `happiness` is `friendship`, `poke_ball` is `ball`; `-1` HP meaning full is gone |
| `PlayerData.party` | `TParty` with its own save section |
| `to_showdown_set()` (export text) | `to_packed()` / `from_packed()` (packed team, both ways) |
| B2W2 party plates, 128×48, pulsing border | Black / White plates from the user's sheet, 126×46, no pulse; the right column 8 pixels lower |
| Bar with message, back and close buttons | White message box and a CANCEL button, as the user's reference; Menu (X) closes everything |
| Party modes CAMPO, ELEGIR, COMBATE | `field` and `choose`; a battle uses `choose` with `validate` and `can_cancel` |
| Fades and sounds | Not ported |
| Summary at 640×360, 1 pixel per pixel, white code-drawn panels, 4 pages (Info, Stats, Moves, Origin) | Drawn at 2x with B2W2's panel pieces, after the user's reference: Status (rows and memo), Stats (stats, ability, moves), Moves (details), Training (IVs, EVs, chart, Tera type) |
| Header on every page, party column, paginator dots | One name plate at the right, tabs in the bottom bar |
| Markings edited on the Info page | Markings are always on screen; Interact edits them on pages with nothing to enter |
| Dynamax level, Gigantamax factor, contest, ribbons | Stored (`dynamax_level`, `gigantamax`) but not shown; ribbons and contest not ported |
| Forget-a-move mode, cry on Select | Not ported |
| Item icon | Item name only (item icons belong to the bag) |
| `categorias/physical.png` held the status icon (the three were rotated) | Category icons come from the user's sheet, named by what they show |

## Not done

- A plain `TBattleSetup` from `to_packed()` still starts every Pokémon healthy; wild battles
  (`TBw2WildSetup`, `docs/dev/pokebw2/WILD_BATTLE.md`) start with the current HP, status and PP.
- Sounds, fades, the forget-a-move mode, ribbons, the Pokérus spreading or ending.
- B2W2 descriptions exist only in English (`ui/summary/texts_en.json`); `texts_<language>.json`
  next to it is picked up when present.
- `.json` files (`party/data/growth_rates.json`, `texts_en.json`) are read with `FileAccess`:
  export presets must include `*.json`.

## Tests

`tests/run.sh test_party_data test_party_screens test_party_battle`.

- `test_party_data`: stats against known values, growth curves, creation, moves, packed entries
  both ways, party operations, battle write-back from a request, the save section (write, read,
  wrong data, migrate, summary), a save file round trip, texts in English and Spanish.
- `test_party_screens`: boot registrations, the picture component, both screens driven with pad
  actions and with clicks and buttons, items, choose mode, the save preview.
- `test_party_battle`: a party starts a battle on the real simulator and gets HP and PP back.
- Captures: `godot --path . --resolution 1280x720 -s
  res://tests/pokebw2/party/scene_lib/capture_party_screens.gd -- <folder> [es]` saves one PNG per
  state of both screens. It needs a display; on a locked session a virtual one works
  (`kwin_wayland --virtual --socket <name>` and `WAYLAND_DISPLAY=<name> godot --display-driver
  wayland ...`).
