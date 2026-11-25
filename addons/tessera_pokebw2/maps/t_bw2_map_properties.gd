@tool
class_name TBw2MapProperties
extends TMapProperties
## Map properties of Pokémon projects: the generic [TMapProperties] plus the Pokémon fields of the BW2
## zone header and the porymap map header. Assign it to [member TesseraMap.properties] like any map
## properties file.

enum Season { SPRING, SUMMER, AUTUMN, WINTER }

static var season: Season = Season.SPRING

@export_group("Seasonal music")
## Use a different track in each season instead of the map's music.
@export var seasonal_music: bool = false
## Music in spring.
@export var music_spring: AudioStream
## Music in summer.
@export var music_summer: AudioStream
## Music in autumn.
@export var music_autumn: AudioStream
## Music in winter.
@export var music_winter: AudioStream
## The bike and surf tracks replace the map's music here.
@export var bike_surf_music: bool = true

@export_group("Pokémon rules")
## The bike can be used here.
@export var allow_cycling: bool = false
## Escape Rope works here.
@export var allow_escape_rope: bool = false
## The player can fly from here.
@export var allow_fly_from: bool = false
## Where flying to this place lands.
@export var fly_landing: Vector2i = Vector2i.ZERO

@export_group("Battle")
## Id of the wild encounter table. Empty: no wild Pokémon.
@export var encounter_table: StringName = &""
## Id of the battle background.
@export var battle_background: StringName = &""

@export_group("Water")
## Map reached by diving here. Empty: no diving.
@export_file("*.tscn") var dive_map: String = ""
## Map reached by surfacing here. Empty: no surfacing.
@export_file("*.tscn") var emerge_map: String = ""


func music_for(season: Season) -> AudioStream:
	if not seasonal_music:
		return null
	match season:
		Season.SPRING:
			return music_spring
		Season.SUMMER:
			return music_summer
		Season.AUTUMN:
			return music_autumn
		_:
			return music_winter


func resolve_music() -> AudioStream:
	var seasonal: AudioStream = music_for(season)
	return seasonal if seasonal != null else music


static func of(map: TesseraMap) -> TBw2MapProperties:
	return map.properties as TBw2MapProperties
