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

## Credits

The entry frames are Black 2 / White 2's start menu frames, extracted by NoomEngine.
