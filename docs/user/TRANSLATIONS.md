# Translating your game

Every Tessera game can speak several languages. It ships in English and Spanish; you can add more.
Players get the language of their device when your game has it, can pick another one, and the
choice is remembered.

## Where the texts are

Your project has two translation tables, both plain CSV files you can edit in any spreadsheet
program or text editor (save as UTF-8, comma separated):

| File | What it holds | Who edits it |
|---|---|---|
| `i18n/game.csv` | your game's own text: dialogue, signs, item and character names | you |
| `addons/tessera_runtime/i18n/runtime.csv` | texts that come with Tessera: menus, controls, multiplayer messages | Tessera (it is replaced when you update the runtime) |

A table looks like this:

```
keys,en,es
GAME_NPC_WATCHER,"I keep an eye on everyone who comes by. Need anything?","Vigilo a todo el que pasa por aquí. ¿Necesitas algo?"
GAME_PLAYER_DEFAULT_NAME,Hero,Héroe
```

- The first column is the **key**: a name in capitals with underscores. Start yours with `GAME_`.
- Each other column is one language, headed with its code (`en`, `es`, `fr`, `pt_BR`, ...). Every
  row needs a text in every column.
- Put a cell in double quotes when it contains a comma; write a quote inside as two quotes (`""`).
- To insert values, use named placeholders in braces and keep the same ones in every language:
  `GAME_GOLD_FOUND,You found {amount} gold!,¡Has encontrado {amount} de oro!`.

The demo map's table has a few example rows you can reuse or delete.

## Using a text in your game

Wherever a node shows text (a `Label`, a `Button`, a dialogue box), write the key instead of the
sentence, for example `GAME_NPC_WATCHER` in the Label's **Text**. Godot shows the translation and
switches it when the language changes. In a script:

```gdscript
dialogue_label.text = tr("GAME_NPC_WATCHER")
gold_label.text = tr("GAME_GOLD_FOUND").format({"amount": 25})
```

After editing the CSV, let Godot reimport it: switch back to the editor window, or run
`godot --headless --path . --import`.

## Adding a language

1. Add a column to `i18n/game.csv`, headed with the language code (for example `fr`), and translate
   every row.
2. Add the same column to `addons/tessera_runtime/i18n/runtime.csv`. Its first row,
   `LOCALE_NATIVE_NAME`, is the language's own name as players see it in menus (`Français`).
3. Reimport.

That is all: no settings or code to change. The new language appears in the language list right
away. If you leave a language out of `runtime.csv`, Tessera's menus fall back to English in it.

## Letting players pick

- When the game starts, Tessera loads the player's saved choice, or the device language if your
  game has it, or English.
- Tessera's in-game menus include a language selector.
- Your own menus can offer one with `TLocale`:

```gdscript
for code: String in TLocale.available():
	language_button.add_item(TLocale.language_name(code))
TLocale.set_locale("es")
TLocale.set_locale("")
```

`TLocale.available()` lists the languages of your tables, `TLocale.language_name(code)` gives each
one's own name, `TLocale.set_locale(code)` switches and saves (an empty code means "follow the
device"), and `TLocale.current()` returns the saved choice.

## Tips

- Spanish and other languages are often a quarter longer than English: leave room in your boxes or
  let labels wrap.
- Keep one key per sentence; do not glue translated pieces together, since word order changes
  between languages. Use placeholders instead.
- Player names typed by players are never translated.
