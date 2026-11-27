# Wild Pokémon on the map

Wild Pokémon can be out on the map, as Let's Go, Sword and Shield and Legends: Arceus show them.
The flag `VAR_WILD_OVERWORLD` (Field section of the debug menu; a project default with
`tessera/flags/VAR_WILD_OVERWORLD`) picks the mode, and a map's properties may set their own
(`TBw2MapProperties.wild_overworld`, -1 follows the flag):

| Mode | What it does | Like |
|---|---|---|
| Classic (0, default) | Random encounters in grass and water, nothing on the map | Black 2 / White 2 |
| Visible (1) | No random encounters; every wild Pokémon is out on the map | Let's Go |
| Mixed (2) | Pokémon out on the map and the random encounters too | Sword / Shield |

## How it works (block 1)

`TBw2WildOverworld` (addons/tessera_pokebw2/overworld) is a node on each map that can have
encounters when its mode is not Classic; changing the flag while playing adds or takes it away.

- **Coming out**: every `SPAWN_TICKS` (1.5 s), with `SPAWN_CHANCE`, up to `MAX_OUT` at once, on a free
  encounter cell 3 to 8 cells from the player. The Pokémon comes from the map's table exactly as a
  random encounter would make it (`TBw2WildPokemon.make_setup`, `choose`, `make`: slot odds,
  levels, season table, weather, Shiny Charm), so shininess, nature and gender are decided when it
  appears. Tall grass and other encounter ground give walking Pokémon, water swimming ones.
- **Moving**: `TBw2WildController` steps now and then in a random direction, within 3 cells of where
  it came out and on its ground (walking ones on encounter ground, swimming ones on water).
- **Battle**: walking into it, being walked into or pressing A on it starts the wild battle of that
  very Pokémon (`TBw2Encounters.play`, with the terrain's transition); it leaves the map.
- **Going away**: left 13 cells behind or out for 50 seconds.

## Sprites and states

`TBw2OverworldArt` gives the sheet of a Pokémon in a state: `WALK`, `FLY`, `SWIM`, `DIVE`. In the
species' overworld folder (`res://assets/pokemon/overworld/<id>/`, then the module's art):

- walking: `normal.png`, `shiny.png`, `female.png`, `female_shiny.png` (the party followers' sheets);
- other states, optional: `fly.png`, `fly_shiny.png`, `fly_female.png`, `fly_female_shiny.png`, and
  the same for `swim` and `dive`.

A state without its own sheet uses the walking one. 1027 species have a walking sheet: the module
ships "Following Pokémon EX" (Pokémon Essentials) converted to Tessera's sheets at the DS size by
`tools/pokebw2/import_followers_ex.py` (see the folder's CREDITS.md); the party followers use them
too. Forms use their base species' sheet. Only a species with no sheet at all (one a game adds) shows
its menu icon until it gets one.

## Next blocks

2. Locomotion per species (walks, flies, swims, dives, floats): where each comes out and how it
   moves; fliers with a shadow, divers as a shadow under the water.
3. Behaviour per species: ignores, flees (Starly), comes at you (Boltund), asleep at night; sight
   line, "!", running makes noise, tall grass hides the player.
4. Shiny sparkle, the poof when they come and go, Mixed mode's rustling grass.
5. Editor: the mode in the map properties; sheets per state and the profile in the species editor;
   bulk import with `fly.png`, `swim.png`, `dive.png`.
