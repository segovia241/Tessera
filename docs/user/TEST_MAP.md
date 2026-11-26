# The test map

A Pokémon map with a station for every system Tessera has so far: talk to each sign and person to
try it. It comes with every Pokémon project (`res://maps/test_map.tscn`, scripts in
`res://maps/test_map.pks`) and is one of Tessera's demos.

## How to get there

| Where | How |
|---|---|
| Tessera | Demos → **Test map** → *Test map* plays it inside Tessera; *Ciudad Petalia* starts in Petalburg City, where the door of the house beside the big west pond leads to it. *Open as a project* makes a project that starts on it |
| A Pokémon project | New Game, then the debug menu (F6, or X → Debug) → **Go to the test map**. **Go to a map** lists every map of `res://maps` |
| The Emerald maps | In Petalburg City the door of the house beside the big west pond (`warp_0`) leads to the test map's house door, and back |

The debug menu is there in debug builds (playing from Godot, debug exports, demos); release
exports keep it only with the project setting `tessera/debug/menu`. New Game still starts on
`tessera/game/start` (the demo meadow); the test map is not in a player's way.

## Stations

First row, from the left (in front of the house):

| Station | What it shows |
|---|---|
| Sign: welcome | What the map is |
| Sign: debug keys | F6 debug menu (Open a screen, Flags, party and bag editing, Go to a map), X in-game menu |
| Sign: multiplayer | How to try two players on one computer: `--host`, and `--join=127.0.0.1 --look=res://assets/bw2/characters/rosa.png` to play as Rosa (`MULTIPLAYER.md`). The test map is in every Emerald map's shared maps |
| Scientist: reset | Clears the badge, Surf, the nurse's gift and the item balls, and the season goes back to the clock's |
| Nurse | Gives Marill (knows Surf), Pikachu and Eevee (`givemon`, `teachmove`), once |
| Sign: followers | The first party Pokémon walks behind you; X → Options → *Pokémon following* sets 0 to 6 |
| Bianca | Asks to come along: Yes makes her the companion (`actorpairset`, persistent: she follows through doors and into Petalburg) |
| Hiker | Ends the pairing (`actorpairend`): she stays where she stands |

Second row, screens (each person opens one with `openscreen`): party, summary, bag, options, save,
title menu (asks first: Continue loads the save, New Game starts over), boy or girl.

Third row: the player's name (`nameplayer`), the first Pokémon's nickname (`ChangePokemonNickname`),
a PC box name kept in the saved text `TEXT_TESTMAP_BOX` (`namebox`), messages (Yes/No, a list of
three colours, the choice kept with `setstringvar` and shown with `{TEXT_TESTMAP_COLOR}`), the place
name banner (`placename`), seasons (show the season banner, go back one season so the next
arrival through the door shows the banners, or follow the clock again) and the clerk, who gives a
TM, the Bicycle and two Super Potions (`giveitem`: the player holds each item up).

Fourth row: three item balls (Potion, 3 Poké Balls, 2 Oran Berries, `finditem`).

East side:

| Station | What it shows |
|---|---|
| Pond and the gym leader | The first time the map starts, its map script turns `FLAG_CAN_SURF` off: face the water and press A, nothing happens. The leader gives the Basic Badge and turns it on; then Surf is offered, with the HM pose and the cut-in. Talk to him again to give the badge back. Surfing on the pond meets Petalburg City's water Pokémon (Marill), with the water transition |
| Sign: tall grass | The tall grass patch: walking in it meets Route 102's wild Pokémon (table `test_map`, rate 1), with B2W2's transition. The battle is a placeholder for now: it ends at once. F6 → **Wild encounters** starts one now, turns them off or lists the table (`WILD_ENCOUNTERS.md`) |
| Sign: ledge | Walk down over the ledge to jump |
| Sign: data layers | The pale strip is ice painted only on the `Behavior` layer; walls and heights are the `Collision` layer. Turn on *Show Collision Overlay* on the map node in the editor to see both |

Arriving through the door (from Petalburg) shows the place name banner, and the season banner first
when the world's season is behind the clock's (the map is a seasonal exterior).

## Changing it

The map is a scene like any other: edit it in Godot. Its scripts are `test_map.pks`
(`SCRIPTING.md`); its texts are translation keys (`TESTMAP_*`) of the Pokémon module. To remove it,
delete `maps/test_map.tscn` and `maps/test_map.pks`, and empty the Petalburg house door's
*Target Map*.
