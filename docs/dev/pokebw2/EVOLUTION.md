# Evolution

`TBw2Evolution` (addons/tessera_pokebw2/evolution) reads when a species evolves from the Dex: each
evolution's `evo_type`, `evo_level`, `evo_item`, `evo_move`, `evo_condition` and gender.

- By level: its level reached; `levelFriendship` (friendship 220 or more); `levelHold` (holding the
  item); `levelMove` (knowing the move); "during the day" / "at night" conditions use B2W2's day
  period (`TBw2WildBattle.is_night`). An Everstone held stops it.
- By item (`useItem`): the evolution stones, used from the bag (field effect `bw2_field_20`, the item
  data's field use 20): the party screen asks for a Pokémon; one the stone does nothing to gets
  "It won't have any effect." and keeps the stone.
- Trades and the other kinds are not done.

`evolve` changes the species: a nickname equal to the old species name follows the new one, the HP
keep the damage, the ability keeps its slot, and the moves the new species learns at its level are
learned while there is room (no replacing yet).

`TBw2EvolutionScreen` is the scene: "What? X is evolving!", the Pokémon flashing white between its
old and new shapes, faster and faster, for 4 seconds; B stops it ("Huh? X stopped evolving!"),
except with a stone. Then its cry, "Congratulations! Your X evolved into Y!" and the moves learned.
It is a `TGameScreen` built in code and pushed on the screens' stack, so messages show over it.

After a wild or trainer battle won (or a capture), each party member that grew a level in that
battle and can evolve by level goes through the scene, before the field comes back
(`TBw2WildBattle._evolve_grown`; `evolve_after` turns it off).
