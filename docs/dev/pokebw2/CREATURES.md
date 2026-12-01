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

Tested by `tests/pokebw2/test_species_overrides.gd`: a changed Pikachu and a new species, in the Dex,
in the Pokémon made from them and in a simulated battle.
