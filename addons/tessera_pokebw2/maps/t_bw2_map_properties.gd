@tool
class_name TBw2MapProperties
extends TMapProperties
## Map properties of Pokémon projects: the generic [TMapProperties] plus the Pokémon fields of the BW2
## zone header and the porymap map header. Assign it to [member TesseraMap.properties] like any map
## properties file.

enum Season { SPRING, SUMMER, AUTUMN, WINTER }
enum BattleEnvironment { AUTO, GROUND, CAVE, INDOOR }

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
## The party Pokémon follow the player here (the companion depends on Allow Followers only).
@export var party_followers: bool = true
## Location marks for evolutions: "Magnetic", "MossRock", "IceRock" (B2W2's evolution zones).
@export var evolution_flags: PackedStringArray = PackedStringArray()
## Dynamax is allowed here (stadiums, dens), when the Dynamax mechanic is in its normal mode.
@export var dynamax_zone: bool = false

@export_group("Battle")
## How wild Pokémon show here (`TBw2WildOverworld`): the game's flag, Classic (random encounters,
## as B2W2), Visible (out on the map, as Let's Go) or Mixed (both, as Sword and Shield).
@export_enum("Game setting:-1", "Classic:0", "Visible:1", "Mixed:2") var wild_overworld: int = -1
## Id of the wild encounter table. Empty: no wild Pokémon.
@export var encounter_table: StringName = &""
## Id of the battle background.
@export var battle_background: StringName = &""
## Walking in grass or water can start wild battles. Off: only fishing does.
@export var wild_encounters: bool = true
## Surroundings used by the battle transition when the player is not on water, grass or sand.
## Auto: indoor and underground maps are indoor and cave, the rest ground.
@export var battle_environment: BattleEnvironment = BattleEnvironment.AUTO

@export_group("Seasons")
## The map changes with the seasons: arriving here through a warp moves the world to the current
## season and shows the season banner. Indoor maps never change.
@export var seasonal: bool = true
## Wild encounter table of each season (spring, summer, autumn, winter). Empty: [member encounter_table].
@export var season_encounter_tables: Array[StringName] = []
## Season variants of the tileset textures: texture path to [spring, summer, autumn, winter].
@export var season_textures: Dictionary = {}
## The map's respawn point: the cell (x, y; -1 when the map has none) and the way the player faces
## where a black-out (or `setrespawn` naming this map) brings them, as the player's bed or the cell in
## front of a Pokémon Center's counter (`TBw2HealPoint`).
@export var respawn_x: int = -1
@export var respawn_y: int = -1
@export_enum("None:0", "Down:1", "Up:2", "Left:3", "Right:4") var respawn_facing: int = TDir.DOWN


## The respawn cell, or (-1, -1).
func respawn_cell() -> Vector2i:
	return Vector2i(respawn_x, respawn_y) if respawn_x >= 0 and respawn_y >= 0 else Vector2i(-1, -1)

@export_group("Capture zones")
## The capture zone of the map for the challenge rules (`TBw2CaptureZones`, the Nuzlocke's first
## encounter): an id of the project's `data/capture_zones.json`. Maps that share an id are one zone.
## Empty: the map's place name.
@export var capture_zone: StringName = &""
## Parts of the map that are capture zones of their own: `{"zone": id, "cells": Rect2i}` (cells:
## the top left cell and the size). The first that holds the player counts, the rest of the map is
## `capture_zone`. Painted in the editor's Capture zones tab (`TCaptureZonesPanel`).
@export var capture_zone_areas: Array[Dictionary] = []

@export_group("Water")
## Map reached by diving here. Empty: no diving.
@export_file("*.tscn") var dive_map: String = ""
## Map reached by surfacing here. Empty: no surfacing.
@export_file("*.tscn") var emerge_map: String = ""


func music_for(p_season: Season) -> AudioStream:
	if not seasonal_music:
		return null
	match p_season:
		Season.SPRING:
			return music_spring
		Season.SUMMER:
			return music_summer
		Season.AUTUMN:
			return music_autumn
		_:
			return music_winter


func resolve_music() -> AudioStream:
	var seasonal_map: AudioStream = music_for(season)
	return seasonal_map if seasonal_map != null else music


func is_seasonal() -> bool:
	return seasonal and kind != Kind.INDOOR


func encounter_table_for(p_season: Season) -> StringName:
	var i: int = int(p_season)
	if i < season_encounter_tables.size() and season_encounter_tables[i] != &"":
		return season_encounter_tables[i]
	return encounter_table


func environment() -> BattleEnvironment:
	if battle_environment != BattleEnvironment.AUTO:
		return battle_environment
	match kind:
		Kind.INDOOR:
			return BattleEnvironment.INDOOR
		Kind.UNDERGROUND:
			return BattleEnvironment.CAVE
	return BattleEnvironment.GROUND


static func of(map: TesseraMap) -> TBw2MapProperties:
	return map.properties as TBw2MapProperties
