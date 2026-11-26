class_name TScriptFixtures
extends RefCounted

const TOWN: String = "res://tests/fixtures/script/town.pks"
const SOUND: String = "res://tests/fixtures/script/blip.wav"


static func tileset() -> TileSet:
	var tiles: TileSet = TileSet.new()
	tiles.tile_size = Vector2i(16, 16)
	var source: TileSetAtlasSource = TileSetAtlasSource.new()
	source.texture = ImageTexture.create_from_image(Image.create(16, 16, false, Image.FORMAT_RGBA8))
	source.texture_region_size = Vector2i(16, 16)
	tiles.add_source(source, 0)
	source.create_tile(Vector2i(0, 0))
	return tiles


static func at(cell: Vector2i) -> Vector2:
	return Vector2(cell.x * 16 + 8, cell.y * 16 + 16)


static func actor(actor_name: String, cell: Vector2i, facing: int = TDir.DOWN) -> TesseraActor:
	var node: TesseraActor = TesseraActor.new()
	node.name = actor_name
	node.facing = facing
	node.position = at(cell)
	return node


static func event(node: TesseraActor, local_id: int, script_label: String = "", message: String = "", event_flag: String = "") -> TesseraEvent:
	var made: TesseraEvent = TesseraEvent.new()
	made.name = &"Event"
	made.local_id = local_id
	made.script_label = script_label
	made.message = message
	made.event_flag = event_flag
	node.add_child(made)
	return made


static func town(script_file: String = TOWN) -> TesseraMap:
	var map: TesseraMap = TesseraMap.new()
	map.name = &"Town"
	var ground: TileMapLayer = TileMapLayer.new()
	ground.tile_set = tileset()
	map.add_child(ground)
	for y: int in 7:
		for x: int in 9:
			ground.set_cell(Vector2i(x, y), 0, Vector2i(0, 0))
	var player: TesseraPlayer = TesseraPlayer.new()
	player.name = &"Player"
	player.camera_follow = false
	player.facing = TDir.RIGHT
	player.position = at(Vector2i(2, 3))
	map.add_child(player)
	var guard: TesseraActor = actor("Guard", Vector2i(4, 3), TDir.DOWN)
	map.add_child(guard)
	event(guard, 2, "Town_Guard")
	var ball: TesseraActor = actor("Ball", Vector2i(2, 1))
	ball.turns_to_talker = false
	map.add_child(ball)
	event(ball, 3, "Town_Ball", "", "FLAG_TOWN_BALL")
	var sign_post: TesseraActor = actor("Sign", Vector2i(6, 1))
	sign_post.turns_to_talker = false
	map.add_child(sign_post)
	event(sign_post, 0, "", "A sign for {PLAYER}.")
	var walker: TesseraActor = actor("Walker", Vector2i(7, 5))
	walker.actor_id = 9
	walker.movement = TesseraActor.Movement.LOOK_AROUND
	map.add_child(walker)
	if not script_file.is_empty():
		var scripts: TesseraMapScripts = TesseraMapScripts.new()
		scripts.name = &"Scripts"
		scripts.script_file = script_file
		map.add_child(scripts)
	var trigger: TesseraScriptTrigger = TesseraScriptTrigger.new()
	trigger.name = &"Trigger"
	trigger.position = Vector2(6 * 16 + 8, 4 * 16 + 8)
	trigger.size = Vector2i(2, 1)
	trigger.script_label = "Town_Trigger"
	trigger.done_flag = "FLAG_TOWN_TRIGGERED"
	map.add_child(trigger)
	return map


static func player_of(map: TesseraMap) -> TesseraPlayer:
	return map.get_node("Player") as TesseraPlayer


static func named(map: TesseraMap, node_name: String) -> TesseraActor:
	return map.get_node(node_name) as TesseraActor
