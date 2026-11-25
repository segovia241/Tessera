# Map properties

Everything about a map that is not painted on its layers (its name, music, weather, rules and
neighbours) lives in a **map properties** file: a `.tres` resource next to the map scene. New
projects have one: `maps/demo_map.tres`, used by `maps/demo_map.tscn`. The fields follow the map
header of porymap and the zone header of the DS games.

## Creating one

1. In the FileSystem dock: right click the `maps` folder, **Create New → Resource → TMapProperties**,
   and name it after the map (`town.tres` for `town.tscn`).
2. Select the map's root node (`TesseraMap`) and drag the file into its **Properties** field.

Several maps can share one file, for example the floors of a building.

## Fields

| Field | Meaning |
|---|---|
| **Place Name Key** | Translation key of the place name in `i18n/game.csv` (for example `GAME_PLACE_TOWN`). Maps of one place share it |
| **Show Place Name** | Show the name when the player arrives from a place with another name |
| **Kind** | Town, city, route, underground, underwater, ocean route, indoor. Games use it for rules and for the look of the name banner |
| **Floor Number** | Floor of a building (0 = none, -1 = first basement) |
| **Music** | The map's track. Empty keeps playing what was playing. A map with the same track as the previous one does not restart it |
| **Music Volume Db** | Volume of that track |
| **Weather** | Clear, cloudy, rain, thunderstorm, snow, fog, sandstorm, ash, harsh sun… |
| **Dark** | The map is dark, like a cave that needs light |
| **Allow Running** | The player may run here. Turned off, the run button does nothing on this map |
| **Connections** | Neighbouring maps: which side (down, up, left, right), how many tiles they are shifted along that side, and the map scene |
| **Custom** | Free values for your own scripts |

Today the game uses **Music** and **Allow Running**. The other fields are stored for the systems
that come next (place name banner, weather effects, walking into neighbouring maps).

## Pokémon projects

Pokémon projects use the same file with extra Pokémon fields. See `docs/user/pokebw2/MAP_PROPERTIES.md`.
