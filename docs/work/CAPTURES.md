# Test battles and their images

A test battle must look and behave as the game does from New Game on, so it is played:

- in a game project made by Tessera, never in this repository (its `project.godot` is the app's:
  another screen size and no touch pad autoload). The test project is
  `~/.cache/tessera_tests/test_game/TestGame`, made from the Pokémon template with
  `~/Documents/GitHub/TesseraTestKit/test_game/create.gd` and imported once. A project is a copy: after a
  change, copy the changed files into it;
- on a map of that project (for instance `res://maps/route_101.tscn`), never on a test map of
  `tests/fixtures`;
- the way the debug menu's wild battle is: `TBw2WildBattle.start` on the map, which opens the
  screen `battle` (`TBw2BattleScreen`) with the background and platforms of the place. Never
  `battle_scene.tscn` on its own: it shows the scene's sample background and platforms.

When images of it are wanted, they are taken this way:

1. A script outside the repository, in `~/.cache/tessera_tests/<name>/`, that extends `SceneTree`:
   - starts a new game, puts the Pokémon asked for in the party, opens the map and starts the
     battle against the wild Pokémon asked for with `TBw2WildBattle.start`;
   - plays it through the scene's menus (`command_menu`, `move_menu`) at the normal speed;
   - saves `root.get_texture().get_image()` as a PNG at the moments asked for: on entering, once
     the command menu is open and the HP boxes have slid in; at the end, on the battle's last
     message, before the screen closes.
2. It runs in a window on the desktop, with the memory limit of RAM.md:
   `tests/godot_slot.sh systemd-run --user --scope -q -p MemoryMax=1500M -p MemorySwapMax=0 -- timeout 400 godot --fixed-fps 60 --path ~/.cache/tessera_tests/test_game/TestGame --resolution 1280x720 --position 0,0 -s <script> -- <output folder>`
3. Every image is looked at before it is shown, then sent to the owner.

The script of the first one, Charizard level 5 against Charizard level 5, is
`~/Documents/GitHub/TesseraTestKit/captures/charizard_duel/duel.gd`.
