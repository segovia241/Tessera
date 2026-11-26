# Text entry and gender selection

Two screens of the new game and of later menus: the text entry (screen id `name_input`: the
player's name, a nickname, a box name, any short text) and the boy or girl choice (screen id
`gender_select`). Code: `addons/tessera_runtime/screens/name_input/`,
`addons/tessera_runtime/screens/gender_select/`; the Black 2 / White 2 scenes in
`addons/tessera_pokebw2/screens/name_input/` and `addons/tessera_pokebw2/screens/gender_select/`.
Tests: `tests/ui/test_name_input.gd`, `tests/ui/test_gender_select.gd`. Captures:
`tests/ui/scene_lib/capture_name_input.gd`. For game makers: `docs/user/NAME_INPUT.md`. The shell
they build on: `GAME_SHELL.md`.

Both follow NoomEngine (`docs/NAME_INPUT.md`, `docs/guia_claude/08_pantalla_nombres.md`,
`docs/guia_claude/07_eleccion_genero.md`, `IntroStepGender` in `docs/NEW_GAME_INTRO.md`), which
follows pokebw2 (`src/ov280/name_input.c`; `src/ov294/intro_cmd.c`, `intro_g3d.c`).

## Text entry (`name_input`)

`TNameInputScreen` (extends `TCursorScreen`). Open it with `TGameScreens.open(tree,
&"name_input", args)` and await `closed(result)`: the text written, or null when it was cancelled.

| `args` key | Meaning | Default |
|---|---|---|
| `prompt`, `prompt_args` | Translation key of the question and its `{placeholders}` | `default_prompt` (`NAME_INPUT_PROMPT`) |
| `max_length` | Most characters; 0 is no limit | `default_max_length` (10) |
| `text` | The starting text (clipped to `max_length`) | `""` |
| `default` | Returned when an empty text (or only spaces) is accepted | none |
| `allow_empty` | An empty text is accepted and returned as `""` | false |
| `allow_cancel` | Cancel on an empty text closes with null | false |
| `picture`, `picture_text` | A `Texture2D`, `PackedScene`, node or path shown left of the text; pressing it writes `picture_text` (the starting text when not given) and makes the picture jump | none |
| `pages` | Ids (or `TNameInputPage`s) of the pages offered, in tab order | every page of the scene |
| `page` | The page shown first | the remembered one, else the first |
| `remember` | A name under which the page last left is remembered while the game runs (`forget_pages()`) | none |
| `max_digits` | Most digits (0 is no limit); more shows `digits_message` | `default_max_digits` (0 plain, 4 in the B2W2 scene, as B2W2) |

Exports besides the nodes: `blocked_words` (texts refused without a message, compared without
case; empty by default, B2W2's list is not shipped), `blank_keys_type_space`, `keyboard_typing`,
`slide_time` and `slide_distance` (the page change: keys slide up and fade, 7 frames each
way), `max_slots`, the texts and the six sounds (`sound_cursor`, `sound_type`, `sound_delete`,
`sound_switch`, `sound_accept`, `sound_error`).

### Pages are data

`TNameInputPage` (a `Resource`): `id`, `tab_label` (a key or the text itself), `rows` (one string
per row of keys; a space is a blank key), `shift_rows` (with shift; empty = no shift key) and
`layout` (which board scene shows it). The runtime ships `pages/upper.tres` (A-Z, Ñ, accented
capitals, digits, `,.'-¿?¡!`), `lower.tres`, `symbols.tres` and `qwerty.tres` (QWERTY with Ñ and
a shift); the module adds `pages/bw2_symbols.tres` (B2W2's symbols: ♂ ♀ “ ” … ♠ ♣ ♥ ♦ ★ ♪ and
others). English and Spanish are covered by the letter pages; a game adds a page by saving
another resource and listing it in `pages`.

### Input

| Input | What it does (as B2W2 / NoomEngine) |
|---|---|
| D-pad | Moves by where the keys are (rows found from their positions, columns kept when going up and down; wraps). Held directions repeat |
| A (`interact`) | Presses the key under the cursor |
| B (`cancel`) | Deletes the last character; on an empty text closes with null only with `allow_cancel` |
| X (`menu`, B2W2's Select) | Next page; the cursor goes to its tab |
| + (`pause`, B2W2's Start) | Moves the cursor to OK (does not accept) |
| R (game action `name_input_case`, registered by the boot script) | Changes the last character between capital and small letter when the other one is offered |
| Click or tap | Presses the key; the pointer moves the cursor |
| Physical keyboard | Any character of the offered pages (or a space) is typed; Backspace deletes; Enter accepts once something was typed (so the Enter that pressed a key is not read as accept) |

Filling the text moves the cursor to OK. Accepting an empty text with no default and not allowed
beeps and shows `empty_message` instead of the prompt until the next input.

### Scenes

The scene is the design; the script reaches nodes only through exports.

| Scene | Script | Exported nodes |
|---|---|---|
| `name_input_screen.tscn` | `TNameInputScreen` | `prompt_label`, `counter_label`, `slots`, `slot_scene`, `field`, `field_label`, `field_caret`, `field_overflow`, `picture_rect`, `picture_holder`, `picture_button`, `board_holder`, `boards` (layout id → scene), `tabs`, `tab_scene`, `cursor`, `sound_player` |
| `name_input_board_grid.tscn`, `name_input_board_qwerty.tscn` | `TNameInputBoard` | `rows` (a holder per row), `key_scene`, `special_keys` (delete, OK, shift, space placed in the scene), `sliding` |
| `name_input_key.tscn`, `name_input_button.tscn` (special keys), tab | `TNameInputKey` (`BaseButton`) | `kind`, `label`, `lit`, `title` |
| `name_input_slot.tscn` | `TNameInputSlot` | `character_label`, `bar`, `caret` |

Up to `max_slots` (10) characters the text is shown one slot per character with B2W2's bars;
longer or unlimited texts use `field`, which scrolls left so the end is always seen and shows the
counter (`12/40`).

### The module's scene

`addons/tessera_pokebw2/screens/name_input/tessera_boot.gd` registers `bw2_name_input_screen.tscn`.
It is B2W2's bottom screen recomposed for 640x360 like NoomEngine: the background widened to 320,
the picture plate at the left, the question above the name bars, the grid board (13x5 keys) or
the QWERTY board, the four tabs and DELETE / OK, all at 2x. The lit key pulses under the
cursor (B2W2's blinking palette as an alpha pulse of `key_lit.png`), flashes when pressed and
stays on for the tab shown and for shift.

Fonts (`bw2_name_input_theme.tres`): `power_clear.ttf` at 26 for the keys, the prompt and the
text, because they have lowercase letters; `power_green_narrow.ttf` at 24 only for DELETE / OK /
SHIFT / SPACE (`Bw2NameInputButtonLabel`, `uppercase` on), since it draws "m" like "n" and "w"
like "u". The captures check "M W m w" typed and on the keys.

## Gender selection (`gender_select`)

`TGenderSelectScreen` (extends `TGameScreen`). The result is the id of the choice made, or null
when cancelled (only with `allow_cancel`).

| `args` key | Meaning |
|---|---|
| `prompt` | Translation key of the question (`GENDER_SELECT_PROMPT`) |
| `confirm` | Ask "is that right?" after choosing (default `ask_confirm`, true) |
| `options` | `Array` of `TGenderOption` replacing the scene's `options` |
| `selected` | Id of the choice in front at first |
| `allow_cancel` | B while choosing closes with null |

`TGenderOption` (a `Resource`): `id`, `title_key`, `confirm_key` (empty = `default_confirm`,
`GENDER_SELECT_CONFIRM` with `{choice}`), `picture`, `picture_dim`. The runtime ships
`options/boy.tres` and `girl.tres` without pictures; the module's `bw2_boy.tres` / `bw2_girl.tres`
carry Nate and Rosa.

The flow is NoomEngine's `IntroStepGender` / B2W2's `sScriptGender`: the screen opens
(`sound_open`, B2W2's `SEQ_SE_OPEN2`) with both choices alike; then the first (or `selected`)
comes to the front. Left / right bring the other one forward (`sound_move`); A or a click on the
one in front chooses it (`sound_decide`), the other is dismissed and the chosen one moves to the
centre; the yes / no question is asked. Yes closes with the id, No or B goes back to both alike
and to the first choice (`INTRO_CMD_MODEL_BACK`), and the choice is made again. Input waits while
the options move (`State`: `OPENING`, `PRESENTING`, `CHOOSING`, `DECIDING`, `CONFIRMING`,
`RETURNING`, `DONE`). B2W2 only chooses with the d-pad; clicks are added as in NoomEngine
(`tap_chooses_at_once` chooses a back choice at once).

`TGenderSelectOption` shows one choice. Its look in each pose is a point of one animation,
`timeline`: the option moves along it, forwards or backwards, to `idle_time`, `front_time`,
`back_time`, `chosen_time` or `dismissed_time`, which is how B2W2 jumps along its 121-frame model
animation. `open_animation` plays once when the screen opens. Without an `AnimationPlayer` the
option only shows `selected_frame`, takes `back_modulate` in the back and hides when dismissed
(the plain scene).

| Scene | Script | Exported nodes |
|---|---|---|
| `gender_select_screen.tscn` | `TGenderSelectScreen` | `option_nodes` (placed), `option_holder` + `option_scene` (added), `prompt_label`, `confirm_box`, `confirm_label`, `yes_button`, `no_button`, `confirm_cursor`, `sound_player` |
| `gender_select_option.tscn` | `TGenderSelectOption` | `picture_rect`, `dim_picture_rect`, `title_label`, `button`, `selected_frame`, `animation_player` |

### The module's scene

`bw2_gender_select_screen.tscn` with `bw2_gender_option_boy.tscn` and `bw2_gender_option_girl.tscn`:
B2W2's background (Black 2 palette) and, per choice, the band with its frame and the character,
lit and dim, drawn at 2x. The animations (`bw2_gender_option_*_animations.tres`, `open` of 41
frames and `choose` of 121) are NoomEngine's `data/intro/gender_select_b2.json` (bones of the B2W2
model, `12/16.nsbca`, alpha `13/17.nsbma`, texture pattern `18.nsbtp`) turned into position,
scale, alpha and lit / dim tracks at 60 frames per second. Poses: frame 60 (1 s) both alike, 50
boy in front, 70 girl in front, 0 boy chosen, 120 girl chosen. The prompt and the question are a
dark bar at the bottom, drawn above the characters (`z_index` 2), with Yes / No stacked over it
at the right; B2W2 asks in the professor's text box, NoomEngine in its intro's box. The text uses
`power_clear.ttf` at 26. Sounds: `open.ogg` (`SEQ_SE_OPEN2`), `select.ogg` (`SEQ_SE_SELECT1`),
`decide.ogg` (`SEQ_SE_DECIDE2`).

The scripts that made the scenes and cut the art are one-offs kept outside the repo
(`~/.cache/tessera_tests/name_input/tools/`: `cut_art.py`, `make_bw2_scenes.py`,
`make_gender_scenes.py`).

## Captures

`godot --path . --resolution 1280x720 -s res://tests/ui/scene_lib/capture_name_input.gd --
<folder> [name|gender]` (needs a display) saves `name_*.png` and `gender_*.png` (what the ids
open) and `plain_name_*.png`, `plain_gender_*.png` (the runtime's scenes when a module replaced
them). It forces a draw before reading the window, so it works in a locked session.

## Art credits

`addons/tessera_pokebw2/art/bw2/ui/name_input/`:

| Files | Source |
|---|---|
| `background.png`, `name_bar.png`, `cursor_left.png`, `cursor_right.png`, `icon_box.png` | From NoomEngine (`graphics/ui/name_input/`), which renders them from pokebw2 (`res/graphics/name_input`) |
| `key.png`, `key_lit.png`, `button.png`, `button_lit.png`, `frame_grid.png`, `frame_qwerty.png` | Cut from NoomEngine's keyboard layers (`keys_alpha*.png`, `frame_alpha_blank*.png`, `keys_qwerty_blank*.png`, same origin), with the keys removed from the frames |
| `enter_arrow.png` | Cut from the sheet "B/W Text Entry, ripped by H.G09" (the user's `34010.png`), the arrow of the OK key, white pixels only |
| `select.ogg`, `decide.ogg`, `delete.ogg`, `switch.ogg`, `accept.ogg`, `beep.ogg` | From NoomEngine (`audio/sfx/ui/`: `select`, `decide`, `name_input_delete`, `name_input_switch`, `name_input_accept`, `beep`), rendered from pokebw2's sound data |

The H.G09 sheet was also the reference for the layout of both boards; it should be listed in the
project's credits.

`addons/tessera_pokebw2/art/bw2/ui/gender_select/`:

| Files | Source |
|---|---|
| `boy.png`, `boy_dim.png`, `girl.png`, `girl_dim.png`, `band_*_b2.png`, `background_b2.png` | From NoomEngine (`graphics/ui/gender_select/`, `tools/rpg/build_gender_select.py`), from pokebw2 `res/graphics/intro` (textures `int_swan_m/f`, the bands painted from `model.glb`, the background from `04.nscr`) |
| `open.ogg`, `decide.ogg`, `select.ogg` | From NoomEngine (`audio/sfx/ui/intro_open.ogg`, `intro_decide.ogg`, `select.ogg`), `SEQ_SE_OPEN2`, `SEQ_SE_DECIDE2`, `SEQ_SE_SELECT1` |

The White 2 versions (`*_w2.png` and its animation) are not copied.
