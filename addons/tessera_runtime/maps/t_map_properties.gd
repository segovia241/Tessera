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
enum PlaceDisplay { NEVER, ALWAYS, ONLY_ON_CONTINUE, NOT_ON_CONTINUE }
## How the screen effects light the map: `AUTO` by its `kind` (indoors and underwater as `INDOORS`,
## underground as `CAVE`, the rest as `OUTDOORS`); `OUTDOORS` takes the tint of the hour and cloud
## shadows; `INDOORS` neither; `CAVE` the caves' darker tint, the same at any hour.
enum Light { AUTO, OUTDOORS, INDOORS, CAVE }
## The ground the map is mostly made of, for the screen effects' colours (`TScreenMapTone`): a
## snowfield is drawn nearly white, and the effects made for green and brown maps burn it out.
enum Tone { NONE, SNOW }

## Translation key of the place name (in game.csv). Maps of one place share it.
@export var place_name_key: StringName = &""
## Show the place name when the player enters from a map with another place name.
@export var show_place_name: bool = true
## What kind of place this is. Games use it for the look of the place name and for rules.
@export var kind: Kind = Kind.NONE
## Floor shown for buildings (0 = none, negative = basement).
@export_range(-128, 127) var floor_number: int = 0
## Icon shown with the place name (a town crest, a route sign). Empty: the banner's own default.
@export var place_icon: Texture2D
## When the place name banner shows: never, every time the name changes, only when a saved game
## continues here, or every time except when continuing. Continuing shows it even if the name is the same.
@export var place_display: PlaceDisplay = PlaceDisplay.ALWAYS
## Scene of the place name banner for this map. Empty: the game's banner (screen id `place_name`).
@export var place_name_scene: PackedScene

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
## Seconds the weather takes to change when the player walks in from a connected map.
@export_range(0.0, 10.0, 0.1, "suffix:s") var weather_fade_time: float = 1.5
## Screen effects (colour, glow, vignette, light and cloud shadows) are drawn on this map.
@export var screen_effects: bool = true
## How the screen effects light this map (the hour's tint, cloud shadows, a cave's darkness).
@export var light: Light = Light.AUTO
## The colours the screen effects take for this map's ground (none: the effects as they are).
@export var tone: Tone = Tone.NONE

@export_group("Rules")
## The player may run here.
@export var allow_running: bool = true
## Companions (a following character) walk behind the player here.
@export var allow_followers: bool = true

@export_group("Sounds")
## Sound effects of this map by name (wall_hit, ledge, door...): StringName to AudioStream.
@export var sound_effects: Dictionary = {}

@export_group("World")
## Neighbouring maps reached by walking off an edge.
@export var connections: Array[TMapConnection] = []
## Free values for the game's own scripts.
@export var custom: Dictionary = {}


## The map's light with `AUTO` settled by its `kind`.
func resolved_light() -> Light:
	if light != Light.AUTO:
		return light
	match kind:
		Kind.INDOOR, Kind.UNDERWATER:
			return Light.INDOORS
		Kind.UNDERGROUND:
			return Light.CAVE
	return Light.OUTDOORS


func connection_on(side: int) -> TMapConnection:
	for c: TMapConnection in connections:
		if c != null and c.side == side:
			return c
	return null


func resolve_music() -> AudioStream:
	return music


## The place name in the current language, empty when the map has none.
func place_name() -> String:
	if place_name_key == &"":
		return ""
	return TranslationServer.translate(place_name_key)


## Whether the place name banner may show on arrival, by [member show_place_name] and
## [member place_display]. `continuing` is true when a saved game continues on this map.
func place_name_allowed(continuing: bool) -> bool:
	if not show_place_name or place_name_key == &"":
		return false
	return display_allows(place_display, continuing)


func sound(sound_name: StringName) -> AudioStream:
	return sound_effects.get(sound_name) as AudioStream


static func display_allows(display: PlaceDisplay, continuing: bool) -> bool:
	match display:
		PlaceDisplay.ALWAYS:
			return true
		PlaceDisplay.ONLY_ON_CONTINUE:
			return continuing
		PlaceDisplay.NOT_ON_CONTINUE:
			return not continuing
	return false
