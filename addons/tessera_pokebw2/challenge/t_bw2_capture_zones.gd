class_name TBw2CaptureZones
extends RefCounted
## The capture zones of the challenge rules (the Nuzlocke's first encounter per zone). A zone is set by
## the map maker, not taken from the map: `TBw2MapProperties.capture_zone` gives a map its zone (maps
## that share an id are one zone; empty, the map's place name), and `capture_zone_areas` splits a map
## into several (`{"zone", "cells"}`, cells as a `Rect2i`). The project lists its zones in order, with their shown names, in
## `res://data/capture_zones.json`:
## `{"zones": [{"id": "ROUTE_101", "name": "PLACE_ROUTE_101"}]}` (`name` is a text or a translation
## key; without it, the id is translated). A zone met in the game that the file does not list is added
## at the end of `ids()`.
## The zones visited are kept in `TBw2ChallengeSection` (entering a map, and each step on a map with
## areas); each zone's state is `status`.

const FILE: String = "res://data/capture_zones.json"
## The screen that lists the zones (`TBw2ZonesScreen`); a game names its scene in
## `tessera/screens/capture_zones`.
const SCREEN_ID: StringName = &"capture_zones"
const MENU_ORDER: int = 25
const STATUS_NOT_VISITED: StringName = &"not_visited"
const STATUS_PENDING: StringName = &"pending"
const STATUS_CAUGHT: StringName = &"caught"
const STATUS_FAILED: StringName = &"failed"

static var _listed: Array[Dictionary] = []
static var _loaded: bool = false
const WORLD_META: StringName = &"bw2_capture_zones"


## The zones of `FILE`, in order: `{"id", "name"}`.
static func listed() -> Array[Dictionary]:
	if _loaded:
		return _listed
	_loaded = true
	_listed.clear()
	if not FileAccess.file_exists(FILE):
		return _listed
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	var zones: Variant = (parsed as Dictionary).get("zones") if parsed is Dictionary else null
	if not zones is Array:
		return _listed
	for entry: Variant in zones as Array:
		if entry is Dictionary and not str((entry as Dictionary).get("id", "")).is_empty():
			_listed.append({"id": str((entry as Dictionary)["id"]), "name": str((entry as Dictionary).get("name", ""))})
	return _listed


## Reads `FILE` again on the next use.
static func reload() -> void:
	_loaded = false


## Every zone: the file's, then the ones the save met that it does not list.
static func ids() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for entry: Dictionary in listed():
		out.append(str(entry["id"]))
	var section: TBw2ChallengeSection = TBw2ChallengeSection.shared()
	for zone: String in section.visited:
		if not out.has(zone):
			out.append(zone)
	for zone: String in section.areas:
		if not out.has(zone):
			out.append(zone)
	return out


## The zone's shown name.
static func name_of(zone: String) -> String:
	var key: String = zone
	for entry: Dictionary in listed():
		if str(entry["id"]) == zone and not str(entry["name"]).is_empty():
			key = str(entry["name"])
	return str(TranslationServer.translate(key))


## The zone of `cell` on `map`: the first of its areas that holds it, else the map's zone; "" without
## a map.
static func zone_at(map: TesseraMap, cell: Vector2i) -> String:
	if map == null or not is_instance_valid(map):
		return ""
	var props: TBw2MapProperties = map.properties as TBw2MapProperties
	if props != null:
		for area: Dictionary in props.capture_zone_areas:
			var zone: String = str(area.get("zone", ""))
			var cells: Variant = area.get("cells")
			if not zone.is_empty() and cells is Rect2i and (cells as Rect2i).has_point(cell):
				return zone
	return map_zone(map)


## The zone of the map as a whole: its `capture_zone`, else its place name, else its scene path.
static func map_zone(map: TesseraMap) -> String:
	if map == null or not is_instance_valid(map):
		return ""
	var props: TMapProperties = map.get_properties()
	var bw2: TBw2MapProperties = props as TBw2MapProperties
	if bw2 != null and not bw2.capture_zone.is_empty():
		return String(bw2.capture_zone)
	var place: String = String(props.place_name_key) if props != null else ""
	return place if not place.is_empty() else map.scene_file_path


## The zone where the local player stands on `map`.
static func zone_here(map: TesseraMap) -> String:
	if map == null or not is_instance_valid(map):
		return ""
	for player: TesseraPlayer in map.get_players():
		if player.player_controller != null and player.actor != null and player.actor.controller == player.player_controller:
			return zone_at(map, player.actor.cell)
	return map_zone(map)


## Not visited, pending (visited, no encounter decided yet), caught, or failed (the first encounter
## was defeated, fled or lost).
static func status(zone: String) -> StringName:
	var section: TBw2ChallengeSection = TBw2ChallengeSection.shared()
	if section.areas.has(zone):
		var result: StringName = section.area_result(zone)
		if result == TBw2ChallengeSection.RESULT_CAUGHT:
			return STATUS_CAUGHT
		if result != TBw2ChallengeSection.RESULT_PENDING:
			return STATUS_FAILED
		return STATUS_PENDING
	return STATUS_PENDING if section.visited.has(zone) else STATUS_NOT_VISITED


## The pause menu's entry: while the Nuzlocke is on and the game has the screen.
static func menu_visible() -> bool:
	return TBw2Nuzlocke.is_on() and TGameScreens.has(SCREEN_ID)


## Marks zones visited as the player moves: on entering a map, and at each step on a map with areas.
static func connect_events() -> void:
	var events: TMapTravel.Events = TMapTravel.events()
	if not events.map_entered.is_connected(_on_map_entered):
		events.map_entered.connect(_on_map_entered)


static func _on_map_entered(map: TesseraMap, _entry: int) -> void:
	if map == null:
		return
	TBw2ChallengeSection.shared().mark_visited(zone_here(map))
	var props: TBw2MapProperties = map.properties as TBw2MapProperties
	if props == null or props.capture_zone_areas.is_empty() or map.world == null:
		return
	if map.world.has_meta(WORLD_META):
		return
	map.world.set_meta(WORLD_META, true)
	map.world.step_finished.connect(_on_step_finished.bind(map.get_instance_id()))


static func _on_step_finished(actor: TActor, map_id: int) -> void:
	var map: TesseraMap = instance_from_id(map_id) as TesseraMap if is_instance_id_valid(map_id) else null
	if map == null or not actor.controller is TPlayerController:
		return
	TBw2ChallengeSection.shared().mark_visited(zone_at(map, actor.cell))
