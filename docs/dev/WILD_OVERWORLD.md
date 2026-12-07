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
  appears. How each one moves comes from its profile (below).
- **Moving**: `TBw2WildController` steps now and then in a random direction, within 3 cells of where
  it came out and where its locomotion fits.
- **Battle**: walking into it, being walked into or pressing A on it starts the wild battle of that
  very Pokémon (`TBw2Encounters.play`, with the terrain's transition); it leaves the map.
- **Going away**: left 13 cells behind or out for 50 seconds.

## Locomotion (block 2)

`TBw2WildProfile` says how a species moves out on the map. A game sets it in
`res://data/overworld_profiles.json` (`{"pidgey": {"locomotion": "walk"}}`; walk, fly, surf,
float); otherwise it comes from the species' data:

| Locomotion | Default for | Where it can be | Drawn with |
|---|---|---|---|
| Walk | everything else | encounter ground (not water) | its walking sheet, on the ground with its shadow |
| Fly | Flying types on land | anywhere: over trees, walls and water, 5 cells from home | its `fly` sheet (else walking), 14 px up, bobbing, shadow on the ground, over the treetops; its wings never stop (`flap_ticks` 8: stand, step, stand, step, standing too) |
| Float | the Levitate ability on land | encounter ground and water | its `fly` sheet (else walking), 5 px up, bobbing, with its shadow |
| Surf | any Pokémon out on water, Flying and Levitate ones too | water | its `surf` sheet (else walking): the Pokémon itself in the water, no Surf mount and no shadow under it, sunk `TBw2WildActor.SINK` (5) px with the rows under the waterline not drawn and the row over it lightened (`wild_in_water.gdshader`; the lowest drawn row of the sheet is where it stands), rings of ripples around it (`TBw2WaterRing`), bobbing 1 px |

A walker set to come out on water surfs; a surfer set on land walks. A Pokémon comes out only where
its locomotion fits (a grass table's flier can come out over grass; a surf table's Wingull swims: the
owner found fliers and floaters over water looked lifted off it, and the Surf mount's dark blob
under swimmers too heavy). A game's file can still set `fly` or `float` for a species over water.
Fliers and floaters step past the map's collision (`TWorld.force_step`) but never into another
character; the rest walk with the world's rules.

## Behavior (block 3)

`TBw2WildProfile.behavior` gives each species a temperament (Legends: Arceus, Sword and Shield),
set in the profiles file (`"behavior": "ignore" | "flee" | "approach" | "aggressive"`) or from its
data: Dragon types and strong attackers (Attack their best stat, base total 400+) are aggressive;
small fast ones (Speed 60+, total 350 or less) flee; small Field and Fairy egg group ones (total 330
or less) approach; the rest ignore you.

`TBw2WildController` looks every 8 ticks. It sees the player straight ahead up to 4 cells in a line
three cells wide (2 while the player walks in tall grass: cover), and hears them 4 cells around when
they run (1 walking). A player who sneaks (holds the `sneak` action, Y, registered by
`addons/tessera_pokebw2/overworld/tessera_boot.gd`: `TPlayerController.sneak_held`, a walk at
`sneak_speed`, `TMotion.WALK_SLOW`) is neither seen nor heard; running wins over sneaking. Kuronia's
touch pad shows Y for it. Then:

- ignore: keeps wandering;
- flee: a worried balloon, walks away (any direction but toward you) for 1.5 s or 4 cells, then calms
  down and wanders from there, still to be caught (2026-12-06, the owner: shy Pokémon ran too fast
  and too far and were lost; before, they ran 9 cells and were gone in a puff). Once calm it does not
  notice you again for 4 s (`CALM_TICKS`): one that could not get away reacted again at once, over and
  over, its balloons stacking and jumping (2026-12-07, seen by the owner on the meadow);
- approach: a "?" balloon, walks to you; aggressive: an angry balloon, runs at you. Next to you, the
  battle starts. Left 10 cells behind, it calms down and wanders from there.

At night (the season's night hours) 60 % of the species that sleep (`sleeps`, default: all but
Ghost and Dark types; fliers never) come out asleep: they stay put and notice nothing
until you touch them, a "…" balloon over them.

## Details (block 4)

- A Pokémon comes out and goes away in a little cloud (`TBw2WildPuff`), and the grass it comes out of
  rustles (the cell's step effect).
- A shiny one sparkles when it comes out and every 2.6 s (`TBw2WildEmote.SPARKLE`).
- Balloons (`TBw2WildEmote`) come from the emote sheet `art/emotes/emotes.png` (23 balloons of
  15×16, pairs that alternate: "…", note, smile, annoyed, "!", heart, happy, angry, "?", poison,
  worried, and a small "!"). The shiny sparkle is drawn in code. A Pokémon shows one balloon at a time: a new one
  takes the place of the one still showing (the sleep "…" and the sparkle apart).
- Mixed mode: in tall grass the random encounters become rustling grass with a small "!" balloon
  (`TBw2WildRustle`, up to 2 at once, 2 to 6 cells from the player, 7 s): a Pokémon of the grass
  table hides in it, made when it starts rustling; stepping into it starts that battle. Water keeps
  its random encounters (`TBw2WildOverworld.allows_random(map, behavior)`).

## Sprites and states

`TBw2OverworldArt` gives the sheet of a Pokémon in a state: `WALK`, `FLY`, `SURF`. In the
species' overworld folder (`res://assets/pokemon/overworld/<id>/`, then the module's art):

- walking: `normal.png`, `shiny.png`, `female.png`, `female_shiny.png` (the party followers' sheets);
- surfing: `surf.png`, `surf_shiny.png`, `surf_female.png`, `surf_female_shiny.png`;
- flying: `fly.png`, `fly_shiny.png`, `fly_female.png`, `fly_female_shiny.png`.

The species graphics editor has a card for each (Overworld · walking / surfing / flying), and its
bulk import takes `overworld.png`, `surf.png` and `fly.png` (with `_shiny`, `_female`). Each accepts a
character sheet (3 columns: still, step, step; rows down, up, left, right), Pokémon Essentials'
following sheet (4 by 4: converted, and halved when drawn at twice the size) or the old strip of six
frames. A state without its own sheet uses the walking one. 1027 species have a walking sheet: the
module ships "Following Pokémon EX" (Pokémon Essentials) converted to Tessera's sheets at the DS size
by `tools/pokebw2/import_followers_ex.py`; the party followers use them
too. Forms use their base species' sheet. Only a species with no sheet at all (one a game adds) shows
its menu icon until it gets one.

## Editor (block 5)

- Map properties, Pokémon tab: "Wild Pokémon" (game setting, Classic, Visible, Mixed), written as the
  map's `wild_overworld` (-1, the game setting, is left out of the file).
- Species graphics editor: the Overworld · walking / surfing / flying cards (see Sprites and states)
  and the "On the map" page: Moves (walks, flies, surfs, floats), When it sees you (ignores you, runs
  away, comes closer, charges) and At night (may sleep, stays awake). Each starts at Auto, which
  names what the species' data gives (`TBw2WildProfile.default_*`); a choice is saved with the rest
  into the project's `data/overworld_profiles.json` (Auto takes it out).
