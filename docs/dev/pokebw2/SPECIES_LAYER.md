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

## Measured (2026-12-01)

- Built from PokéAPI with the layer: 1467 entries (1025 species and their forms; 51 more cosmetic
  ones PokéAPI lists, Unown's letters among them). 1394 identical to Showdown's; the rest differ
  only where PokéAPI was chosen: Dialga's and Palkia's Origin Forme weights, Toedscool's and
  Toedscruel's egg group (Grass), egg groups in another order (Quaxly, Frigibax), and Minior's
  cosmetic cores with stats (the same as its base's).
- With that Dex in place of Showdown's (then put back): the 522 recorded Showdown battles all
  identical (377 s), the 20 battle tests and the species tests pass, turn times the same; the
  warm-up battle 0.16 → 0.22 s because the index does not serve species files it does not know
  (rebuilding the index for them would bring it back).

## Making it again

`extract_showdown_layer.gd` reads the battle Dex's species as Showdown gave them, so it is run
before they are replaced by PokéAPI's; it keeps `names`. It needs PokéAPI's answers for the 1025
species, their varieties, forms and chains (`TPokeApi`'s cache; about 3000 requests the first
time). Measured: 1405 Showdown species reached from PokéAPI, 413 with overrides, 11 kept whole; the
file is 47 KB.
