# The game's languages

A project's languages are the columns of its `res://i18n/game.csv` (`keys,en,es,...`), the texts the
editor writes for the game (`TGameTexts`, `app/services/t_game_texts.gd`). When the project is
imported Godot makes one translation per column (`game.<code>.translation`), and the game loads
every column of the CSV (`TLocale.register_csv`), so a language added here is in the game after the
next import (Play and exports import first). The first column is the language the others fall back
to.

- **Languages module** (the rail, after Credits; `TLanguagesPanel`, `app/screens/t_languages_panel.gd`):
  each language with its name and code and how many of the game's texts it has (`TGameTexts.filled`);
  Add language (`TGameTexts.add_language`: a common one from a list, or any code whose language Godot
  knows, `TranslationServer.get_all_languages`; a new empty column) and Remove
  (`remove_language`, with its texts, after asking; never the last one).
- **The language picker** (`TLanguageSelect`, `app/ui/t_language_select.gd`): an `OptionButton` of
  those languages for editors that write a text in one language at a time. The language chosen is
  shared by every picker while the app runs (`shared`). Used by the trainers' lines
  (`TTrainersPanel`) and the Creatures Pokédex page (`TCreaturesPanel`). Names as the app's settings
  name languages (`TLocale.language_name`: its own name when the app speaks it).

The runtime's and the Pokémon module's own texts (`runtime.csv`, `pokebw2.csv`) are Tessera's, in
English and Spanish; a language added to a game shows them in English until they are translated.

**Move names** are in `addons/tessera_pokebw2/i18n/moves.csv` (`MOVE_<ID>`, the battle Dex's id in
capitals: `MOVE_ROCKSMASH,Rock Smash,Golpe Roca`), one row for each of the Dex's 954 moves, made by
`tools/pokebw2/import_move_names.py` from PokéAPI's `moves.csv` and `move_names.csv` (the `en`
column is the Dex's own name; a move PokéAPI has no Spanish name for, G-Max and CAP moves, keeps the
English one). Registered in the app's `project.godot` and, through the Pokémon module's settings
(`app/modules/pokebw2/module.gd`), in every new game. One function gives the name:
`TPokemonText.move_name(id)` (English from the Dex when a language has no row); the battle log names
moves by their English name, so the battle goes through `TPokemonText.move_label(name)` and
`with_move(values)`, which fill the `{move}` of every battle message (`TBattlePresenter._text`,
`TBw2WildBattle._text`). Used by the battle's move menu, its messages, the summary and learn / forget
screens (`TPokemon.move_name`), the move learning texts (`TBw2MoveLearning.move_name`), the field
moves (`TBw2FieldMoves.move_name`) and the debug menu. The app's editor (Trainers, Creatures) keeps
the Dex's English names, as it does for species, abilities and items. TMs and HMs show only their
item name (`TM01`), so nothing changes there. A game made before this gets them by adding
`res://addons/tessera_pokebw2/i18n/moves.en.translation` and `moves.es.translation` (same folder) to
Project Settings > Localization > Translations (`internationalization/locale/translations` in its
`project.godot`) and importing once; until then it shows the English names. Test: `tests/pokebw2/party/test_party_data.gd`.

The Pokédex entries keep their texts per language in `data/pokedex/entries.json`; removing a
language does not remove them.

Test: `tests/app/test_languages_panel.gd`.
