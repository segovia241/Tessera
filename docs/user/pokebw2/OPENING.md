# The opening (Pokémon template)

A new project made from the Pokémon template plays Emerald's opening with B2W2's professor:

1. **Title → menu**: with no save the menu has New Game and Options only. New Game opens Professor
   Juniper's introduction (`docs/dev/pokebw2/INTRO.md`): gender (the variable `player_gender`, 0 boy
   and 1 girl) and name.
2. **The truck** (`maps/inside_of_truck`): `executetrucksequence` (Emerald's `ExecuteTruckSequence`)
   keeps the player still while the truck drives (the view bobs), fades in, brakes (the view pans)
   and stops; the door opens and the player can walk out to Littleroot (`TruckExit`).
3. **Littleroot**: on arrival (`VAR_LITTLEROOT_INTRO_STATE` 1, a frame script) the player jumps off,
   Mom comes out of the house, talks and both go in.
4. **The house**: Mom sends the player upstairs (state 4). While it is 4, the cells before the door
   (`StayInside`, a script trigger) stop the player: "Aren't you interested in seeing your very own
   room?". Entering the room upstairs sets `FLAG_VISITED_OWN_ROOM` and state 5. Coming down runs
   Mom's TV event (state 6); then the player is free.
5. **The lab**: the aide and three Poké Balls (Snivy, Tepig, Oshawott). Picking one gives it
   (`FLAG_RECEIVED_STARTER`); the others stay for other trainers.
6. **Route 101 → Oldale**: wild Pokémon (Emerald's Route 101 table) can be fought but not caught: the
   bag has no Balls, and Oldale's mart does not sell them yet.
7. **The Poké Balls event**: back at the lab after visiting Oldale (`FLAG_VISITED_OLDALE`, set by
   Oldale's map script), the aide gives 5 Poké Balls and sets `FLAG_ADVENTURE_STARTED`. From then on
   Oldale's mart sells Poké Balls.

## Marts that grow with the story

`pokemart(OLDALE_MART)` sells the mart `OLDALE_MART` of the game's `data/marts.json`:

```json
{"OLDALE_MART": {"name": "Oldale Town Mart", "items": [
  {"item": "pokeball", "flag": "FLAG_ADVENTURE_STARTED"},
  {"item": "potion"},
  {"item": "superpotion", "badges": 1}
]}}
```

Each item is on sale only while its `flag` is set (when it has one) and the player has at least its
`badges` (when it says). So a mart adds items as the story sets flags or the player wins badges, and
each mart has its own list. They are edited in Tessera's **Marts** tab (next to Wild Pokémon in the
map editor; it edits the whole project's marts): pick a mart or add one by its id, its name, and each
item with the flag it needs (empty: always on sale) and its badges. Changes are saved at once. A script can still pass a
`mart Name { ... }` block of its own file, `BADGE` (B2W2's Poké Mart counter by badges) or a number
(B2W2's other shops).

## The test woods

A scientist stands in the truck (`WoodsGuide`, script `InsideOfTruck_WoodsGuide`): talking to him
asks whether to go to Petalburg Woods to test wild Pokémon and trainers. Yes, the first time, gives
Snivy, Tepig and Oshawott at level 10, 10 Poké Balls and 5 Potions (`FLAG_WOODS_TEST_TEAM`); then
the player warps to the woods' south entrance (`TestArrival`). See "Petalburg Woods" in
`EMERALD_MAPS.md`. It is a test shortcut: remove the guide from the truck for a real game.

## Remaking the maps

The maps are Emerald's, converted with `tools/templates/make_emerald_map2d.gd` (tilesets made with
NoomEngine's `tools/emerald/convert_emerald_tileset.py`) and wired by
`tools/pokebw2/build_opening_maps.gd`, both run in a project made from the template. Mom's sprite is
pokebw2's actor 251; the truck and the moving boxes are Emerald's.
