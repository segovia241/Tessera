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
the stick clicks when your game uses them. **Pad Radius**, **Stick Radius**, **Button Radius**,
**Small Button Radius**, **Margin**, **Spacing** and **Opacity** set its size and look.
