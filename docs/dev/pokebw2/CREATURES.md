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

A module of the editor's rail (`app/modules/pokebw2/module.gd`, `CREATURES_AREA`) with two tabs:
Species (`TCreaturesPanel`) and the species graphics (moved there from Data).

- Left, every species of Tessera's index (`TSpeciesArt.species_index`), searched by name or
  number, with its menu icon; one the project changes is marked with a dot.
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

Not yet: the graphics, Pokédex and map pages inside the sheet; renaming a species of the project.

Tested by `tests/app/test_creatures_panel.gd` (written only in the project, only what changed,
Tessera's species unchanged, Restore original) and `tests/pokebw2/test_species_overrides.gd`: a changed Pikachu and a new species, in the Dex,
in the Pokémon made from them and in a simulated battle.
