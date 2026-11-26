# The message box

The box at the bottom of the screen that prints what characters say and asks questions. Event
scripts use it with `msgbox`, `message`, `yesnobox` and `multichoice` (see `SCRIPTING.md`); code
uses `TMessage`.

## How it behaves

- Text is printed letter by letter at the speed of the player's options (slow, medium, fast).
- Pressing A or B while it prints, and then holding it, prints faster.
- When the window is full, or at the end of a page, a bouncing arrow shows and the box waits: A, B,
  or a click or tap anywhere, moves on. A full window scrolls up one line.
- At the end of the text the next press closes the box.
- Yes/No and lists: up and down move the cursor, A picks, B cancels (answers No); or click the
  option.

## Writing text

| Write | Result |
|---|---|
| `\n` (or `\l`) | new line |
| `\p`, or an empty line | new page: the box waits, then clears |
| `{PAUSE 30}` | waits 30 frames (60 per second) |
| `{WAIT}` | waits for a press |
| `{COLOR RED}`, `{SHADOW LIGHT_RED}` | colour of the letters and of their shadow, from here on |
| `{COLOR DEFAULT}`, `{SHADOW DEFAULT}` | back to the box's colours |
| `{PLAYER}` | the player's name |
| `{STR_VAR_1}`, `{STR_VAR_2}`, `{STR_VAR_3}` | what a script stored with `bufferstring`... |

Colour names: `DARK_GRAY`, `LIGHT_GRAY`, `WHITE`, `RED`, `LIGHT_RED`, `GREEN`, `LIGHT_GREEN`,
`BLUE`, `LIGHT_BLUE` (a style can add or change them). Long lines are broken between words by
themselves; you only need `\n` where you want a break.

**Translations.** A text that is exactly a translation key of your game (`GAME_NPC_GUARD_HELLO`) is
shown translated, so a game in several languages writes keys instead of sentences. See
`TRANSLATIONS.md`.

## From code

```gdscript
await TMessage.show(get_tree(), "Hello, {PLAYER}!")
if await TMessage.ask(get_tree(), "Save the game?"):
	...
var picked: int = await TMessage.choose(get_tree(), "Which one?", PackedStringArray(["Water", "Fire", "Grass"]), 0, -1)
```

`ask` returns true for Yes. `choose` returns the index picked; the last argument is what cancel
returns (a negative number makes cancel do nothing). `TMessage.player_name = "Noa"` sets the name
`{PLAYER}` shows; `TMessage.register_placeholder("RIVAL", callable)` adds `{RIVAL}`.

## Restyling it

There are two things to change, and you can change either without touching code.

### The style: frames, font, colours, speed, sounds

A style is a `TMessageStyle` resource. Create one (FileSystem dock, right click > *Create New* >
*Resource* > `TMessageStyle`), or duplicate `addons/tessera_runtime/message/default_style.tres`,
and edit it in the inspector:

| Group | Fields |
|---|---|
| Frame | `frame` and `choice_frame` (tile sheets: corners and edges around a centre tile), their margins in texture pixels, `pixel_scale`; `fill_color`, `border_color`, `border_width` for a flat box without a texture |
| Text | `font`, `font_size`, `line_height`, `letter_spacing`, `text_offset`, `text_color`, `shadow_color`, `shadow_offset`, `colors` |
| Arrow and cursor | `arrow`, `arrow_offsets` (the bounce), `arrow_step_frames`, `cursor` |
| Speed | `char_frames` (frames after each letter for slow, medium, fast), `scroll_pixels` |
| Sounds | `advance_sound`, `cursor_sound`, `select_sound`, `letter_sound` |

Then tell the game to use it: *Project > Project Settings*, add the setting
`tessera/message/style` with the path of your `.tres`. The box shows as many lines as fit: its
text area divided by `line_height`. Use a pixel font only at whole multiples of its native size.

A Pokémon project starts with Emerald's frame and the Power Green font; a plain project with a flat
box and the theme's font.

To use another style for some messages only, register it by name at startup
(`TMessage.register_style(&"shout", preload("res://styles/shout.tres"))`) and switch in a script
with `msgstyle("shout")` ... `msgstyle("")`. A style registered as `sign` is used by
`msgbox(..., MSGBOX_SIGN)`.

### The scene: where things are

The box is the scene `addons/tessera_runtime/message/message_screen.tscn`, designed at 640x360.
Duplicate it into your project, move or resize `Frame`, `Arrow`, `ChoiceFrame`, change the sound
players, and point the screen at your copy: project setting `tessera/screens/message` with the
path of your scene. Keep the root's exported properties pointing at your nodes. One row of a list
is `message_choice.tscn` (the `choice_scene` property of the root).

- `arrow_follows_text` off keeps the arrow where you placed it instead of after the last letter.
- `tap_advances` off stops clicks and taps from moving the text on.
