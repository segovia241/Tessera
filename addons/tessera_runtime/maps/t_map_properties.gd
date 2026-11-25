@tool
class_name TMapProperties
extends Resource
## Properties of one map that are not painted on its layers: name, music, weather, what the player
## may do there and the maps around it. Save it as a .tres next to the map scene and assign it to
## [member TesseraMap.properties]. A module adds its own fields by extending this class; its projects
## save the subclass instead, so each map still has a single properties file.

enum Kind { NONE, TOWN, CITY, ROUTE, UNDERGROUND, UNDERWATER, OCEAN_ROUTE, INDOOR }
enum Weather {
	NONE, CLEAR, CLOUDY, OVERCAST, RAIN, DOWNPOUR, THUNDERSTORM, SNOW, BLIZZARD, FOG, SANDSTORM, ASH,
	HARSH_SUN, UNDERWATER_BUBBLES,
}

## Translation key of the place name (in game.csv). Maps of one place share it.
@export var place_name_key: StringName = &""
## Show the place name when the player enters from a map with another place name.
@export var show_place_name: bool = true
## What kind of place this is. Games use it for the look of the place name and for rules.
@export var kind: Kind = Kind.NONE
## Floor shown for buildings (0 = none, negative = basement).
@export_range(-128, 127) var floor_number: int = 0

@export_group("Music")
## Music of the map. Empty keeps playing whatever plays when the player arrives.
@export var music: AudioStream
## Volume of the music.
@export_range(-40.0, 6.0, 0.5, "suffix:dB") var music_volume_db: float = 0.0

@export_group("Environment")
## Weather shown on the map.
@export var weather: Weather = Weather.NONE
## The map is dark (a cave that needs light).
@export var dark: bool = false

@export_group("Rules")
## The player may run here.
@export var allow_running: bool = true

@export_group("World")
## Neighbouring maps reached by walking off an edge.
@export var connections: Array[TMapConnection] = []
## Free values for the game's own scripts.
@export var custom: Dictionary = {}


func connection_on(side: int) -> TMapConnection:
	for c: TMapConnection in connections:
		if c != null and c.side == side:
			return c
	return null


func resolve_music() -> AudioStream:
	return music
