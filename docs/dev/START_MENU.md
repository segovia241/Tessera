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
  While an entry blinks, input is ignored.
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
so it replaces the plain one. Same scripts, other design:

- A `Stage` of 320x180 at 2x with a column of entries at the right (x 212, 104 wide, 24 high, 2
  apart); nothing else, so the map is seen around it.
- `bw2_start_menu_entry.tscn`: the frame of a B2W2 start menu item as a nine-patch (`item.png`,
  margins 12/8), `item_cursor.png` as `selected_frame`, `item_blink.png` as `blink_frame`, the
  title in Power Clear at 26 with scale 0.5, white with a grey shadow
  (`bw2_start_menu_theme.tres`, a copy of the bag's theme so the folder stands alone when it is
  copied into a game).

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

## Differences from NoomEngine and Black 2 / White 2

- NoomEngine's `start_menu` is the menu after the title screen (Continue, New Game, Mystery Gift,
  Options) over B2W2's start background; its art is what this menu reuses. Tessera's title menu
  is the screen `title_menu`. Here `start_menu` is the menu on the map.
- B2W2's menu on the map is a grid of six big icons (Pokémon, Pokédex, Bag, Trainer card, Save,
  Options) on the touch screen. Those icons are not extracted; the entries are the item frames
  of the start menu, in a column, with their names.
- Not ported: NoomEngine's NEW mark (`new.png`), the scrolling list for many entries, the
  CONTINUE panel, the sounds (select, decide, cancel).
