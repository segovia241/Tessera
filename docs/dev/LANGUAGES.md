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
The Pokédex entries keep their texts per language in `data/pokedex/entries.json`; removing a
language does not remove them.

Test: `tests/app/test_languages_panel.gd`.
