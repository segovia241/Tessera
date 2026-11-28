# Controls

Every Tessera game is played with one virtual controller shaped like a Nintendo Switch controller.
The keyboard, any gamepad and the on-screen touch pad all press the buttons of that controller, so a
game works the same with each of them, and players can change which key or gamepad button presses
which controller button.

## The buttons

| Button | Input Map action |
|---|---|
| A, B, X, Y | `pad_a`, `pad_b`, `pad_x`, `pad_y` |
| L, R, ZL, ZR | `pad_l`, `pad_r`, `pad_zl`, `pad_zr` |
| + and − | `pad_plus`, `pad_minus` |
| L stick click, R stick click | `pad_lstick_click`, `pad_rstick_click` |
| D-pad ↑ ↓ ← → | `pad_dpad_up`, `pad_dpad_down`, `pad_dpad_left`, `pad_dpad_right` |
| L stick ↑ ↓ ← → | `pad_lstick_up`, `pad_lstick_down`, `pad_lstick_left`, `pad_lstick_right` |
| R stick ↑ ↓ ← → | `pad_rstick_up`, `pad_rstick_down`, `pad_rstick_left`, `pad_rstick_right` |

Home and Capture are not part of it: on a Switch they belong to the system, not to games.

## Default keyboard

| Button | Keys |
|---|---|
| A | X, Enter |
| B | Z, Backspace |
| X | C |
| Y | V |
| L / R | Q / E |
| ZL / ZR | 1 / 3 |
| + | Escape |
| − | Tab, M |
| L stick click / R stick click | F / G |
| D-pad | Arrow keys |
| L stick | W A S D |
| R stick | I J K L |

Keys are matched by their position, so on an AZERTY keyboard the left stick is Z Q S D. In menus
built with Godot controls the arrow keys, Enter and Escape also work as usual (`ui_*` actions).

## Default gamepad

| Button | Switch | Xbox | PlayStation |
|---|---|---|---|
| A | A | B | Circle |
| B | B | A | Cross |
| X | X | Y | Triangle |
| Y | Y | X | Square |
| L / R | L / R | LB / RB | L1 / R1 |
| ZL / ZR | ZL / ZR | LT / RT | L2 / R2 |
| + | + | Start (Menu) | Options |
| − | − | Back (View) | Select / Create |
| Stick clicks | stick clicks | LS / RS | L3 / R3 |
| D-pad and sticks | same | same | same |

This is the **Nintendo** layout (the default): the buttons are in the places a Switch controller
has them, so A is the right face button on every gamepad. Games can choose the **Xbox (positional)**
layout instead with the project setting `tessera/input/joypad_layout` = `"POSITIONAL_XBOX"`; then A
is the bottom face button (Xbox A, PlayStation Cross) and B, X, Y follow. Players can also switch
layout for themselves; their choice is saved with their bindings.

## Game actions

Games do not read keys or gamepad buttons, they read game actions. Each game action is a list of
controller buttons and is pressed when any of them is pressed.

| Game action | Buttons | Used for |
|---|---|---|
| `move_up`, `move_down`, `move_left`, `move_right` | D-pad and L stick | walking |
| `interact` | A | talking, checking things |
| `cancel` | B | closing, going back |
| `run` | B (hold) | running while walking |
| `menu` | X | the game's menu |
| `pause` | + | pausing |
| `multiplayer_menu` | − | the multiplayer menu |

In scripts:

```gdscript
if TGameInput.is_just_pressed(&"menu"):
	open_menu()
```

`TGameInput.is_pressed`, `is_just_pressed`, `is_just_released`, `strength` and `buttons` take a game
action name. Inside `_input` or `_unhandled_input`, use `TGameInput.is_event_pressed(&"pause", event)`.

### Changing a game action (game makers)

Add a project setting `tessera/input/game_actions/<name>` (Project Settings > General, with
**Advanced Settings** on, or in `project.godot`) holding an array of button labels or ids:

```
[tessera]

input/game_actions/run=["R"]
input/game_actions/interact=["A", "X"]
input/game_actions/jump=["Y"]
```

Labels are `A`, `B`, `X`, `Y`, `L`, `R`, `ZL`, `ZR`, `+` (or `PLUS`), `−` (or `-`, `MINUS`),
`DPAD_UP` ... `RSTICK_RIGHT`, or action names such as `pad_dpad_up`. A setting replaces the default
list of that action; a name that is not built in creates a new game action. Modules add their own
with `TGameInput.register(&"name", PackedInt32Array([TPad.Y]))`.

### Changing the default keys and gamepad buttons (game makers)

The `pad_*` actions are in **Project Settings > Input Map** of every new project. What you put there
is what players get by default. Each button has two keyboard slots and two gamepad slots; extra
events beyond two per kind are ignored. If a project has no `pad_*` actions, Tessera creates them with
the defaults above.

## Changing controls (players)

Players' changes are stored apart from the game, in `user://tessera_input.cfg`, so a game update
never erases them and resetting a button brings back the game's own default. From code:

```gdscript
var bindings := TInputBindings.shared()
bindings.bind(TPad.A, TInputBindings.KEYBOARD, event, 0)
bindings.save_user()
```

`events(button, kind)` lists the current keys or gamepad controls of a button,
`conflicts(event)` tells which buttons already use an event, `unbind`, `reset(button)` and
`reset_all()` undo changes, and `TInputBindings.event_text(event)` gives a readable name such as
"Z", "Enter" or "Left stick ↑".

## Touch screens

`TesseraTouchPad` draws the controller on the screen and presses the same buttons. It keeps clear of
notches and rounded corners and works in landscape and portrait. Several fingers work at once, and
everything is released when the game loses focus.

**Visible Buttons** chooses what it shows. The default is the d-pad, A, B, X, + and −. Tick a stick
direction to show that stick (for example the L stick instead of the d-pad), or L, R, ZL, ZR, Y and
the stick clicks when your game uses them; the project's **On-screen** page in Tessera sets the
default for every map. **Touch Scale** sizes everything at once (0.75, 1 or 1.35 are the S, M and L
sizes players pick in the settings menu). **Pad Radius**, **Stick Radius**, **Button Radius**,
**Small Button Radius**, **Margin**, **Spacing** and **Opacity** set its shape and look; with HD menus
they count in density-independent pixels times 2, in pixel mode in pixels of the game.

## Changing controls

### In the game: the settings menu

Add a `TesseraControlsMenu` node to the map scene (the basic template's start map already has one). Players open it
with the **pause** action (+ on the controller: Escape on a keyboard, + / Start on a gamepad) or
with the small **Settings** button in the top-left corner on touch screens. Close it with Escape,
B on a gamepad (back), the pause action again or **Close**. The player stands still while it is
open.

- **Keyboard** and **Gamepad** tabs list the 24 controller buttons, each with two slots. The drawing
  of the controller highlights the selected button; tap a button in the drawing to jump to it. L and
  R on a gamepad switch tabs.
- Choose a slot and press the new key (or gamepad button, or push a stick or trigger). Escape
  cancels; after five seconds without input nothing changes. The key you press never reaches the
  game.
- If another button already uses that key, the menu asks before **swapping** the two.
- **Reset** brings the selected button back to the game's default, **Reset all** every button.
- **Layout** (Gamepad tab) switches between Nintendo (A on the right face button) and Xbox-style
  positions (A on the bottom face button).
- The **Options** tab sets the **Language** (System follows the device), **Show on-screen controls**
  (Auto: only on touch screens, Always, Never) and their **Size** (S, M, L). Which buttons the on-screen controller shows is your choice as the game
  maker, not the player's.

Changes apply and save at once: bindings in `user://tessera_input.cfg`, touch options in
`user://tessera_touch.cfg`. Exported properties: **Toggle Action** (game action that opens the menu,
`pause`), **Show Open Button**, **Min Font Size** and **Touch Pad** (empty finds the first
`TesseraTouchPad`).

### In Tessera: the project's defaults

In the editor, the **Controls** button (gamepad icon) in the top bar opens the project's controls:

- **Buttons**: the default keys and gamepad inputs of every controller button. Click a slot and press
  the input, **Clear** empties the slot, the round arrow restores the built-in default.
- **Game actions**: which controller buttons trigger each game action (up to two).
- **Buttons**, Gamepad tab: the **Gamepad layout** players start with, Nintendo or Xbox-style
  (`tessera/input/joypad_layout`).
- **On-screen**: **In-game menus**, HD or Pixel art (`tessera/ui/render_mode`, see below), and which
  buttons the on-screen controller shows by default (`tessera/input/touch/visible_buttons`, a bit
  mask like the pad's **Visible Buttons**).

### HD or pixel-art menus

With **HD** (the default) the map still renders pixel-perfect at the game's resolution, scaled by a
whole number with no blur, while the settings and multiplayer menus and the touch pad use the full
screen resolution with sharp text and room for longer languages. On phones the touch pad sits in the
space beside (landscape) or below (portrait) the map. Your own CanvasLayer HUDs also draw at screen
resolution in HD, so size them with anchors. **Pixel art** draws everything, menus included, at the
game's resolution, like a classic handheld. Nothing in your maps needs to change either way.

**Save** checks that no input is used by two buttons, then writes the `pad_*` actions of
`project.godot`'s `[input]` section and the `tessera/input/...` settings. Everything else in the file
is kept. The file is written to a temporary copy first and then swapped in, so a failed save never
leaves a broken `project.godot`. **Revert** reloads the file.
