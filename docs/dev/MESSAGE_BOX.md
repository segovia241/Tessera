# Message box

The box that shows text and asks questions over the map. Code: `addons/tessera_runtime/message/`
(the `rpg` runtime) and `addons/tessera_pokebw2/message/` (the Pokémon style). Tests:
`tests/script/test_message_box.gd`; pictures: `tests/script/capture_message_box.gd`. Guide for game
makers: `docs/user/MESSAGE_BOX.md`.

## Pieces

| File | Class | Role |
|---|---|---|
| `t_message.gd` | `TMessage` | Static API, style registry, placeholders and text buffers |
| `t_message_screen.gd`, `message_screen.tscn` | `TMessageScreen` | The game screen `message` (a `TGameScreen`, not opaque) |
| `t_message_text.gd` | `TMessageText` | Line breaking, the letter-by-letter printer, drawing |
| `t_message_parser.gd` | `TMessageParser` | Text to operations: letters, breaks, pages, pauses, waits, colours |
| `t_message_frame.gd` | `TMessageFrame` | A window drawn from a tile sheet at a whole-number scale; a container |
| `t_message_choice.gd`, `message_choice.tscn` | `TMessageChoice` | One row of a list of choices |
| `t_message_style.gd`, `default_style.tres` | `TMessageStyle` | Frames, font, colours, arrow, cursor, speed tables, sounds |
| `tessera_boot.gd` | | Registers the screen id `message` |
| `tessera_pokebw2/message/t_bw2_message_style.gd` | `TBw2MessageStyle` | Emerald's frames, arrow and cursor with the Power Green font |
| `tessera_pokebw2/message/tessera_boot.gd` | | `TMessage.set_style(TBw2MessageStyle.build())` |

The scene is the design and the script the behaviour: `TMessageScreen` reaches `frame`, `text`,
`arrow`, `choice_frame`, `choice_list`, `choice_scene` and the four sound players only through
exported properties. The style never moves nodes; it sets textures, margins, font and colours on
them. The rows of a list are instances of `choice_scene`.

## What follows pokeemerald

Sources: `src/text.c` (`RenderText`, `TextPrinterWaitWithDownArrow`, `TextPrinterDrawDownArrow`),
`src/menu.c` (`WindowFunc_DrawDialogueFrame`, `sTextSpeedFrameDelays`, the Yes/No window template),
`src/text_window.c`, `graphics/text_window/`, `graphics/fonts/down_arrow.png`.

- **Frame.** The dialogue frame is the 14 tiles of `message_box.png` placed as
  `WindowFunc_DrawDialogueFrame` places them: two columns on each side (the rounded border and an
  inner column) and one row above and below, the bottom row being the top row flipped. The
  converter composes them into one 40x24 sheet with margins left 16, top 8, right 16, bottom 8;
  `TMessageFrame` repeats the edge and centre tiles. At 2x the window is 640x96 at the bottom of the
  screen, as Emerald's spans its 240-pixel screen, and the text area is 576x64 (two lines of 32).
  The Yes/No and list windows use window frame 1 (`1.png`, margins of 8).
- **Printing.** One letter, then `char_frames[speed]` frames of wait (8, 4, 1 for slow, medium,
  fast: a letter every 9, 5 and 2 frames). A press of interact or cancel while it waits marks the
  text as sped up; from then on, while a button is held, the wait is skipped (a letter per frame).
  A button already held when the box opened does nothing until it is pressed again
  (`hasPrintBeenSpedUp`).
- **Waiting.** `\l` and a full window wait with the arrow and scroll one line
  (`RENDER_STATE_SCROLL_START`, then 1, 2 or 4 GBA pixels per frame by speed); `\p` waits with the
  arrow and clears the window (`RENDER_STATE_CLEAR`); `{WAIT}` waits without the arrow
  (`RENDER_STATE_WAIT`); `{PAUSE N}` waits N frames. The end of the text shows no arrow.
- **Arrow.** Drawn after the last letter, raised 0, 1, 2, 1 pixels, each step for 9 frames.
- **Yes/No.** A window of 7x6 tiles (112x96 at 2x) over the text window, 48 pixels from the right
  edge, with the cursor in an 8-pixel column before the text, as `sYesNo_WindowTemplates`.

## What differs, and why

- Lines are broken automatically between words to fit the window, and a text longer than the
  window scrolls by itself as if it had `\l`; pokeemerald prints past the window. Scripts written
  for NoomEngine and for pokeemerald both read well this way. `\n` and `\l` are both line breaks.
- The box is 640 pixels wide (Emerald's frame at 2x would be 480): the frame is made to touch the
  screen edges, so it spans the screen as it does on the GBA. Change it in the scene.
- The font is Power Green (the Emerald look) at 24, with a shadow of one font pixel drawn under each
  letter; glyph widths are the font's, not Emerald's table.
- Lists of choices open at the Yes/No place and grow up and to the left with their content; the
  `x`, `y` of `multichoice` are not used (NoomEngine does the same).
- No sounds ship: `SE_SELECT` is a sequenced sound of the GBA. The style has four sound slots.
- Text colours are free colours of the style (`colors`), not palette indices.

## Input

`TGameScreen._action` gives `interact`, `cancel`, `move_up`, `move_down`. In text mode interact and
cancel call `press()`; `_gui_input` on the root (mouse filter stop) does the same for a click or
tap anywhere, and holding the pointer counts as holding a button. The press is consumed on the next
physics frame, where the printer runs (`_physics_process`, 60 Hz), so timing does not depend on the
frame rate. In a list, up and down move the cursor, interact picks, cancel gives the cancel value
(nothing when it is negative); a row selects itself when pointed at and picks itself when clicked.

A box with `hold` does not close on the last press: it counts it (`presses`, signal `pressed`) so
its owner decides (the script commands `msgbox`, `waitbuttonpress`).

## The map under the box

`TGameScreens` shows screens in one `TesseraScreenHost` whose viewport is opaque and whose
letterbox is painted, so by itself a screen that is not opaque still hides the map. While a message
box is open with no opaque screen under it, `TMessageScreen._show_world` makes the host's viewport
transparent and its letterbox colour transparent, and restores both when it closes. This belongs in
`TGameScreens._refresh_visibility` (transparent whenever no visible screen is opaque); it lives
here only because the screens folder was not this work's to edit.

## Text

`TMessage.format(text)`: a text that is entirely a translation key (`UPPER_SNAKE` with at least one
underscore) goes through `TranslationServer`; then `{NAME}` placeholders are replaced: registered
ones (`register_placeholder`), text buffers (`set_text_var`: `STR_VAR_1`...), `{PLAYER}`
(`TMessage.player_name`, else the key `MESSAGE_PLAYER_NAME`). Unknown names stay, for the parser:
`{PAUSE N}`, `{WAIT}`/`{PAUSE_UNTIL_PRESS}`, `{COLOR NAME}`, `{SHADOW NAME}` (`DEFAULT` goes back
to the style's), with `_` accepted instead of the space. The other codes of the GBA games (`{FONT
...}`, `{PLAY_SE ...}`, `{CLEAR_TO ...}`...) are dropped; anything else in braces is printed.

`TMessageText` rounds glyph advances up to whole pixels and keeps the layout as packed arrays
(kind, code, x, line, colour, shadow), built once per text. Nothing is allocated while printing.

## Assets

`templates/pokebw2/assets/emerald/message/`: `dialog_frame.png`, `window_frame.png`,
`down_arrow.png`, `cursor.png` (the selector arrow glyph of `latin_normal.png`), converted from
pokeemerald's indexed PNGs with palette index 0 made transparent and the dialogue palette applied
to the arrow and cursor. The converter was a one-off script and is not in the repository. A game
project has them at `res://assets/emerald/message/`; inside the Tessera repository they are read
from the template folder (`TBw2MessageStyle.ASSET_DIRS`). `addons/tessera_runtime/message/arrow.png`
and `cursor.png` are plain shapes drawn for the default style.

## Not done

- A name tag, portraits, the DS speech balloons with a tail and windows that open growing.
- Auto-scroll mode (`gTextFlags.autoScroll`) and keypad icons in text.
- Sign-style frames: `msgbox(..., MSGBOX_SIGN)` uses a style registered as `sign` when there is
  one, else the default.
