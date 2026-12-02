# Creatures: a project's own species data

A project changes species, or makes species of its own (fakemon), with one JSON file per species in
`res://data/species/<id>.json` (`TSpeciesOverrides`, `addons/tessera_pokebw2/species/`). The file
holds only what the project changes; the species keeps the rest from the addon's data (Showdown's
`dex_data/species/*.tres` and B2W2's tables). Updating the addon does not touch these files. The
editor's Creatures module writes them.

## Fields

| Field | What |
|---|---|
| `new`, `name`, `num` | A species of the project's own: built from the file alone, with its name and Pokédex number |
| `types` | Type names (`["Fire", "Flying"]`) |
| `base_stats` | `hp`, `atk`, `def`, `spa`, `spd`, `spe`; the ones not given are kept |
| `abilities` | `{"0": id, "1": id, "H": id}` (ability ids), replacing the species' own |
| `height_m`, `weight_kg`, `color`, `gender`, `gender_ratio`, `egg_groups` | As the Dex (`gender` "M", "F" or "N" for one gender only) |
| `prevo`, `evos`, `evo_type`, `evo_level`, `evo_item`, `evo_move`, `evo_condition` | Evolution, as the Dex: the evolved species holds how it evolves (`TBw2Evolution` reads them) |
| `learnset` | `{"levelup": [[level, move], ...], "tm": [...], "egg": [...], "tutor": [...]}`, replacing the whole learnset (written as generation 9 entries, the ones `TPokemon.level_up_moves` reads first) |
| `evo_region` | On an evolved species: the region whose maps that evolution happens on (the Dex's `evoRegion`: "Alola", "Galar", "Hisui", "Paldea"; "" for any region) |
| `required_item` | On a Mega form: the stone it Mega Evolves with (the item's name) |
| `fusions` | On a base species: its fusions, `[{partner, item, result, moves}]`, replacing Tessera's (`TBw2Fusion`, `addons/tessera_pokebw2/species/fusions.json`) |
| `catch_rate`, `base_exp`, `ev_yield` | B2W2's personal data the Dex lacks (`TBw2SpeciesData`) |
| `growth` | Its experience curve (`TPokemonGrowth`: medium, fast, slow, parabolic, erratic, fluctuating) |

## Where it is applied

- `BattleDex._load_entry`: a species is loaded from its `.tres` and `TSpeciesOverrides.resolve`
  lays the file over a copy (or builds a new species); `get_all_ids("species")` adds the project's
  new ones. A form that gets stats, types or abilities of its own stops taking its base species'.
- The battle simulator (`PSDexBridge.index_entry`) skips its precompiled index for a species the
  project changes or makes, so it reads the `.tres` with the project's data.
- `TBw2SpeciesData.catch_rate`, `base_exp`, `ev_yield` and `TPokemonGrowth.curve_of` read the
  project's values first.
- `BattleDex.forget()` forgets the files read (`TSpeciesOverrides.forget`).

## The editor's Creatures module

A module of the editor's rail (`app/modules/pokebw2/module.gd`, `CREATURES_AREA`): the species list
and the chosen species' sheet (`TCreaturesPanel`). The sheet's header and its page tabs stay at the
top; the pages are Battle, Moves, Evolution, Mega, Fusion, Pokédex, On the map and Graphics.

- Left, every species of Tessera's index (`TSpeciesArt.species_index`), searched by name or
  number, with its menu icon; one the project changes is marked with a dot.
- Forms: the list shows each species once; the header's Form picker (when it has more than one,
  from `TSpeciesArt.species_index`: regional forms such as Zoroark of Hisui, Megas, Gigantamax,
  Primal, battle forms, forms changed out of battle, gender and cosmetic forms, and the project's own
  forms of Tessera's species such as Kyurem-Mega) shows the chosen form on every page; the list keeps
  the species selected, and a change is written to the form's own file (`zoroarkhisui.json`). A form
  only in battle (`TSpeciesFiles.is_battle_only`: Mega, Primal, Gigantamax, `battleOnly`) has no Moves
  page of its own: it keeps the moves it had, and the page opens its species. A form with no list of
  its own (Arceus' types) shows its species' moves with a note; changing them gives it its own list.
  Counted in the Dex (2026-12-01): 91 Megas, 88 other forms, 87 cosmetic, 77 changed out of battle,
  61 regional, 32 Gigantamax, 4 by gender, 2 Primal.
- Missing sprites (the image button beside New species, `TSpriteReport`): every species and form
  with, each on its own, its front, back, menu icon and overworld (walking), normal and shiny: its
  own file (the project's or Tessera's), inherited (the game shows another variant or, for a form,
  the species': `TSpeciesArt.has`, the lookup of `current` by file names only) or missing. Filters:
  missing anything, all, missing one kind; inherited counted as missing or not; a search; and how
  many lack each kind. A row opens that form's Graphics page. Looking at the 1467 species and forms
  takes about 2.3 s on the desktop (each time the report opens, or Look again). On a new project
  (2026-12-01) about 1391 lack a front sprite and 1439 an icon: the template ships the icons,
  overworld sprites and cries of four test species only (`757fdd6c`) and the battle sprites of about
  fifty.
- The sheet: a header (icon, number, name, whether the project changes it, Restore original), then
  Types, Abilities (first, second, hidden), Base stats (bars, the total, Tessera's value beside a
  changed stat), Training (catch rate, base experience, growth, EVs given) and Body and breeding
  (gender or ratio, height, weight, egg groups).
- Moves page: by level (level and move, shown sorted by level), TMs, egg moves and tutor moves
  (add, remove). Tessera's learnset is shown as the game reads it: of each kind, the newest
  generation that has it (`TSpeciesFiles.learnset_lists`, the rule of `TPokemon.level_up_moves`).
  The first change writes the whole learnset to the project, as `learnset` replaces it whole.
- Evolution page: what it evolves from (with a button to open it) and each species it evolves
  into, with how (at a level, high friendship, levelling up holding an item or knowing a move,
  using an item, trade, other) and when (any time, by day, at night, or the Dex's own text kept).
  How a species evolves is written on the evolved species (`prevo`, `evo_type`, `evo_level`,
  `evo_item`, `evo_move`, `evo_condition`), the list on the one that evolves (`evos`). Adding one
  makes it evolve at level 16; removing one the project added gives the evolved species back
  how it evolved in Tessera (Pikachu from Pichu again), removing one Tessera had leaves it
  evolving from nothing.
- On the Evolution page each evolution also says where it happens: Any region, or Only in Alola /
  Galar / Hisui / Paldea (`evo_region`, `TBw2Evolution.REGIONAL_FORMS`): only on maps of a region
  whose Regional evolutions are those forms (docs/dev/REGIONS.md). The row wraps when it does not fit.
  Tried in the test game (2026-12-01): Raichu of Alola moved to Galar on Pikachu's page and Hoenn's
  Regional evolutions set to Galar; a Thunder Stone gave Raichu of Alola on Route 101 (Hoenn) and
  Raichu in Oldale Town (Alola).
- Mega page: the species' Mega Evolutions (`TSpeciesFiles.megas_of`): Tessera's forms (`forme`
  Mega...) and the project's own, each with its stone (a picker of the battle's items, Mega Stones
  first: any held item can be made a stone, and one stone can serve several species), Open and, for
  the project's own, Remove. Add Mega (`TSpeciesFiles.add_mega`) makes a form of the project's own
  named `<species>-<form name>` ("Mega", "Mega-X"...) whose file holds its whole entry in Showdown's
  form (`showdown`: `baseSpecies`, `forme`, `requiredItem`, and the species' types, stats,
  abilities, size and egg groups to start from); its sheet then edits it like any species. On a Mega
  form the page shows its stone and opens its species. A Tessera Mega given another stone keeps it as
  `required_item`; choosing its own stone again removes the change.
  In battle the simulator takes a Mega from the stone (`megaStone`), so `TSpeciesOverrides.mega_stones`
  lays the project's Megas over the stones (`resolve_item`, read through `BattleDex._load_entry` for
  items, and `PSDexBridge.index_entry` leaves the index for those items). Tried in the test game
  (2026-12-01): Kyurem-Mega made on Kyurem's page with the Charizardite X; Kyurem holding it showed
  the Mega toggle and Mega Evolved into it; Charizard still does with the same stone
  (`tests/pokebw2/test_species_megas.gd`).
- Fusion page: the Pokémon the species fuses with out of battle (`TBw2Fusion`, docs/dev/pokebw2/EVOLUTION.md):
  each fusion's partner, item and the form it becomes, the moves that change (shown), Add fusion and
  Remove. The first change writes the whole list to the project (`fusions`). On a fused form
  (Kyurem-Black...) the page says what it is the fusion of and opens the base.
- Pokédex page: the form's entry (category and text in one of the game's languages, picked with
  `TLanguageSelect` from the Languages module, docs/dev/LANGUAGES.md; height, weight, color, shape),
  written to `data/pokedex/entries.json` as it changes (the texts when their field is left). On the
  map page: how the form moves, behaves and sleeps out on the map (`TBw2WildProfile`; Auto is what
  its data gives), written to `data/overworld_profiles.json`. Both were pages inside Graphics until
  2026-12-01, with a Save; now they write at once like the rest of the sheet.
- Graphics page: the species graphics editor (`TSpeciesGraphicsScreen`, embedded: no app bar,
  list, title or Pokédex and On the map pages of its own) on the species the sheet shows, with its form picker, male / female,
  shiny and its own pages (Graphics, Pokédex, On the map); bulk import and the species' folder are
  in its footer. It is made the first time the page opens and kept while the module is open, so
  choosing another species keeps what is pending (it is kept by species). Its changes wait for its
  Save, as before; what is still pending when the module closes is saved then. A species the project
  made after the page was made is found by reading the species list again.
- Restore original removes every field the module edits (`TSpeciesFiles.FIELDS`).
- New species: a name (not one Tessera or the project has), a number (the next free one after
  every species) and, if wanted, a species to start from (all its data but how it evolves; else
  `TSpeciesFiles.NEW_SPECIES`: Normal, 50 in every stat, Tackle and Growl). Its file holds every
  field with `"new": true`. It is listed after Tessera's species, marked as the project's own, with
  its number editable and Delete species in place of Restore original (deleting it also takes it
  out of the evolutions of the species it evolved from). `TSpeciesArt.species_index` lists the
  project's own species, so every species picker of the editor (wild Pokémon, trainers, evolution)
  offers them. In a battle a species without graphics shows the game's placeholder until its
  graphics are set in Species graphics.
- Every change is written at once to the opened project's `data/species/<id>.json` by
  `TSpeciesFiles`, which keeps only the changed fields; Restore original removes the battle fields
  and the file when nothing is left. Tessera's own data (the addon's `.tres` and tables) is only
  read, to show and compare; the editor never writes it.

## PokéAPI

`TPokeApi` (`app/modules/pokebw2/creatures/t_poke_api.gd`) brings a species' data from PokéAPI, the
newest the games have: three requests (`pokemon-species`, its default `pokemon`, its
`evolution-chain`), each kept in `user://pokeapi_cache` so a species is asked for once.

- **PokéAPI** on the sheet's header syncs the shown species (`TSpeciesFiles.sync`): each field that
  differs from Tessera's is written to the project, each that is the same data for the game is
  left to Tessera (`TSpeciesFiles.same`: items and moves by id, forms by their base species, of an
  evolution's condition only day or night). A learnset PokéAPI only has part of is left too
  (`learnset_within`): both are Scarlet and Violet's, and Showdown's has the moves later updates
  added. So is an evolution item that is one of the species' ways (Sinistcha's teacups).
- **PokéAPI per part** (`TCreaturesPanel.sync_section`, `API_SECTIONS`): each card of the sheet has
  its own PokéAPI button: Types, Abilities, Base stats, Training (catch rate, base experience, growth,
  EVs), Body and breeding (gender, height, weight, egg groups), each move list (by level, TMs, egg,
  tutor: the newest main game that teaches by level, `TPokeApi.learnset_of`; a list equal to Tessera's
  takes the project's list out) and the Pokédex (category and text in each of the game's languages
  PokéAPI has, the newest game's text, `TPokeApi.dex_of`; height, weight, color, shape). Values equal
  to Tessera's are left to Tessera (`TSpeciesFiles.sync`). A form uses its own PokéAPI variety
  (`TPokeApi.form_bundle`: Zoroark of Hisui is the variety `zoroark-hisui` of the species Zoroark);
  a form PokéAPI names otherwise falls back to the species' data and says so. PokéAPI keeps the
  Pokédex texts per species, not per form: Zoroark of Hisui gets Zoroark's. Tried (2026-12-01, with
  the network): Zoroark of Hisui's Pokédex in English and Spanish in 3.4 s.
- Speed: `TSpeciesBuilder` asks for what a species needs in parallel (`TPokeApi.prefetch`,
  `PARALLEL` 6 at a time: its chain and varieties, then the chain's species and the forms) and then
  reads it kept. Measured in the editor (2026-12-01): bringing Charizard and its forms 13.1 s → 6.1 s,
  syncing Pikachu (17 varieties) 42.9 s → 11.6 s with nothing kept; 22 ms and 221 ms with the answers
  kept (the rest is the network).
- **PokéAPI** also brings the species' forms, as `TSpeciesBuilder` makes them with the Showdown layer
  (docs/dev/pokebw2/SPECIES_LAYER.md; `TSpeciesFiles.sync_forms`): a form Tessera has gets its
  battle numbers that differ (types, stats, abilities, height, weight) written to the project, one
  Tessera lacks becomes the project's own, whole. The toast says how many forms.
- **New species** with "Bring its data from PokéAPI" makes a species of the project's own from
  PokéAPI by name or number with all its forms (`TSpeciesBuilder`,
  `TSpeciesFiles.create_from_builder`): one file each with `new`, its name, number and its whole
  entry in Showdown's form (`showdown`), the species' own also B2W2's catch rate, base experience,
  EVs and growth. The game builds each from that entry (`TSpeciesOverrides.from_showdown`), so a
  Mega keeps its stone, a battle form what brings it on; the editor lists the forms under their
  species and reads their sheet from the entry. A species the project removed from its Dex can be
  made again this way.
- Learnset: the newest main game the species is in (`TPokeApi.LEARNSET_GAMES`: Scarlet and Violet
  with their DLC, else Sword and Shield, and back); Legends: Arceus and Z-A, Champions, Let's Go,
  Colosseum and XD have movesets of their own and are not used. Level 0 (learnt on evolving) stays
  0, as Showdown's data. `MOVE_ALIASES` holds PokéAPI's names Showdown spells otherwise (Vise Grip).
- Evolution: the way PokéAPI marks as current (`is_default`): Leafeon by Leaf Stone. What the game
  does not check is kept as the condition's text (steps, Rage Fist 20 times, a type in the party).

Measured on the 120 species of generation 9 (906–1025) in a test game: all synced, no move, ability,
type or evolution item missing from Tessera's Dex. What a sync wrote: EVs (120), base experience
(119), catch rate (97: B2W2's table has none of them and they had 45), growth (Dudunsparce,
Dipplin, Poltchageist, Sinistcha), egg group (Toedscool, Toedscruel: Grass), weight (Okidogi;
Maushold, whose default form in PokéAPI is the family of four). The 120 then battled to the end in
the simulator, and Fuecoco, removed from the game's Dex and made again from PokéAPI, evolved into
Crocalor at level 16. Moves at level 0 are not learnt on evolving (`TBw2Evolution.evolve` counts them
known from the start). Tessera has no graphics of generation 9 species: they show the placeholder.

Tested by `tests/app/test_poke_api.gd` (Sprigatito, Eevee's chain) and
`tests/app/test_creatures_pokeapi.gd` (Charizard: a sync writing only the form whose data differs;
brought into a project with its Megas and Gigantamax, Mega Evolving in the battle simulator with the
project's data), with PokéAPI's answers saved in `tests/fixtures/pokeapi` and `TPokeApi.offline` on
(a missing answer fails instead of being asked for).

Not yet: the graphics, Pokédex and map pages inside the sheet; renaming a species of the project.

Tested by `tests/app/test_creatures_panel.gd` (written only in the project, only what changed,
Tessera's species unchanged, Restore original) and `tests/pokebw2/test_species_overrides.gd`: a changed Pikachu and a new species, in the Dex,
in the Pokémon made from them and in a simulated battle.
