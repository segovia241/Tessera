# Map properties

Everything about a map that is not painted on its layers (its name, music, weather, rules and
neighbours) lives in a **map properties** file: a `.tres` resource next to the map scene. New
projects have one: `maps/start_map.tres`, used by `maps/start_map.tscn`. The fields follow the map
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
| **Place Icon** | A small picture shown with the name (a town crest, a route sign) |
| **Place Display** | When the name shows: *Always* (every time the name changes), *Never*, *Only On Continue* (only when a saved game is continued here) or *Not On Continue*. When a saved game is continued the name shows even if it is the same |
| **Place Name Scene** | A banner scene of its own for this map. Empty uses the game's banner |
| **Kind** | Town, city, route, underground, underwater, ocean route, indoor. Games use it for rules and for the look of the name banner |
| **Floor Number** | Floor of a building (0 = none, -1 = first basement) |
| **Music** | The map's track. Empty keeps playing what was playing. A map with the same track as the previous one does not restart it |
| **Music Volume Db** | Volume of that track |
| **Weather** | Clear, cloudy, rain, thunderstorm, snow, fog, sandstorm, ash, harsh sun… |
| **Dark** | The map is dark, like a cave that needs light |
| **Weather Fade Time** | Seconds the weather takes to change when you walk in from a connected map |
| **Screen Effects** | Screen effects (colour, light) are drawn on this map |
| **Allow Running** | The player may run here. Turned off, the run button does nothing on this map |
| **Allow Followers** | Followers walk behind the player here: the companion and, in Pokémon projects, the party Pokémon. Off, nobody follows on this map (a persistent companion comes back on the next map) |
| **Sound Effects** | Sounds of this map by name (`wall_hit`, `ledge`, `door`…), for your scripts and systems |
| **Connections** | Neighbouring maps: which side (down, up, left, right), how many tiles they are shifted along that side, and the map scene |
| **Custom** | Free values for your own scripts |

Today the game uses **Music**, **Allow Running**, **Allow Followers**, **Connections** and the
place name fields. The other fields are stored for the systems that come next (weather effects,
screen effects). Followers: `docs/user/FOLLOWERS.md`.

## The place name banner

When the player arrives at a map whose **Place Name Key** differs from the previous map's, a
banner with the name comes down at the top of the screen for about three seconds, as in Pokémon
Black 2 and White 2. The player can keep walking. Arriving through a door, it waits until the
screen has faded in. Maps of one place share the key, so walking between them shows nothing.

The banner is a scene (`addons/tessera_runtime/screens/place_name/place_name_popup.tscn`). To
change its look, copy the scene, edit it, and set the project setting
`tessera/screens/place_name` to your copy (or **Place Name Scene** on one map). Pokémon projects
use the Black 2 / White 2 banner instead, with the season at the bottom.

## Region

**Region** (in Place) puts the map in one of your project's regions. It is kept with the regions in
`data/regions.json`, not in the map file; see `docs/user/REGIONS.md`.

## Pokémon projects

Pokémon projects use the same file with extra Pokémon fields. See `docs/user/pokebw2/MAP_PROPERTIES.md`.
