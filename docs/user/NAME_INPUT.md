# Text entry and boy or girl choice

Two screens your game can open whenever it needs them: the **text entry** (the player's name, a
nickname, a box name, a sign, any short text) and the **boy or girl choice** of a new game. In a
Pokémon project both look like Black 2 / White 2's; otherwise they use a plain design.

## Asking for a text

```gdscript
var screen: TGameScreen = TGameScreens.open(get_tree(), &"name_input", {
	"prompt": "NAME_INPUT_PROMPT",
	"max_length": 7,
	"default": "Nate",
})
var name: Variant = await screen.closed
```

The result is the text written, or `null` when the player cancelled (only possible with
`allow_cancel`). What you can pass:

| Key | What it does |
|---|---|
| `prompt` | The question: a translation key from your `game.csv` (or one of `NAME_INPUT_PROMPT`, `NAME_INPUT_PROMPT_NICKNAME`, `NAME_INPUT_PROMPT_BOX`, `NAME_INPUT_PROMPT_TEXT`) |
| `prompt_args` | Values for the `{placeholders}` of the question, for example `{"name": "Snivy"}` |
| `max_length` | Most characters. `0` means no limit. Up to 10 characters each one has its own slot; longer texts scroll |
| `text` | What is already written when the screen opens |
| `default` | What is returned if the player accepts an empty text |
| `allow_empty` | Accept an empty text (returned as `""`) |
| `allow_cancel` | B on an empty text closes the screen with `null` |
| `picture` | A picture shown next to the text (a texture, a scene or a path). Pressing it writes `picture_text` |
| `picture_text` | What pressing the picture writes, for example the species name for a nickname |
| `pages` | Which keyboards to offer, for example `[&"upper", &"lower"]`. Ids: `upper`, `lower`, `symbols`, `qwerty` |
| `page` | The keyboard shown first |
| `remember` | A name; the screen opens again on the keyboard last used under that name |
| `max_digits` | Most digits allowed in the text (`0`: no limit; Pokémon projects allow 4, like the games) |

## How the player uses it

| Button | What it does |
|---|---|
| D-pad | Moves the cursor (holding repeats) |
| A | Presses the key |
| B | Deletes the last character |
| X | Next keyboard |
| + | Jumps to OK |
| R | Changes the last letter between capital and small |
| Mouse or finger | Presses any key or tab |
| Keyboard | Typing writes the letter, Backspace deletes, Enter accepts |

When the text is full the cursor jumps to OK. Accepting an empty text that is not allowed shows
"Please enter a name." instead of the question.

## Your own keyboards

A keyboard page is a resource of type `TNameInputPage`: create one in the FileSystem dock (New
Resource → `TNameInputPage`) and fill `id`, `tab_label` and `rows` (one line of text per row of
keys; a space leaves a blank key). Add `shift_rows` for a page with a shift key. Then list it in
the `pages` property of your copy of the screen (see below), or pass it in `pages`.

## Choosing boy or girl

```gdscript
var screen: TGameScreen = TGameScreens.open(get_tree(), &"gender_select")
var choice: Variant = await screen.closed
```

The result is the id of the choice: `&"boy"` or `&"girl"`. The player brings a choice forward with
left and right (or a click), chooses with A (or a click on the one in front) and answers "So,
you're a boy, are you?". No goes back to the choice. Options:

| Key | What it does |
|---|---|
| `prompt` | The question shown while choosing |
| `confirm` | `false` skips the "are you?" question |
| `selected` | The id of the choice in front at first |
| `options` | Your own choices (see below) |
| `allow_cancel` | B while choosing closes with `null` |

Each choice is a `TGenderOption` resource: `id` (what the screen returns), `title_key` (its
name), `confirm_key` (its own question; empty asks "<name>: is that right?"), `picture` and
`picture_dim`. Save your own and list them in the `options` property of your copy of the screen.
The Black 2 / White 2 design is drawn for two choices; the plain one shows as many as you give.

## Changing how they look

Both screens are scenes. Do not edit the copies inside the addons:

1. Duplicate the scene into your own folder: `name_input_screen.tscn` or
   `gender_select_screen.tscn` from `addons/tessera_runtime/screens/...`, or the `bw2_` ones from
   `addons/tessera_pokebw2/screens/...` in a Pokémon project. Duplicate the small scenes too if
   you want to change them (keys, tabs, boards, slots, options).
2. In Project Settings, add `tessera/screens/name_input` or `tessera/screens/gender_select` with
   the path of your copy.
3. Edit it freely. The script finds its nodes through the properties of the root node in the
   inspector; a property left empty just turns that part off.

Texts are in the translations (`NAME_INPUT_*`, `GENDER_SELECT_*`); add your own keys to your
`game.csv`.

## Who is being named

The text entry shows who or what is being named next to the text, chosen with one argument:

| Argument | Shows | Pressing it writes |
|---|---|---|
| `character` | A character sheet (texture or path) walking in place, facing down. `true` uses the player on the current map. | nothing |
| `pokemon` | That Pokémon's menu icon (shiny and gender respected), animated | its species name |
| `species` | The icon of a species (name or id) | the species name |
| `picture` | Any texture, scene or node you give | `picture_text` |

Shortcuts: `TNameInput.ask_player_name(tree, current, sheet)` (7 letters, the player walking),
`TNameInput.ask_box_name(tree, current)` and, in Pokémon projects,
`TBw2NameInput.ask_nickname(tree, pokemon)` (10 letters, its icon, the prompt names it). Await the
returned screen's `closed` signal for the text.

A module or a game adds its own kind of picture with
`TNameInput.register_picture_source("arg", builder)`, where `builder` is a named static function
`func(value) -> Dictionary` returning `{"node": Node}` and optionally `"text"` and `"name"`.
