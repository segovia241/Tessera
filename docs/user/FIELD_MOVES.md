# Field moves

In a Pokémon project the party's Pokémon clear the way on the map: Cut cuts down a tree, Rock Smash
breaks a rock, Strength pushes boulders, Surf rides on water (`SURF.md`) and Waterfall climbs a
waterfall.

## Who uses them

A Pokémon in the party that knows the move (an Egg does not count). With the game flag
`FLAG_FIELD_MOVES_WITHOUT_LEARNING` on, a Pokémon that could learn it is enough: it does not take
one of its four moves. The flag is off by default (as in Black 2 and White 2) and on in projects made
from the Kuronia template. Change it with the project setting
`tessera/flags/FLAG_FIELD_MOVES_WITHOUT_LEARNING` (`FLAGS.md`).

No badge is needed, as in Black 2 and White 2. To ask for one, set it from a script of the game:
`TBw2FieldMoves.required_flags["cut"] = "FLAG_BADGE01_GET"`.

## Placing the obstacles

In the map editor, **Add event**, then in the Events tab choose the kind:

- **Tree for Cut**, **Rock for Rock Smash**, **Boulder for Strength**. A character left without a
  sheet wears the game's: B2W2's tree, Emerald's rock and boulder in a Pokémon project, Kuronia's own
  rocks in a Kuronia project. Change them with the project settings
  `tessera/field/obstacle_sheets/cut_tree`, `rock_smash` and `strength_boulder`, or give one
  character its own sheet.

Make the character stand still (walking area 0). A tree or a rock that is cleared comes back when the
player enters the map again; give the event a flag to make it stay gone.

A waterfall is painted in the Collision tab with the behavior **waterfall**, from the bottom of the
falls to its top, on water tiles that look like a waterfall.

## Playing

- Face the tree, rock or boulder and press A. Without a Pokémon for the move the game only says what
  it is; with one it asks, then "<Pokémon> used Cut!", the player raises a Poké Ball, the cut-in
  shows the Pokémon, and the tree or rock goes.
- After Strength, walk into a boulder to push it one cell. It stays on until you leave the map.
- Surfing below a waterfall, face it and press A to climb it. Swimming onto it from above takes you
  down.
- In the party menu (Pokémon in the Start menu, choose a Pokémon) the field moves it has learned are
  listed under Summary; one it only could learn is not (use it facing the obstacle instead).
  Choosing one uses it where you stand, without the question.
