extends SceneTree
## A character placed here replaces the one the converter put on the same cell (with no script).
##
## Wires the opening's Emerald maps after `tools/templates/make_emerald_map2d.gd` converted them, in a
## project made from the Pokémon template (paths are the project's):
## godot --headless --path <project> -s res://tools/build_opening_maps.gd
##
## The truck's door leads to Littleroot's `TruckExit`; the houses, the lab and Oldale's mart get
## their warps both ways; Mom, the truck, the lab's aide and Poké Balls and the mart's clerk are
## placed; the house's door trigger and each map's script file (`res://maps/<map>.pks`) are set; Route
## 101 gets its wild table; Oldale's shop doors and house windows get their lights (`OLDALE_WINDOWS`).
##
## The test woods: a guide in the truck (`InsideOfTruck_WoodsGuide`) gives a test team and sends the
## player to Petalburg Woods, which gets its wild table, its music, its warps to Route 104 both ways,
## the cuttable trees' sprite and pokeemerald's trainers there (`WOODS_TRAINERS`). `-- woods` wires only
## the guide, the woods and Route 104's warps, on maps built before.

const ACTOR: String = "res://addons/tessera_runtime/nodes/tessera_actor.gd"
const WINDOW_LIGHT: String = "res://addons/tessera_runtime/effects/tessera_window_light.gd"
## Oldale's lit glass (`TesseraWindowLight`): name, top-left corner and size in map pixels, colour,
## and the values that differ from the node's (`drop`: the house fronts stand 11 px over the ground
## under their windows). The mart's door is cool blue, the Pokémon Center's a warm white, the houses'
## windows warm yellow.
const OLDALE_WINDOWS: Array[Array] = [
	["MartDoorLight", Vector2(224, 93), Vector2(16, 16), Color(0.45, 0.85, 1.0), {}],
	["CenterDoorLight", Vector2(96, 253), Vector2(16, 16), Color(1.0, 0.92, 0.8), {}],
	["HouseWindowLight", Vector2(97, 106), Vector2(14, 11), Color(1.0, 0.84, 0.52), {"drop": 11.0}],
	["HouseDoorLight", Vector2(83, 111), Vector2(10, 5), Color(1.0, 0.84, 0.52), {"drop": 12.0, "halo": 4.0, "throw_energy": 0.5}],
	["House2WindowLight", Vector2(257, 250), Vector2(14, 11), Color(1.0, 0.84, 0.52), {"drop": 11.0}],
	["House2DoorLight", Vector2(243, 255), Vector2(10, 5), Color(1.0, 0.84, 0.52), {"drop": 12.0, "halo": 4.0, "throw_energy": 0.5}],
]
const EVENT: String = "res://addons/tessera_runtime/script/nodes/tessera_event.gd"
const WARP: String = "res://addons/tessera_runtime/nodes/tessera_warp.gd"
const TRIGGER: String = "res://addons/tessera_runtime/script/nodes/tessera_script_trigger.gd"
const SCRIPTS: String = "res://addons/tessera_runtime/script/nodes/tessera_map_scripts.gd"
const BW2_PROPERTIES: String = "res://addons/tessera_pokebw2/maps/t_bw2_map_properties.gd"
const CHARACTERS: String = "res://assets/bw2/characters/"
const MUSIC: String = "res://assets/audio/music/%s.ogg"
## Each map's music (B2W2's, rendered by tools/pokebw2/import_music.py); the truck has none.
const MAP_MUSIC: Dictionary[String, String] = {
	"littleroot_town": "t_01", "littleroot_town_brendans_house_1f": "t_01", "littleroot_town_brendans_house_2f": "t_01",
	"littleroot_town_professor_birchs_lab": "labo", "route_101": "r_a", "oldale_town": "t_02", "oldale_town_mart": "t_02",
	"oldale_town_pokemon_center_1f": "pokecen", "petalburg_woods": "d_01",
}
const MACHINE: String = "res://addons/tessera_pokebw2/center/t_bw2_heal_machine.gd"
const MONITOR: String = "res://addons/tessera_pokebw2/center/t_bw2_heal_monitor.gd"
## Respawn points (cell, facing): the player's bed upstairs (Emerald's heal location of the house),
## the cell in front of the Pokémon Center's counter.
const RESPAWNS: Dictionary[String, Array] = {
	"littleroot_town_brendans_house_2f": [Vector2i(4, 2), TDir.DOWN],
	"oldale_town_pokemon_center_1f": [Vector2i(7, 4), TDir.UP],
}


## pokeemerald's trainers of Petalburg Woods (`trainer_parties.h`, `trainers.h`, the map's
## `object_events` and `scripts.inc`), with Black 2 / White 2 classes standing in for Emerald's (B2W2
## has no Bug Catcher): cell, facing (when the converter left none), the field sheet, and the field
## event's data. Emerald's Team Aqua Grunt (a story event with the Devon researcher) is left out for now.
const WOODS_TRAINERS: Array[Dictionary] = [
	{"cell": Vector2i(7, 32), "node": "BugCatcherLyle", "name": "WOODS_LYLE_NAME", "class": "youngster", "money": 4, "sight": 3,
		"party": ["Wurmple 3", "Wurmple 3", "Wurmple 3", "Wurmple 3"], "intro": "WOODS_LYLE_INTRO", "defeat": "WOODS_LYLE_DEFEAT"},
	{"cell": Vector2i(4, 14), "node": "BugCatcherJames", "name": "WOODS_JAMES_NAME", "class": "youngster", "money": 4, "sight": 3,
		"party": ["Nincada 6", "Nincada 6"], "intro": "WOODS_JAMES_INTRO", "defeat": "WOODS_JAMES_DEFEAT"},
]
## pokeemerald's items of Petalburg Woods (the map's `object_events` and `bg_events`): the item balls
## on the ground and the hidden items, each with Emerald's flag so it is taken once per save (each
## player of a multiplayer session takes its own).
const WOODS_ITEMS: Array[Dictionary] = [
	{"cell": Vector2i(45, 7), "item": "greatball", "flag": "FLAG_ITEM_PETALBURG_WOODS_GREAT_BALL"},
	{"cell": Vector2i(35, 20), "item": "xattack", "flag": "FLAG_ITEM_PETALBURG_WOODS_X_ATTACK"},
	{"cell": Vector2i(4, 8), "item": "ether", "flag": "FLAG_ITEM_PETALBURG_WOODS_ETHER"},
	{"cell": Vector2i(4, 26), "item": "parlyzheal", "flag": "FLAG_ITEM_PETALBURG_WOODS_PARALYZE_HEAL"},
	{"cell": Vector2i(39, 35), "item": "potion", "flag": "FLAG_HIDDEN_ITEM_PETALBURG_WOODS_POTION", "hidden": true},
	{"cell": Vector2i(26, 6), "item": "tinymushroom", "flag": "FLAG_HIDDEN_ITEM_PETALBURG_WOODS_TINY_MUSHROOM_1", "hidden": true},
	{"cell": Vector2i(40, 29), "item": "tinymushroom", "flag": "FLAG_HIDDEN_ITEM_PETALBURG_WOODS_TINY_MUSHROOM_2", "hidden": true},
	{"cell": Vector2i(4, 19), "item": "pokeball", "flag": "FLAG_HIDDEN_ITEM_PETALBURG_WOODS_POKE_BALL", "hidden": true},
]
## The woods' signs (`Sign1` at 14,32 and `Sign2` at 11,8 from the converter) and their scripts.
const WOODS_SIGNS: Dictionary[String, String] = {"Sign1": "PetalburgWoods_Sign1", "Sign2": "PetalburgWoods_Sign2"}
const FIELD_EVENT: String = "res://addons/tessera_pokebw2/field/t_bw2_field_event.gd"
const OBJECTS: String = "res://assets/emerald/objects/"


func _init() -> void:
	if OS.get_cmdline_user_args().has("woods"):
		var truck: TesseraMap = _open("inside_of_truck")
		_truck_guide(truck)
		_save(truck, "inside_of_truck")
		_woods()
		_route_104()
		quit()
		return
	_truck()
	_littleroot()
	_house_1f()
	_house_2f()
	_lab()
	_route_101()
	_oldale()
	_mart()
	_pokemon_center()
	_woods()
	_route_104()
	quit()


func _open(map_name: String) -> TesseraMap:
	return (load("res://maps/%s.tscn" % map_name) as PackedScene).instantiate() as TesseraMap


func _save(map: TesseraMap, map_name: String) -> void:
	_set_scripts(map, "res://maps/%s.pks" % map_name)
	_bw2_properties(map)
	if RESPAWNS.has(map_name):
		map.properties.set("respawn_x", (RESPAWNS[map_name][0] as Vector2i).x)
		map.properties.set("respawn_y", (RESPAWNS[map_name][0] as Vector2i).y)
		map.properties.set("respawn_facing", RESPAWNS[map_name][1])
	if MAP_MUSIC.has(map_name) and ResourceLoader.exists(MUSIC % MAP_MUSIC[map_name]):
		map.get_properties().music = load(MUSIC % MAP_MUSIC[map_name]) as AudioStream
	for node: Node in map.find_children("*", "", true, false):
		node.owner = map
	var packed: PackedScene = PackedScene.new()
	packed.pack(map)
	print("saved ", map_name, " ", error_string(ResourceSaver.save(packed, "res://maps/%s.tscn" % map_name)))
	map.free()


static func cell_center(cell: Vector2i) -> Vector2:
	return Vector2(cell.x * 16 + 8, cell.y * 16 + 8)


static func feet(cell: Vector2i) -> Vector2:
	return Vector2(cell.x * 16 + 8, (cell.y + 1) * 16)


## Points `warp_name` at `target_warp` of `target`. Where the player comes in at a warp is the
## arriving warp's own business (set by the map converter as in pokeemerald: out of a door one cell
## down, on an arrow mat); `facing` only overrides it for arrivals the converter cannot know.
func _link(map: TesseraMap, warp_name: String, target: String, target_warp: String, facing: int = TDir.NONE) -> void:
	var warp: TesseraWarp = map.get_node_or_null(warp_name) as TesseraWarp
	if warp == null:
		push_error("no %s in %s" % [warp_name, map.name])
		return
	warp.target_map = "res://maps/%s.tscn" % target
	warp.target_warp = StringName(target_warp)
	if facing != TDir.NONE:
		warp.arrival_facing = facing


func _arrival(map: TesseraMap, node_name: String, cell: Vector2i, facing: int) -> void:
	var warp: TesseraWarp = (load(WARP) as GDScript).new() as TesseraWarp
	warp.name = node_name
	warp.position = cell_center(cell)
	warp.arrival_facing = facing
	map.add_child(warp)


func _actor(map: TesseraMap, node_name: String, cell: Vector2i, sheet: String, label: String, local_id: int, flag: String = "",
		facing: int = TDir.DOWN, solid: bool = true) -> TesseraActor:
	for other: Node in map.get_children():
		if other is TesseraActor and not other is TesseraPlayer and (other as Node2D).position == feet(cell):
			map.remove_child(other)
			other.free()
	var actor: TesseraActor = (load(ACTOR) as GDScript).new() as TesseraActor
	actor.name = node_name
	actor.position = feet(cell)
	if not sheet.is_empty():
		actor.sheet = load(sheet) as Texture2D
	actor.facing = facing
	actor.solid = solid
	map.add_child(actor)
	var event: TesseraEvent = (load(EVENT) as GDScript).new() as TesseraEvent
	event.name = "Event"
	event.script_label = label
	event.local_id = local_id
	event.event_flag = flag
	actor.add_child(event)
	return actor


func _trigger(map: TesseraMap, node_name: String, cell: Vector2i, size: Vector2i, label: String, variable: String, value: int) -> void:
	var trigger: TesseraScriptTrigger = (load(TRIGGER) as GDScript).new() as TesseraScriptTrigger
	trigger.name = node_name
	trigger.position = cell_center(cell)
	trigger.size = size
	trigger.script_label = label
	trigger.trigger_var = variable
	trigger.trigger_value = value
	map.add_child(trigger)


func _set_scripts(map: TesseraMap, path: String) -> void:
	var node: TesseraMapScripts = map.get_node_or_null("Scripts") as TesseraMapScripts
	if node == null:
		node = (load(SCRIPTS) as GDScript).new() as TesseraMapScripts
		node.name = "Scripts"
		map.add_child(node)
	node.script_file = path


func _player_at(map: TesseraMap, cell: Vector2i, facing: int) -> void:
	for player: TesseraPlayer in map.find_children("*", "TesseraPlayer", true, false):
		player.position = feet(cell)
		player.facing = facing


func _truck() -> void:
	var map: TesseraMap = _open("inside_of_truck")
	_player_at(map, Vector2i(3, 2), TDir.RIGHT)
	for box_name: String in ["MovingBox", "MovingBox2", "MovingBox3"]:
		var box: TesseraActor = map.get_node_or_null(box_name) as TesseraActor
		if box != null:
			box.sheet = load("res://assets/emerald/objects/moving_box.png") as Texture2D
			box.turns_to_talker = false
			box.movement = TesseraActor.Movement.FACE
	for i: int in 3:
		_link(map, "warp_%d" % i, "littleroot_town", "TruckExit", TDir.RIGHT)
	map.get_properties().show_place_name = false
	_truck_guide(map)
	_save(map, "inside_of_truck")


func _littleroot() -> void:
	var map: TesseraMap = _open("littleroot_town")
	_arrival(map, "TruckExit", Vector2i(3, 10), TDir.NONE)
	var truck: TesseraActor = _actor(map, "MovingTruck", Vector2i(2, 10), "res://assets/emerald/objects/truck.png", "", 5,
		"FLAG_HIDE_LITTLEROOT_TOWN_BRENDANS_HOUSE_TRUCK")
	truck.turns_to_talker = false
	_actor(map, "Mom", Vector2i(5, 8), CHARACTERS + "mom.png", "", 4, "FLAG_HIDE_LITTLEROOT_TOWN_MOM_OUTSIDE")
	_link(map, "warp_1", "littleroot_town_brendans_house_1f", "warp_1")
	_link(map, "warp_2", "littleroot_town_professor_birchs_lab", "warp_0")
	_save(map, "littleroot_town")


func _house_1f() -> void:
	var map: TesseraMap = _open("littleroot_town_brendans_house_1f")
	_link(map, "warp_0", "littleroot_town", "warp_1")
	_link(map, "warp_1", "littleroot_town", "warp_1")
	_link(map, "warp_2", "littleroot_town_brendans_house_2f", "warp_0")
	_actor(map, "Mom", Vector2i(9, 7), CHARACTERS + "mom.png", "House1F_Mom", 1, "", TDir.LEFT)
	_trigger(map, "StayInside", Vector2i(8, 7), Vector2i(1, 1), "House1F_GoSeeRoom", "VAR_LITTLEROOT_INTRO_STATE", 4)
	map.get_properties().show_place_name = false
	_save(map, "littleroot_town_brendans_house_1f")


func _house_2f() -> void:
	var map: TesseraMap = _open("littleroot_town_brendans_house_2f")
	_link(map, "warp_0", "littleroot_town_brendans_house_1f", "warp_2")
	map.get_properties().show_place_name = false
	_save(map, "littleroot_town_brendans_house_2f")


func _lab() -> void:
	var map: TesseraMap = _open("littleroot_town_professor_birchs_lab")
	_link(map, "warp_0", "littleroot_town", "warp_2")
	_link(map, "warp_1", "littleroot_town", "warp_2")
	_actor(map, "Aide", Vector2i(9, 8), CHARACTERS + "scientist_m.png", "Lab_Aide", 1)
	_actor(map, "BallSnivy", Vector2i(5, 4), CHARACTERS + "item_ball.png", "Lab_BallSnivy", 2, "FLAG_TAKEN_STARTER_SNIVY", TDir.DOWN).turns_to_talker = false
	_actor(map, "BallTepig", Vector2i(6, 4), CHARACTERS + "item_ball.png", "Lab_BallTepig", 3, "FLAG_TAKEN_STARTER_TEPIG", TDir.DOWN).turns_to_talker = false
	_actor(map, "BallOshawott", Vector2i(7, 4), CHARACTERS + "item_ball.png", "Lab_BallOshawott", 4, "FLAG_TAKEN_STARTER_OSHAWOTT", TDir.DOWN).turns_to_talker = false
	map.get_properties().show_place_name = false
	_save(map, "littleroot_town_professor_birchs_lab")


## Gives the map the Pokémon module's properties (respawn point, wild table...) keeping the rest.
func _bw2_properties(map: TesseraMap) -> void:
	var old: TMapProperties = map.get_properties()
	if old.get_script() == load(BW2_PROPERTIES):
		return
	var props: TMapProperties = (load(BW2_PROPERTIES) as GDScript).new() as TMapProperties
	for property: Dictionary in old.get_property_list():
		if int(property.get("usage", 0)) & PROPERTY_USAGE_STORAGE != 0 and str(property.name) != "script":
			props.set(property.name, old.get(property.name))
	map.properties = props


func _route_101() -> void:
	var map: TesseraMap = _open("route_101")
	_bw2_properties(map)
	map.properties.set("encounter_table", &"route_101")
	_save(map, "route_101")


func _oldale() -> void:
	var map: TesseraMap = _open("oldale_town")
	_link(map, "warp_3", "oldale_town_mart", "warp_0")
	_link(map, "warp_2", "oldale_town_pokemon_center_1f", "warp_0")
	for entry: Array in OLDALE_WINDOWS:
		var old: Node = map.get_node_or_null(str(entry[0]))
		if old != null:
			map.remove_child(old)
			old.free()
		var light: Node2D = (load(WINDOW_LIGHT) as GDScript).new() as Node2D
		light.name = str(entry[0])
		light.position = entry[1] as Vector2
		light.set("size", entry[2] as Vector2)
		light.set("colour", entry[3] as Color)
		var values: Dictionary = entry[4] as Dictionary
		for key: Variant in values:
			light.set(str(key), values[key])
		map.add_child(light)
	_save(map, "oldale_town")


func _pokemon_center() -> void:
	var map: TesseraMap = _open("oldale_town_pokemon_center_1f")
	_link(map, "warp_0", "oldale_town", "warp_2")
	_link(map, "warp_1", "oldale_town", "warp_2")
	_actor(map, "Nurse", Vector2i(7, 2), CHARACTERS + "nurse.png", "PokemonCenter_Nurse", 1, "", TDir.DOWN)
	_actor(map, "PC", Vector2i(10, 1), "", "PokemonCenter_PC", 2, "", TDir.DOWN)
	var machine: Node2D = (load(MACHINE) as GDScript).new() as Node2D
	machine.name = "HealMachine"
	machine.position = Vector2(93, 36)
	machine.set("first_ball", Vector2.ZERO)
	map.add_child(machine)
	var monitor: Node2D = (load(MONITOR) as GDScript).new() as Node2D
	monitor.name = "HealMonitor"
	monitor.position = Vector2(120, 12)
	monitor.set("cells", Vector2i(2, 1))
	map.add_child(monitor)
	map.get_properties().show_place_name = false
	_save(map, "oldale_town_pokemon_center_1f")


func _mart() -> void:
	var map: TesseraMap = _open("oldale_town_mart")
	_link(map, "warp_0", "oldale_town", "warp_3")
	_link(map, "warp_1", "oldale_town", "warp_3")
	_actor(map, "Clerk", Vector2i(1, 3), CHARACTERS + "clerk_m.png", "OldaleMart_Clerk", 1, "", TDir.RIGHT)
	map.get_properties().show_place_name = false
	_save(map, "oldale_town_mart")


## The guide in the truck that sends the player to the test woods (`InsideOfTruck_WoodsGuide`).
func _truck_guide(map: TesseraMap) -> void:
	_actor(map, "WoodsGuide", Vector2i(1, 2), CHARACTERS + "scientist_m.png", "InsideOfTruck_WoodsGuide", 4, "", TDir.RIGHT)


func _woods() -> void:
	var map: TesseraMap = _open("petalburg_woods")
	_bw2_properties(map)
	map.properties.set("encounter_table", &"petalburg_woods")
	for i: int in 6:
		_link(map, "warp_%d" % i, "route_104", "warp_%d" % (i + 2))
	_arrival(map, "TestArrival", Vector2i(16, 37), TDir.UP)
	for tree: Node in map.get_children():
		if tree is TesseraActor and str(tree.name).begins_with("CuttableTree"):
			(tree as TesseraActor).sheet = load(OBJECTS + "cuttable_tree.png") as Texture2D
			(tree as TesseraActor).turns_to_talker = false
			(tree as TesseraActor).movement = TesseraActor.Movement.FACE
	for info: Dictionary in WOODS_TRAINERS:
		_woods_trainer(map, info)
	for i: int in WOODS_ITEMS.size():
		_woods_item(map, WOODS_ITEMS[i], 20 + i)
	for sign_name: String in WOODS_SIGNS:
		var board: TesseraActor = map.get_node_or_null(sign_name) as TesseraActor
		if board != null and board.get_node_or_null("Event") == null:
			var event: TesseraEvent = (load(EVENT) as GDScript).new() as TesseraEvent
			event.name = "Event"
			event.script_label = WOODS_SIGNS[sign_name]
			board.add_child(event)
	_save(map, "petalburg_woods")


## An item of `WOODS_ITEMS`: the item ball the converter put on its cell, or for a hidden item an
## invisible character that does not block, given an event with the item's flag and a field event.
func _woods_item(map: TesseraMap, info: Dictionary, local_id: int) -> void:
	var cell: Vector2i = info.cell
	var hidden: bool = bool(info.get("hidden", false))
	var actor: TesseraActor = null
	for other: Node in map.get_children():
		if other is TesseraActor and not other is TesseraPlayer and (other as Node2D).position == feet(cell):
			actor = other as TesseraActor
	if actor == null:
		actor = _actor(map, "HiddenItem%d" % local_id if hidden else "ItemBall%d" % local_id, cell,
			"" if hidden else CHARACTERS + "item_ball.png", "", local_id, str(info.flag))
		if hidden:
			actor.solid = false
	else:
		var event: TesseraEvent = (load(EVENT) as GDScript).new() as TesseraEvent
		event.name = "Event"
		event.local_id = local_id
		event.event_flag = str(info.flag)
		actor.add_child(event)
	actor.turns_to_talker = false
	var data: Node = (load(FIELD_EVENT) as GDScript).new() as Node
	data.name = "Pokemon"
	data.set("kind", TBw2FieldEvent.Kind.HIDDEN_ITEM if hidden else TBw2FieldEvent.Kind.ITEM)
	data.set("item", info.item)
	actor.add_child(data)


## A trainer of `WOODS_TRAINERS`: the character the converter put on its cell (with Emerald's
## movement) or a new one, given an event and its field event data.
func _woods_trainer(map: TesseraMap, info: Dictionary) -> void:
	var cell: Vector2i = info.cell
	var actor: TesseraActor = null
	for other: Node in map.get_children():
		if other is TesseraActor and not other is TesseraPlayer and (other as Node2D).position == feet(cell):
			actor = other as TesseraActor
	if actor == null:
		actor = _actor(map, str(info.node), cell, CHARACTERS + "%s.png" % str(info.get("sheet", "youngster")), "", 0, "",
			int(info.get("facing", TDir.DOWN)))
	elif actor.get_node_or_null("Event") == null:
		var event: TesseraEvent = (load(EVENT) as GDScript).new() as TesseraEvent
		event.name = "Event"
		actor.add_child(event)
	actor.name = str(info.node)
	var data: Node = (load(FIELD_EVENT) as GDScript).new() as Node
	data.name = "Pokemon"
	data.set("kind", TBw2FieldEvent.Kind.TRAINER)
	data.set("trainer_name", info.name)
	data.set("trainer_class", info["class"])
	data.set("money_base", info.money)
	data.set("sight", info.sight)
	data.set("party", PackedStringArray(info.party))
	data.set("intro_text", info.intro)
	data.set("defeat_text", info.defeat)
	actor.add_child(data)


## Route 104's doors into the woods (Emerald's warps 2 to 7) lead to the woods' warps 0 to 5.
func _route_104() -> void:
	var map: TesseraMap = _open("route_104")
	for i: int in 6:
		_link(map, "warp_%d" % (i + 2), "petalburg_woods", "warp_%d" % i)
	_save(map, "route_104")
