# The in-game menu

X on the map opens the menu (when the player stands still and no other screen is open). It lists
Pokémon (Pokémon projects), Bag, Options, and Debug while testing. Up and down pick, A opens, X
or B close; entries can be clicked or tapped. The map stays visible behind it. Closing a screen
opened from it comes back to the menu.

## Changing it

- The menu is a scene in your project (`res://screens/start_menu/`): the column of entries and
  one small scene per entry (`bw2_start_menu_entry.tscn` in Pokémon projects). Move, restyle or
  replace nodes in the Godot editor. An entry can have a frame for the selected state and one that
  blinks when it is chosen.
- Turn the menu off for a player: uncheck **Menu On Action** on the player node.
- Add an entry from a boot script (`tessera_boot.gd` in your own folder under `addons/`, with
  `static func boot() -> void`):

```gdscript
TStartMenu.register(&"card", "GAME_TRAINER_CARD", &"trainer_card", 40)
```

  It opens the screen `trainer_card` (register its scene with `TGameScreens.register`). Order
  decides the position: Pokédex 10, Pokémon 20, Bag 30, card 40, Save 80, Options 90.

## Entries the player gets later

A menu scene can hide an entry until the player has it: select the menu's root node and fill
**Entry Flags** with the entry's id and a game flag. While the flag is off the entry's row, its
shortcut button and its key do nothing and do not show. Pokémon projects define these flags (on by
default, in the debug menu's Pause menu section):

| Flag | Entry |
|---|---|
| `FLAG_SYS_POKEMON_GET` | Pokémon (the party, and the party shown beside Kuronia's menu) |
| `FLAG_SYS_POKEDEX_GET` | Pokédex |
| `FLAG_SYS_DEXNAV_GET` | DexNav |
| `FLAG_SYS_TOWN_MAP_GET` | Map |
| `FLAG_SYS_PC_GET` | PC boxes |
| `FLAG_SYS_LINK_GET` | Link |

The Pokémon template's menu names none of them, so it shows everything as before. A Kuronia project
starts with all six off: give them in your scripts as the player gets each thing,
`setflag(FLAG_SYS_POKEDEX_GET)` when the professor hands over the Pokédex. To start with one on,
set `tessera/flags/<name>` to on in the project settings (`FLAGS.md`).

Clicking or tapping an entry sounds as pressing A does.

