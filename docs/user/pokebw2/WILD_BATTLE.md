# Wild battles

When a wild Pokémon appears in tall grass or on the water, the battle opens over the map with your
party as it is: the HP, status problems and PP your Pokémon have now. What happens in the battle
stays: damage, used PP, experience, new levels and moves.

## In battle

- **Fight**: choose a move.
- **Bag**: Poké Balls and medicine. A Ball can only be thrown when one wild Pokémon is standing;
  medicine asks which Pokémon to use it on. Using an item takes your turn.
- **Pokémon**: switch.
- **Run**: escape as in Black 2 / White 2: always when your Pokémon is faster, otherwise the
  chance grows with every failed try. A Smoke Ball or Run Away always escapes; some Pokémon and
  moves keep you from running.

Catching follows Black 2 / White 2's formula (HP left, status, Ball). The caught Pokémon joins the
party, or a PC box when the party is full, and you can give it a nickname.

## Losing

When every Pokémon faints you lose some money (more with more badges and a higher level), black
out and wake up at the last place where your party was healed, with the party healed. Make a nurse
heal with the script special `HealPlayerParty` (it also records the place), or record a place with
`setrespawn`.

## Trying it

Debug menu → Pokémon → Wild battle: pick a species and a level, and a battle starts on the map
you are on. "Open screen" → battle → "battle · wild" starts one against a level 3 Patrat.

## For game makers

- Start a battle from code: `TBw2WildBattle.start(map, player_node, [pokemon], {"terrain": TBw2WildBattle.TERRAIN_GRASS})`
  and wait for `finished(outcome)` (`won`, `ran`, `caught`, `blacked_out`). Context keys:
  `can_run`, `environment` (`grass`, `dark_grass`, `water`, `cave`), `music` (an AudioStream).
- `TBw2WildBattle.default_music`: the music of every wild battle that brings none.
- The other sounds of a wild battle are static properties of `TBw2WildBattle`, set from any script
  (for instance a `tessera_boot.gd` of your own: `TBw2WildBattle.escape_sound = load("res://...")`):
  `victory_music` (after a win or a catch; a battle's context `victory_music` overrides it),
  `capture_fanfare` (plays in place of the music as "Gotcha!" starts; the victory music follows
  when it ends), `level_up_fanfare` (over the paused music), `escape_sound` (once "Got away
  safely!" is written). Set one to `null` to play nothing there. The hit, Ball and fainting sounds
  are in the battle scene: see [BATTLE_SCENE.md](BATTLE_SCENE.md).
- The screen is `battle` (`addons/tessera_pokebw2/screens/battle/bw2_battle_screen.tscn`); its
  `environments` set the backdrop's colours per environment.
