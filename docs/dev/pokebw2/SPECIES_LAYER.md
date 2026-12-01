# The Showdown layer: what Tessera keeps from Showdown's species over PokéAPI

The battle simulator is Pokémon Showdown's, and it reads species in Showdown's form
(`BattleDexSchema.to_showdown` of each `BattleSpecies`). PokéAPI has almost every piece of a
species: its forms (`pokemon-species.varieties`, `/pokemon/<form>`) and what brings each form on
(`/pokemon-form/<form>`: `trigger_conditions` held-item, ability, move, key-item,
gigantamax-factor, with `base_form`; `is_battle_only`, `is_mega`). What it lacks, and what Showdown
spells otherwise, is kept in one file: `addons/tessera_pokebw2/species/showdown_layer.json`, read by
`TShowdownLayer` (`addons/tessera_pokebw2/species/t_showdown_layer.gd`).

## Its three parts

- `names` (by hand): PokéAPI's names whose Showdown name the rule does not give. The rule
  (`TShowdownLayer.showdown_name`): a species is its English name; a default variety is its
  species; any other variety or form is the species and the rest of PokéAPI's name in title case
  (`charizard-mega-x` → `Charizard-Mega-X`, `mr-mime-galar` → `Mr. Mime-Galar`). 60 entries: the
  female forms (`meowstic-female` → `Meowstic-F`), the totems, Pikachu's caps, Necrozma's fusions,
  Paldean Tauros, Squawkabilly, Ogerpon's masks, Minior (its default variety is the Meteor form,
  Showdown's base is the Core), Nidoran, Flabébé (another Unicode spelling), Pikachu-PhD,
  Oricorio-Pa'u, Zygarde-10%; `""` for a variety Tessera does not use (Koraidon's and Miraidon's
  ride modes, the coloured Meteor forms, the Power Construct varieties).
- `overrides` (by `tools/pokebw2/species/extract_showdown_layer.gd`, editable after): by Showdown
  id, Showdown's own keys and values laid over what PokéAPI gives (`TShowdownLayer.apply`: each
  value replaces PokéAPI's whole, `null` takes the key away). They are worked out, not chosen: the
  tool builds every species from PokéAPI without the layer and keeps every key where Showdown's
  entry differs, but what PokéAPI has newer when it has it (`POKEAPI_WINS`: stats, weight, height,
  learnset; and a species' egg groups). 413 species today; by key: `color` 134 (PokéAPI has one
  colour a species), `gen` 67 (of a form), `tags` 62, `abilities` 43 (special abilities, Pikachu in
  a costume, totems), `baseForme` 37, `eggGroups` 37 (of forms), `gender` 36, `formeOrder` 35,
  `evoCondition` 35, `canGigantamax` 34, `cosmeticFormes` 31, `canHatch` 29, `evos` 23,
  `battleOnly` 23, `changesFrom` 20, `requiredItem(s)` 37 (Arceus' plates with their Z-Crystal,
  Giratina's Griseous Core), `requiredTeraType` 7, `cannotDynamax` 6, `mother` 3 and a few more.
  Learnsets: PokéAPI's newest main game stands, with two layer keys. `learnsetExtra` (94 species):
  the moves Showdown's species learns in the same generation and PokéAPI lacks (later updates of
  the game: Blaziken's Ember, Feather Dance, Fire Punch and Flamethrower at level 1), or all of
  Showdown's for a form PokéAPI has no moves for (Pikachu in a costume, Vivillon's Fancy pattern);
  the builder adds them to the learnset. `learnset: null` (108 forms): Showdown gives the form no
  learnset of its own, so it learns its species' (the Megas, Gigantamax, Basculin's Blue Stripe).
  A species of Brilliant Diamond and Shining Pearl that Sword and Shield lacks keeps that game's
  list, newer than the Ultra Sun and Ultra Moon one Showdown had.
- `own` (by the same tool): whole species in Showdown's form for the forms PokéAPI does not have:
  the seven Alcremie flavours Gigantamax uses and Ogerpon's four Terastal forms.

## A new mechanic

Any key of Showdown's species data can be added to an entry of `overrides` (or a whole form to
`own`) with no code: `BattleDexSchema.to_resource` keeps a key `BattleSpecies` does not know in its
`extra`, and `to_showdown` hands it to the simulator as it was (tested: `newMechanic` in
`tests/pokebw2/test_showdown_layer.gd`). When Showdown adds a species field PokéAPI cannot give, or
PokéAPI's data is not enough for something, it goes in the layer.

## The builder

`TSpeciesBuilder` (`app/modules/pokebw2/creatures/t_species_builder.gd`) makes a species and its
forms in Showdown's form from PokéAPI (see the class for each rule: Megas, Gigantamax as a
placeholder of weight 0, forms by an ability, a move or a held item, switchable forms, cosmetic
forms, Shedinja's 1 HP, evolutions per form from `required_pokemon_form` and
`evolved_pokemon_form`), lays the layer over each entry and adds the layer's own forms. Its
learnset is the newest main game's, in Showdown's sources (`9L24`, `8M`).
`tools/pokebw2/species/build_species_from_pokeapi.gd` writes them as `BattleSpecies` files into a
folder and compares them with the Dex's.

Tested without the network by `tests/pokebw2/test_species_builder.gd`, from PokéAPI's answers for
Charizard, Rattata, Raticate and Aegislash saved in `tests/fixtures/pokeapi` (trimmed to what the
builder reads by `tools/pokebw2/species/make_pokeapi_fixtures.py`): each entry built is the installed
species, learnset included.

## Measured (2026-12-01)

- Built from PokéAPI with the layer: 1467 entries (1025 species and their forms; 51 more cosmetic
  ones PokéAPI lists, Unown's letters among them). 1394 identical to Showdown's; the rest differ
  only where PokéAPI was chosen: Dialga's and Palkia's Origin Forme weights, Toedscool's and
  Toedscruel's egg group (Grass), egg groups in another order (Quaxly, Frigibax), and Minior's
  cosmetic cores with stats (the same as its base's).
- Level-up moves of the 1152 species and forms with a learnset, against Showdown's: 1094 the same,
  49 of a newer game (Brilliant Diamond and Shining Pearl), 9 with a move at another level (PokéAPI
  says level 0, learnt on evolving, where Showdown says 1; Marshadow's Drain Punch at 54).
- With that Dex in place of Showdown's (then put back): the 522 recorded Showdown battles all
  identical (377 s), the 20 battle tests and the species tests pass, turn times the same; the
  warm-up battle 0.16 → 0.22 s because the index does not serve species files it does not know
  (rebuilding the index for them would bring it back).

## Installed: the Dex's species come from PokéAPI

`tools/pokebw2/species/install_species.gd` puts the built species in the battle Dex in place of
Showdown's and rewrites the index's species tables from them (`Pokedex`, `Learnsets`,
`FormatsData`, in Showdown's order), so the simulator reads them from the index as before; it
leaves `dex_data/species_source.json`. Installed on 2026-12-01: 1467 species files (Showdown's were
1416), the index 2.15 → 1.23 MB (a learnset is the newest main game's, not every generation's:
Pikachu's file 19.8 → 5.0 KB).

Measured on the desktop, the same probes before and after:

| | Showdown's species | PokéAPI's, installed |
|---|---|---|
| The simulator's table, 8 species | 0.47–0.50 ms (2.0 ms without the index) | 0.48–0.49 ms |
| First load of 8 species / then their 8 Pokémon | 157–162 ms / 127–128 ms | 135–152 ms / 115–128 ms |
| Warm-up battle | 0.16 s | 0.15–0.16 s |
| Turn, singles (alternated runs, 10 battles) | 63.9–72.8 ms | 62.4–66.2 ms |
| 522 recorded battles | identical, 372 s | identical, 372 s |

The cost of a species the first time it is used is its moves and abilities (their scripts), not
its file: a Pokémon made again takes 0.2 ms. An export ships the files as binary resources, which
load in 0.68–0.72 ms each instead of 0.93–0.99 ms (measured on the desktop; not on a phone).

## Updating Showdown (a new mechanic)

The layer is worked out against Showdown's own species, so a new Showdown release goes:

1. `import_showdown_export.gd` (puts Showdown's species back and removes `species_source.json`);
2. `extract_showdown_layer.gd` (the layer now holds whatever new key Showdown's species have);
3. `build_species_from_pokeapi.gd` into a folder (compare its report);
4. `install_species.gd` from that folder;
5. the 522 recorded battles (`TESSERA_BATTLE_FULL=1`), the battle tests and the species tests:
   `test_battle_forms` (the forms the recorded battles never play), `test_species_index` (every
   species served by the index), `test_species_builder` (no network), `test_species_snapshot` (the
   battle data of all 1467 entries against `tests/fixtures/species_battle_snapshot.json`; when a
   change is meant, written again with `TESSERA_SNAPSHOT_UPDATE=1` and reviewed in git) and
   `test_species_learnset_snapshot` (what 1152 species and forms learn: their level-up moves as
   the game reads them, an md5 of their TM, egg and tutor lists; `species_learnset_snapshot.json`),
   and `test_battle_species_sweep` (each species and lasting form in a battle of its own against a
   Pikachu, to the end: one in 15 by default, 79 in 33 s; all 1173 with `TESSERA_SWEEP_FULL=1`, 476
   s, all ended with no error on 2026-12-01).

`extract_showdown_layer.gd` refuses to run while `species_source.json` is there: on PokéAPI's
species it would find no difference and empty the layer.

## Making it again

`extract_showdown_layer.gd` reads the battle Dex's species as Showdown gave them, so it is run
before they are replaced by PokéAPI's; it keeps `names`. It needs PokéAPI's answers for the 1025
species, their varieties, forms and chains (`TPokeApi`'s cache; about 3000 requests the first
time). Measured: 1405 Showdown species reached from PokéAPI, 549 with overrides, 11 kept whole. While
the Dex holds PokéAPI's species, Showdown's are brought back for it from git (the commit that
trimmed them, e6df7747) without `species_source.json`, then the built ones installed again.
