# Surf

Players can ride on water. Paint the water with the `water` behavior (see `MAPS_AND_COLLISION.md`):
nobody walks into it, and a surfing player only moves on it.

## In a Pokémon project

Stand in front of water and press the interact button (A). If a Pokémon in the party knows Surf (an
Egg does not count), the game asks "The water is a deep blue... Would you like to surf on it?". Yes:
"<Pokémon> used Surf!", the player raises a Poké Ball, the cut-in shows the Pokémon (the screen
flashes white, a band crosses the screen with the Pokémon), a Pokémon appears on the water and the
player hops on (`FIELD_ANIMATIONS.md`). Walk toward land to hop off. As in Black 2 and White 2 no badge is needed: the game flag `FLAG_CAN_SURF` starts on.
To make Surf wait for a badge or an event, turn its default off with the project setting
`tessera/flags/FLAG_CAN_SURF` and `setflag(FLAG_CAN_SURF)` from the script that gives it (example
in `FLAGS.md`).

While surfing the player moves at running speed, cannot jump ledges, and the Pokémon that follow
the player hide until it lands. Holding the run button does nothing, as in Black 2 and White 2,
unless the game flag `FLAG_SURF_RUN` is on (`tessera/flags/FLAG_SURF_RUN`, on in Kuronia projects):
then it surfs twice as fast while the button is held.

Saving while surfing keeps it, as in Black 2 and White 2: **Continue** puts the player back on the
same water, surfing, with the followers still hidden.

You can start where:

- the player stands on ground at elevation 3 (or at the water's own elevation) and faces water that
  is not blocked and has nobody on it.

You land where:

- the land is at the water's elevation or at 3, is not blocked and has nobody on it.

The debug menu has **Surf here**: it puts the player on the nearest water, already surfing, or
back on the nearest land.

## In your own game

Without the Pokémon module nothing asks: call `TSurf.start(player)` from your own code when you want
the player to get on the water (for example after a choice in a script), and register your own
question with `TSurf.set_asker(func(player): ...)`.

## Art

- **Surf sheet**: what the player looks like on the water. Put `<sheet name>_surf.png` beside the
  walking sheet (`nate.png` → `nate_surf.png`) or set **Surf Sheet** in the player's inspector
  (group Surf). Layout: `CHARACTER_SHEETS.md`.
- **Surf Mount**: what the player rides, 3 frames side by side (down, up, left). Empty uses the
  game's default; Pokémon projects ride a Pokémon.

Pokémon projects include Nate and Rosa with their surf sheets in `assets/bw2/characters/`.

## Multiplayer

Other players see you surf with your own surf sheet, and your followers hide for them too. To try it
with Rosa as the second player, see `MULTIPLAYER.md` (`--look=`).
