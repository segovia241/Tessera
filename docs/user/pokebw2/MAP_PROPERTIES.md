# Pokémon map properties

Pokémon projects add a second properties file next to each map, named
`<map>.pokebw2.tres`: `route_1.pokebw2.tres` for `route_1.tscn`. Create it with
**Create New → Resource → TBw2MapProperties**. Nothing points to it: the module finds it by its
name. The generic properties (name, music, weather, running) stay in the map's normal properties
file (`docs/user/MAP_PROPERTIES.md`).

| Field | Meaning |
|---|---|
| **Seasonal Music** + **Music Spring/Summer/Autumn/Winter** | A different track each season, instead of the map's music |
| **Bike Surf Music** | The bike and surf tracks replace the map's music here |
| **Allow Cycling** | The bike can be used here |
| **Allow Escape Rope** | Escape Rope works here |
| **Allow Fly From** | The player can fly from here |
| **Fly Landing** | The tile where flying to this place lands |
| **Encounter Table** | Id of the wild encounter table. Empty: no wild Pokémon |
| **Battle Background** | Id of the battle background |
| **Dive Map** / **Emerge Map** | The map reached by diving or surfacing here |

These are stored now and used as the Pokémon systems arrive (bike, Fly, encounters, battles).
A build without the Pokémon module ignores these files.
