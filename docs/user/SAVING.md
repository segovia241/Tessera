# Saving the game

Tessera games save the player's progress in save slots. A new project has one slot, like the DS
games. For more, set **Project Settings → tessera/save/slots**.

## What is saved

- Story flags and variables your game sets.
- Where the player stands: map, tile, facing.
- Play time (it stops counting at 999:59:59).
- Anything a module adds, for example the party and bag of the Pokémon module.

Map flags (flags that only last while you are on a map) are not saved: they reset each time a map
starts.

## Using it from a script

```gdscript
TSave.state().set_flag(&"met_professor")
TSave.state().set_var(&"money", 3000)

TSave.save_game(map)                    # save where the player stands
if TSave.has_save():
	TSave.continue_game(get_tree())     # load and go back to the saved map and tile
TSave.new_game()                        # start over
```

`TSave.slot_info()` gives the save time and a short summary of each part (play time, map) for a
Continue screen, without loading the save.

## Safety

- Every save keeps the previous one as a backup. If the save file gets damaged (for example the
  phone turned off while saving), the game loads the backup.
- A save from an older version of your game still loads. A save from a newer version is refused
  and nothing changes.
- A save made with the Pokémon module also loads in a build without it, and the Pokémon data is
  kept for when the module is back.

Save files are in the game's user folder (`user://saves/`).
