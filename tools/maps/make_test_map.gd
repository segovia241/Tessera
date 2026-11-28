extends SceneTree
## Builds the Pokémon test map, a map with a station for every system Tessera integrates, from the
## Emerald tiles of Petalburg City and Route 102: the pokebw2 demo's copy
## (`app/modules/pokebw2/demo/maps/test_map.tscn`, Tessera's paths) and the template's
## (`templates/pokebw2/maps/test_map.tscn`, a project's paths). It also points a Petalburg house
## door at the test map and adds the test map to every Emerald map's shared maps, in both copies,
## and gives Route 102 and Route 104 Pokémon map properties with their wild encounter tables
## (`ENCOUNTER_TABLES`; the tables are `templates/pokebw2/assets/encounters/*.tres`, written by
## `tools/pokebw2/import_encounters.gd --demo`).
## Its scripts are `templates/pokebw2/maps/test_map.pks`, written by hand. Run it again after
## regenerating the Emerald maps:
## godot --headless --path . -s res://tools/maps/make_test_map.gd

const DEMO: String = "res://app/modules/pokebw2/demo"
const TEMPLATE: String = "res://templates/pokebw2"
const SOURCES: Dictionary[String, String] = {"petalburg": "maps/petalburg_city.tscn", "route": "maps/route_102.tscn"}
const OUT: String = "maps/test_map.tscn"
const SCRIPT_FILE: String = "maps/test_map.pks"
const DATA_TILES: String = "tilesets/data_tiles.tres"
const TEMPLATE_DATA_TILES: String = "res://tilesets/collision_tiles.tres"
const EMERALD_MAPS: PackedStringArray = ["littleroot_town.tscn", "petalburg_city.tscn", "route_102.tscn", "route_104.tscn"]
const PETALBURG_DOOR: String = "warp_0"
const DOOR: String = "door"
const PLACE_KEY: StringName = &"TESTMAP_PLACE"
const TILE: int = 16
const SIZE: Vector2i = Vector2i(44, 32)
const FOREST: int = 2
const GRASS: Array = ["route", Vector2i(6, 9)]
const TALL_GRASS: Array = ["route", Vector2i(2, 4)]
const SIGN: Array = ["route", Vector2i(17, 2)]
const ICE_GROUND: Array = ["route", Vector2i(15, 4)]
const FOREST_ORIGIN: Array = ["route", Vector2i(0, 0)]
const HOUSE: Array = ["petalburg", Rect2i(9, 15, 4, 5), Vector2i(4, 1)]
const DOOR_CELL: Vector2i = Vector2i(5, 5)
const POND: Array = ["petalburg", Rect2i(19, 2, 7, 7), Vector2i(31, 3)]
const LEDGE: Array = ["route", Rect2i(20, 6, 6, 1), Vector2i(31, 17)]
const GRASS_PATCH: Rect2i = Rect2i(24, 15, 6, 6)
const ICE: Rect2i = Rect2i(24, 25, 14, 2)
const PLAYER_SHEET: String = "nate"
const MAP_PROPERTIES_SCRIPT: String = "res://addons/tessera_runtime/maps/t_map_properties.gd"
const BW2_PROPERTIES_SCRIPT: String = "res://addons/tessera_pokebw2/maps/t_bw2_map_properties.gd"
const TEST_MAP_TABLE: StringName = &"test_map"
## The Emerald maps that get a wild encounter table, by file.
const ENCOUNTER_TABLES: Dictionary[String, String] = {"route_102.tscn": "route_102", "route_104.tscn": "route_104"}

## Each station: node name, sheet (empty for a sign), cell, script label, local id, event flag.
const STATIONS: Array = [
	["SignWelcome", "", Vector2i(4, 9), "TestMap_SignWelcome", 0, ""],
	["SignDebug", "", Vector2i(6, 9), "TestMap_SignDebug", 0, ""],
	["SignMultiplayer", "", Vector2i(8, 9), "TestMap_SignMultiplayer", 0, ""],
	["Reset", "scientist_m", Vector2i(10, 9), "TestMap_Reset", 23, ""],
	["Breeder", "nurse", Vector2i(12, 9), "TestMap_Breeder", 1, ""],
	["SignFollowers", "", Vector2i(14, 9), "TestMap_SignFollowers", 0, ""],
	["Companion", "bianca", Vector2i(16, 9), "TestMap_Companion", 3, ""],
	["Rest", "hiker", Vector2i(18, 9), "TestMap_Rest", 4, ""],
	["SignScreens", "", Vector2i(4, 13), "TestMap_SignScreens", 0, ""],
	["ScreenParty", "youngster", Vector2i(6, 13), "TestMap_ScreenParty", 10, ""],
	["ScreenSummary", "lass", Vector2i(8, 13), "TestMap_ScreenSummary", 11, ""],
	["ScreenBag", "clerk_m", Vector2i(10, 13), "TestMap_ScreenBag", 12, ""],
	["ScreenOptions", "clerk_f", Vector2i(12, 13), "TestMap_ScreenOptions", 13, ""],
	["ScreenSave", "nurse", Vector2i(14, 13), "TestMap_ScreenSave", 14, ""],
	["ScreenTitleMenu", "rival", Vector2i(16, 13), "TestMap_ScreenTitleMenu", 15, ""],
	["ScreenGender", "lass", Vector2i(18, 13), "TestMap_ScreenGender", 16, ""],
	["SignNames", "", Vector2i(4, 17), "TestMap_SignNames", 0, ""],
	["NamePlayer", "youngster", Vector2i(6, 17), "TestMap_NamePlayer", 17, ""],
	["NameNickname", "lass", Vector2i(8, 17), "TestMap_NameNickname", 18, ""],
	["NameBox", "scientist_m", Vector2i(10, 17), "TestMap_NameBox", 19, ""],
	["Messages", "lass", Vector2i(12, 17), "TestMap_Messages", 20, ""],
	["PlaceName", "youngster", Vector2i(14, 17), "TestMap_PlaceName", 21, ""],
	["Season", "hiker", Vector2i(16, 17), "TestMap_Season", 22, ""],
	["Gifts", "clerk_m", Vector2i(18, 17), "TestMap_Gifts", 8, ""],
	["SignItems", "", Vector2i(4, 21), "TestMap_SignItems", 0, ""],
	["BallPotion", "item_ball", Vector2i(6, 21), "TestMap_BallPotion", 5, "FLAG_TESTMAP_BALL_POTION"],
	["BallPokeBall", "item_ball", Vector2i(8, 21), "TestMap_BallPokeBall", 6, "FLAG_TESTMAP_BALL_POKE_BALL"],
	["BallBerry", "item_ball", Vector2i(10, 21), "TestMap_BallBerry", 7, "FLAG_TESTMAP_BALL_BERRY"],
	["Leader", "rival", Vector2i(28, 8), "TestMap_Leader", 2, ""],
	["SignSurf", "", Vector2i(30, 12), "TestMap_SignSurf", 0, ""],
	["SignLedge", "", Vector2i(32, 15), "TestMap_SignLedge", 0, ""],
	["SignGrass", "", Vector2i(23, 14), "TestMap_SignGrass", 0, ""],
	["SignData", "", Vector2i(23, 23), "TestMap_SignData", 0, ""],
]

var _sources: Dictionary[String, TesseraMap] = {}


func _initialize() -> void:
	TGameBoot.ensure()
	for key: String in SOURCES:
		_sources[key] = (load(DEMO.path_join(SOURCES[key])) as PackedScene).instantiate() as TesseraMap
	var data_tiles: TileSet = TDataTiles.build(TILE)
	_save(data_tiles, DEMO.path_join(DATA_TILES))
	var map: TesseraMap = _build(load(DEMO.path_join(DATA_TILES)) as TileSet)
	var packed: PackedScene = PackedScene.new()
	packed.pack(map)
	map.free()
	var demo_out: String = DEMO.path_join(OUT)
	_save(packed, demo_out)
	_write(TEMPLATE.path_join(OUT), _template_text(FileAccess.get_file_as_string(demo_out)))
	for scene_root: String in [DEMO, TEMPLATE]:
		var prefix: String = DEMO if scene_root == DEMO else "res://"
		for file: String in EMERALD_MAPS:
			var path: String = scene_root.path_join("maps").path_join(file)
			var text: String = FileAccess.get_file_as_string(path)
			text = _share(text, prefix.path_join(OUT))
			if file == "petalburg_city.tscn":
				text = _door_to_test_map(text, prefix.path_join(OUT))
			if ENCOUNTER_TABLES.has(file):
				text = _encounter_table(text, ENCOUNTER_TABLES[file])
			_write(path, text)
	for key: String in _sources:
		_sources[key].free()
	quit()


func _save(res: Resource, path: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	print("saved ", path, " (", error_string(ResourceSaver.save(res, path)), ")")


func _write(path: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	print("wrote ", path)


## The demo's text with a project's paths: the template's assets and scripts at the root, the data
## tile set of the base template, and no UIDs (the demo's files have them).
func _template_text(text: String) -> String:
	var uids: RegEx = RegEx.create_from_string(" uid=\"uid://[a-z0-9]+\"")
	return uids.sub(text, "", true).replace(DEMO.path_join(DATA_TILES), TEMPLATE_DATA_TILES).replace(DEMO + "/", "res://").replace(TEMPLATE + "/", "res://")


## Adds `map_path` to the Network node's shared maps of a map scene's text.
func _share(text: String, map_path: String) -> String:
	if text.contains("\"%s\"" % map_path):
		return text
	var start: int = text.find("shared_maps = PackedStringArray(")
	if start < 0:
		return text
	var close: int = text.find(")", start)
	return text.substr(0, close) + ", \"%s\"" % map_path + text.substr(close)


## Points Petalburg's house door `PETALBURG_DOOR` at the test map's door.
func _door_to_test_map(text: String, map_path: String) -> String:
	var start: int = text.find("[node name=\"%s\"" % PETALBURG_DOOR)
	if start < 0:
		return text
	var end: int = text.find("\n\n", start)
	if end < 0:
		end = text.length()
	var lines: PackedStringArray = PackedStringArray()
	for line: String in text.substr(start, end - start).split("\n"):
		if not line.begins_with("target_map") and not line.begins_with("target_warp"):
			lines.append(line)
		if line.begins_with("kind = "):
			lines.append("target_map = \"%s\"" % map_path)
			lines.append("target_warp = &\"%s\"" % DOOR)
	return text.substr(0, start) + "\n".join(lines) + text.substr(end)


## Makes a map scene's properties Pokémon map properties and names its encounter table.
func _encounter_table(text: String, table: String) -> String:
	var lines: PackedStringArray = text.split("\n")
	var script_id: String = ""
	for i: int in lines.size():
		var line: String = lines[i]
		if line.begins_with("[ext_resource") and (line.contains("\"%s\"" % MAP_PROPERTIES_SCRIPT) or line.contains("\"%s\"" % BW2_PROPERTIES_SCRIPT)):
			var at: int = line.find(" id=\"") + 5
			script_id = line.substr(at, line.find("\"", at) - at)
			lines[i] = "[ext_resource type=\"Script\" path=\"%s\" id=\"%s\"]" % [BW2_PROPERTIES_SCRIPT, script_id]
	if script_id.is_empty():
		return text
	var out: PackedStringArray = PackedStringArray()
	for line: String in lines:
		if line.begins_with("encounter_table = "):
			continue
		out.append(line)
		if line == "script = ExtResource(\"%s\")" % script_id:
			out.append("encounter_table = &\"%s\"" % table)
	return "\n".join(out)


func _build(data_tiles: TileSet) -> TesseraMap:
	var source: TesseraMap = _sources["petalburg"]
	var map: TesseraMap = TesseraMap.new()
	map.name = "TestMap"
	map.camera_zoom = source.camera_zoom
	map.camera_margin = source.camera_margin
	map.properties = _properties()
	var border: Sprite2D = (source.get_node("Border") as Sprite2D).duplicate() as Sprite2D
	border.region_rect = Rect2(Vector2.ZERO, Vector2((SIZE + Vector2i(map.camera_margin, map.camera_margin) * 2) * TILE))
	border.position = Vector2(-map.camera_margin * TILE, -map.camera_margin * TILE)
	_own(map, map, border)
	var tiles: TileSet = (source.get_node("Ground") as TileMapLayer).tile_set
	for layer_name: String in ["Ground", "Cover", "Over"]:
		var layer: TileMapLayer = TileMapLayer.new()
		layer.name = layer_name
		layer.tile_set = tiles
		layer.z_index = (source.get_node(layer_name) as TileMapLayer).z_index
		_own(map, map, layer)
	for layer_name: String in [TesseraMap.COLLISION_LAYER_NAME, TesseraMap.BEHAVIOR_LAYER_NAME]:
		var data: TileMapLayer = TileMapLayer.new()
		data.name = layer_name
		data.tile_set = data_tiles
		_own(map, map, data)
	_paint(map)
	_place_player(map)
	for station: Array in STATIONS:
		_station(map, station)
	_door(map)
	var scripts: TesseraMapScripts = TesseraMapScripts.new()
	scripts.name = "Scripts"
	scripts.script_file = TEMPLATE.path_join(SCRIPT_FILE)
	_own(map, map, scripts)
	var ui: CanvasLayer = CanvasLayer.new()
	ui.name = "UI"
	_own(map, map, ui)
	var pad: TesseraTouchPad = TesseraTouchPad.new()
	pad.name = "TouchPad"
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	_own(map, ui, pad)
	var net: TesseraNetwork = TesseraNetwork.new()
	net.name = "Network"
	for file: String in EMERALD_MAPS:
		net.shared_maps.append(DEMO.path_join("maps").path_join(file))
	_own(map, map, net)
	var tags: TesseraNameTags = TesseraNameTags.new()
	tags.name = "NameTags"
	_own(map, map, tags)
	return map


func _properties() -> TBw2MapProperties:
	var props: TBw2MapProperties = TBw2MapProperties.new()
	props.place_name_key = PLACE_KEY
	props.kind = TMapProperties.Kind.ROUTE
	props.seasonal = true
	props.allow_followers = true
	props.party_followers = true
	props.allow_running = true
	props.encounter_table = TEST_MAP_TABLE
	return props


func _paint(map: TesseraMap) -> void:
	for y: int in SIZE.y:
		for x: int in SIZE.x:
			var cell: Vector2i = Vector2i(x, y)
			if x < FOREST or y < FOREST or x >= SIZE.x - FOREST or y >= SIZE.y - FOREST:
				var origin: Vector2i = FOREST_ORIGIN[1]
				_copy_cell(map, _sources[FOREST_ORIGIN[0]], origin + Vector2i(posmod(x, 2), posmod(y, 2)), cell)
			else:
				_copy_cell(map, _sources[GRASS[0]], GRASS[1], cell)
	for stamp: Array in [HOUSE, POND, LEDGE]:
		var from: Rect2i = stamp[1]
		for y: int in from.size.y:
			for x: int in from.size.x:
				_copy_cell(map, _sources[stamp[0]], from.position + Vector2i(x, y), stamp[2] + Vector2i(x, y))
	for y: int in GRASS_PATCH.size.y:
		for x: int in GRASS_PATCH.size.x:
			_copy_cell(map, _sources[TALL_GRASS[0]], TALL_GRASS[1], GRASS_PATCH.position + Vector2i(x, y))
	for station: Array in STATIONS:
		if String(station[1]).is_empty():
			_copy_cell(map, _sources[SIGN[0]], SIGN[1], station[2])
	var behavior: TileMapLayer = map.get_node(TesseraMap.BEHAVIOR_LAYER_NAME) as TileMapLayer
	for y: int in ICE.size.y:
		for x: int in ICE.size.x:
			_copy_cell(map, _sources[ICE_GROUND[0]], ICE_GROUND[1], ICE.position + Vector2i(x, y))
			behavior.set_cell(ICE.position + Vector2i(x, y), TDataTiles.SOURCE_BEHAVIOR, TDataTiles.behavior_coords(TBehavior.ICE))


func _copy_cell(map: TesseraMap, source: TesseraMap, from: Vector2i, to: Vector2i) -> void:
	for layer_name: String in ["Ground", "Cover", "Over", TesseraMap.COLLISION_LAYER_NAME]:
		var src: TileMapLayer = source.get_node(layer_name) as TileMapLayer
		var dst: TileMapLayer = map.get_node(layer_name) as TileMapLayer
		if src.get_cell_source_id(from) < 0:
			dst.erase_cell(to)
		else:
			dst.set_cell(to, src.get_cell_source_id(from), src.get_cell_atlas_coords(from))


func _place_player(map: TesseraMap) -> void:
	var player: TesseraPlayer = TesseraPlayer.new()
	player.name = "Player"
	player.sheet = _sheet(PLAYER_SHEET)
	player.facing = TDir.DOWN
	player.position = _at(DOOR_CELL + Vector2i(0, 1))
	_own(map, map, player)


func _station(map: TesseraMap, station: Array) -> void:
	var actor: TesseraActor = TesseraActor.new()
	actor.name = station[0]
	actor.facing = TDir.DOWN
	actor.position = _at(station[2])
	var sheet: String = station[1]
	if sheet.is_empty():
		actor.solid = false
		actor.turns_to_talker = false
	else:
		actor.sheet = _sheet(sheet)
	if sheet == "item_ball":
		actor.turns_to_talker = false
	_own(map, map, actor)
	var event: TesseraEvent = TesseraEvent.new()
	event.name = "Event"
	event.script_label = station[3]
	event.local_id = station[4]
	event.event_flag = station[5]
	_own(map, actor, event)


func _door(map: TesseraMap) -> void:
	var warp: TesseraWarp = TesseraWarp.new()
	warp.name = DOOR
	warp.kind = TesseraWarp.Kind.DOOR
	warp.target_map = DEMO.path_join("maps/petalburg_city.tscn")
	warp.target_warp = StringName(PETALBURG_DOOR)
	warp.arrival_facing = TDir.DOWN
	warp.position = Vector2(DOOR_CELL.x * TILE + TILE / 2.0, DOOR_CELL.y * TILE + TILE / 2.0)
	_own(map, map, warp)


func _at(cell: Vector2i) -> Vector2:
	return Vector2(cell.x * TILE + TILE / 2.0, cell.y * TILE + TILE)


func _sheet(sheet_name: String) -> Texture2D:
	return load(TEMPLATE.path_join("assets/bw2/characters").path_join(sheet_name + ".png")) as Texture2D


func _own(map: Node, parent: Node, node: Node) -> void:
	parent.add_child(node)
	node.owner = map
