# Pokémon map properties

In Pokémon projects each map still has one properties file, but of the Pokémon type: create it with
**Create New → Resource → TBw2MapProperties** and assign it to the map's **Properties** field. It has
every field of the normal map properties (`docs/user/MAP_PROPERTIES.md`) and these Pokémon fields:

| Field | Meaning |
|---|---|
| **Seasonal Music** + **Music Spring/Summer/Autumn/Winter** | A different track each season. A season left empty plays the map's music |
| **Bike Surf Music** | The bike and surf tracks replace the map's music here |
| **Allow Cycling** | The bike can be used here |
| **Allow Escape Rope** | Escape Rope works here |
| **Allow Fly From** | The player can fly from here |
| **Fly Landing** | The tile where flying to this place lands |
| **Encounter Table** | Id of the wild encounter table. Empty: no wild Pokémon |
| **Battle Background** | Id of the battle background |
| **Dive Map** / **Emerge Map** | The map reached by diving or surfacing here |

A map whose file is a normal map properties file simply has none of these.

Seasonal music already plays (spring until the season system arrives). The other fields are stored
now and used as the Pokémon systems arrive (bike, Fly, encounters, battles).

To turn an existing map file into a Pokémon one, or back, change its script in the inspector
(`t_bw2_map_properties.gd` or `t_map_properties.gd`): the shared fields keep their values. Do this
before removing the Pokémon module from a project, or those maps lose their properties.
