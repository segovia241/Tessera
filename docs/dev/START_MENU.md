# In-game menu

The menu the `menu` game action (X) opens on the map: screen id `start_menu`. How the player
opens it and the registry of entries are in `GAME_SHELL.md` (The in-game menu, `TStartMenu`).
Code: `addons/tessera_runtime/screens/start_menu/` (plain scene and the scripts),
`addons/tessera_pokebw2/screens/start_menu/` (the Black 2 / White 2 scene). Tests:
`tests/ui/test_start_menu.gd` (whatever scene the id opens), `tests/pokebw2/test_items.gd` (the
B2W2 scene opened from a map). Captures: `tests/ui/scene_lib/capture_bag.gd` (`menu*.png`,
`plain_menu.png`). Guide for game makers: `docs/user/START_MENU.md`.

## Scripts

- `TStartMenuScreen` (extends `TCursorScreen`, not opaque): lists `TStartMenu.entries()` under
  `rows`, one `entry_scene` each. Pad or click chooses; an entry opens its screen (the menu
  comes back when it closes, rebuilt and on the same entry) or calls its action. X or B close it.
  While an entry blinks, input is ignored. A row clicked or touched, a shortcut button and a
  shortcut's game action play `choose_sound` as A does (before 2026-12-06 only the pad sounded).
  `entry_flags` (entry id to a game flag) hides an entry while its flag is off: its row, its
  shortcut, its button and its hint (`is_shown(entry)`, `is_entry_shown(id)`); an entry not named
  shows as before. The template's scenes name none; Kuronia's names `FLAG_SYS_POKEMON_GET`,
  `FLAG_SYS_POKEDEX_GET`, `FLAG_SYS_DEXNAV_GET`, `FLAG_SYS_TOWN_MAP_GET`, `FLAG_SYS_PC_GET` and
  `FLAG_SYS_LINK_GET` (`docs/dev/FLAGS.md`).
- `TStartMenuEntryRow` (extends `Control`): `button`, `title_label`, `icon_rect` (the entry's
  `icon`), `selected_frame` (shown while selected; without it the screen's `cursor` marks the
  entry), `blink_frame`, `blink_count` (2), `blink_seconds` (0.06). When `blink_frame` is set,
  choosing the entry shows and hides it `blink_count` times before acting, as B2W2 and NoomEngine
  do.

Entries and orders: party 20 (module), bag 30, options 90, debug 100 (debug runs only). Save (80)
and the Pokédex (10) come with their systems.

## The module's scene

`bw2_start_menu_screen.tscn`, registered for `start_menu` by
`addons/tessera_pokebw2/screens/start_menu/tessera_boot.gd`; module boots run after the runtime's,
so it replaces the plain one. Same scripts, other design, in the battle's pbs style
(`battle/scene/battle_theme.tres`, the theme of the battle's menus and bag):

- A `Stage` of 320x180 drawn at 2x, with a `Shade` over the whole map (dark, 55 %).
- `Stage/Rows`: a grid of two columns at 8,8 (304x128, 4 apart both ways) of
  `bw2_start_menu_plate.tscn`, one per entry (`entry_scene`): a 150x40 plate (`Frame`, theme type
  `BattlePbsPlate`), `Selected` (`BattlePbsPlateLit`, the yellow frame) shown while selected,
  `Blink` (`BattlePbsPlatePressed`) for the blink when chosen, the title centred (`BattleBoxName`)
  and an `Icon` left hidden (the entries have no icons). Six entries fill three rows; a seventh
  would go past the band (there is no scrolling).
- `Stage/Info`: the bottom band (0,144, 320x36, `BattlePbsBand`) with `Description` (the selected
  entry's `START_MENU_DESC_<ID>` or `START_MENU_PROMPT`, at 16, 184 wide), the `Shortcuts` pills
  (below) and `Back` (a `BattlePbsPill` that closes the menu by touch).

The older `bw2_start_menu_entry.tscn` and `bw2_start_menu_theme.tres` (B2W2's item frames in a
column on the right) are no longer used by the scene; they stay in the folder.

## Boxes and Zones pills (not in B2W2)

The bottom band (`Stage/Info`) has two small pills between the description and Back, in
`Stage/Info/Shortcuts` (a VBoxContainer: one pill is centred when the other hides), each with its
key at the right (`shortcut_button_keys`):

- **Cajas Y** (`Boxes`): opens PC Storage (screen `box`) from the menu, by touch or with Y
  (`box_mode`). It is the scene's own entry `box` (`own_entries`, title `BW2_BOXES_SHORT`), always
  shown. The owner asked for it (2026-12-06), as Kuronia's menu has it. B2W2 opens the boxes only
  from a Pokémon Center's PC.
- **Zonas L** (`Zones`): the capture zones of a locke (`docs/dev/pokebw2/CHALLENGE.md`), shown only
  while the Nuzlocke is on; L is `page_previous`.

To get B2W2's menu back, delete the pill's node and its id from the scene's `shortcuts`,
`shortcut_buttons`, `shortcut_button_keys` (and, for the boxes, `own_entries`): the script's
defaults are empty, which is B2W2's behaviour. The description keeps 184 px, enough for the longest
one ("Herramientas para probar el juego.", 180) on one line.

## The Connect entry

`addons/tessera_pokebw2/screens/link/tessera_boot.gd` adds **Connect** (`link`, order 85) with
`visible_when = TBw2LinkScreen.available` (the current map has a `TesseraNetwork`). An entry's
`visible_when` is kept in a static registry until the game quits: give it a static function, never
a lambda (a lambda kept there corrupts memory when the game closes).

`TBw2LinkScreen` (`bw2_link_screen.tscn`, the Options screen's art) has an offline page (open a
room, open an internet room, the rooms heard by `TNetLanBeacon`, one `bw2_link_row.tscn` each,
**Code**, which asks for a room code, and **Address**, which asks for an address, both with
`name_input` and its `upper` page that has the digits) and a room page (room name, how others join:
the room code, or `TesseraNetwork.lan_address()` plus the public address when UPnP opened the port,
or the address joined; and the players). The internet row and **Code** show only when the game has
the WebRTC plugin. While joining, **Leave** reads **Cancel**. Before hosting or joining it gives the network the save's player name and the player's
sheet path (`player_appearance`). Black 2 / White 2 connect through the C-Gear and the Union Room;
this screen is Tessera's own.

A scene can put a **hub** in front of the offline page (`hub_page`, Kuronia's C-Gear does): the
screen opens on the hub, whose buttons are `lan_button` (opens `lan_page`: open a room and the rooms
heard), `internet_button` (opens `internet_page`: internet room and code), `join_button` (asks for
the address at once) and, optional, `hub_close_button` (closes the screen). Without the WebRTC
plugin the internet rows are unavailable (`TBw2LinkRow.set_enabled(false)`: `unavailable`, its
`disabled_frame` shown, still reached by the cursor; pressing it only plays `refuse_sound`) and
`codes_unavailable` shows a sentence for the player. In a section, B and `back_button` go back to the
hub with that section's button selected; on the hub B closes. While online or connecting
`back_button` hides when there is a `leave_button`: the room has one way back.
`menu_frame` shows with every page but the hub (the sections' header and return button). Each
`TBw2LinkRow` can carry a `hint` key, shown in `hint_label` while it is selected, and a
`disabled_frame`. `online_icons` / `offline_icons` follow the connection. Without `hub_page` the
screen is the module's, unchanged. A list (`rooms`, `players`) inside a `ScrollContainer` scrolls
to the selected row.

**Panel** (group Panel): `panel` slides in from `slide_offset` to its place in the scene in
`slide_time` (0.25 s, cubic ease-out) when the screen opens, and back out (ease-in) before it closes
(`leave()`; B on the hub, the field button, L). The screen sets `pauses_field` (`TGameScreen`): while
it is open `TGameScreens.field_paused()` is true, `TesseraMap.tick` sets `TWorld.others_paused`
(actors other than the players run no controller and no component), and `TBw2WildOverworld` neither
ticks nor starts a battle. `TBw2Encounters.is_blocked` already stops encounters while a screen is
open. Kuronia's C-Gear is such a panel (addons/tessera_kuronia/README.md).

**Sounds** (group Sounds, each optional): `open_sound` / `close_sound` (the slide), `move_sound`,
`section_sound` (a hub button), `button_sound` (any other row, a room), `back_sound` (return, B,
Leave), `refuse_sound` (an unavailable row, a failed host or join, a connection lost, a wrong
code), `linked_sound` (the room open, a player joining), `player_left_sound`. Kuronia gives
pokebw2's C-Gear and IR menu sounds (the table in its README). The address and code keyboards are
the name input screen, with its own sounds and a touch **Back** button (`cancel_button`, shown when
cancelling is allowed).

**The field shortcut**: `TBw2LinkShortcut` (a `CanvasLayer` on the root, added by the module's boot
when the project setting `tessera/link/shortcut_scene` names its scene; none by default) opens
`link` in one press: the action `link_screen` (L by default, in the controls menu) or its `button`,
only when `can_open()` (no screen open, the current map has a network, its players stand free,
`required_flag` set in the save when one is asked). A press while walking waits for the end of the
step (checked in `_physics_process` before the map's tick); a bump into a wall counts as standing.
The button shows while the shortcut is available and while its screen is on top, where it (or L)
closes the screen with `leave()`. Kuronia sets it.
Test: `tests/ui/test_link_screen.gd` (the module's scene, the hub, the panel's slide, a room on
the local network found and joined from the list, a room opened and joined by a second game in the
same process, one way back in the room, every sound by pad and by touch, the keyboard's Back
button, the frozen field, the shortcut opening and closing).

## Differences from NoomEngine and Black 2 / White 2

- B2W2's menu on the map is a grid of six big icons (Pokémon, Pokédex, Bag, Trainer card, Save,
  Options) on the touch screen. Those icons are not extracted; the entries are pbs plates in two
  columns, with their names and no icons.
- Not ported: the scrolling list for many entries. The sounds are B2W2's (`open1`, `close1`,
  `select1`, `decide1`).
