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
| **Party Followers** | The party Pokémon follow the player here (the companion depends on **Allow Followers** only) |
| **Evolution Flags** | Marks of this place for evolutions: `Magnetic`, `MossRock`, `IceRock` |
| **Dynamax Zone** | Dynamax can be used here |
| **Wild Encounters** | Walking in grass or water can start wild battles (off: only fishing) |
| **Battle Environment** | Ground, cave or indoor for the battle transition; *Auto* takes it from **Kind** |
| **Seasonal** | The map changes with the seasons: arriving here through a door moves the world to the current season and shows the season banner. Indoor maps never change |
| **Season Encounter Tables** | An encounter table for spring, summer, autumn and winter; an empty one uses **Encounter Table** |
| **Season Textures** | Season versions of the tileset pictures (stored for when tiles change with the seasons) |

A map whose file is a normal map properties file simply has none of these.

Seasonal music and the season banner work: the world's season changes every month as in Black 2
and White 2, but only when you arrive through a door at a seasonal outdoor map; then the banner
shows each season that went by. The place name banner shows the current season at the bottom.
Project settings: `tessera/pokebw2/season/mode` (0 every month as B2W2, 1 meteorological seasons,
2 fixed), `tessera/pokebw2/season/fixed` and `tessera/pokebw2/season/banner`. The other fields are
stored now and used as the Pokémon systems arrive (bike, Fly, battles). The encounter fields are used: `WILD_ENCOUNTERS.md`.

To turn an existing map file into a Pokémon one, or back, change its script in the inspector
(`t_bw2_map_properties.gd` or `t_map_properties.gd`): the shared fields keep their values. Do this
before removing the Pokémon module from a project, or those maps lose their properties.
