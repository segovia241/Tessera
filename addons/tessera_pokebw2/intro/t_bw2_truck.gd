class_name TBw2Truck
extends RefCounted
## Emerald's moving truck (`field_special_scene.c`, `ExecuteTruckSequence`) and `setmetatile`, for the
## Pokémon module's opening:
##
## `executetrucksequence`: the door shows closed, the player can't move and the screen is black; the
## view bobs as the truck drives (`GetTruckCameraBobbingY`: down 1 pixel 5 frames out of 10, up 1
## every 120); at 150 frames it fades in; 300 frames later the truck brakes (the view pans by
## `HORIZONTAL`, a step every 6 frames, still bobbing until the pan reaches 2, then still); 90 frames
## after it stops it is unloaded, 120 more and the door opens (the exit light metatiles) and the
## player is free. The script waits for it.
##
## `setmetatile X, Y, METATILE, COLLISION`: the cell shows that metatile of the map's tileset (the
## converted Emerald tilesets keep each metatile's id); `METATILE_InsideOfTruck_*` are constants.

const HORIZONTAL: PackedInt32Array = [0, 0, 0, 0, 0, 0, 0, 0, 1, 2, 2, 2, 2, 2, 2, -1, -1, -1, 0]
const DOOR_X: int = 4
const DOOR_CLOSED: PackedInt32Array = [0x20D, 0x215, 0x21D]
const DOOR_LIGHT: PackedInt32Array = [0x208, 0x210, 0x218]
const DRIVE_FRAMES: int = 150
const FADE_FRAMES: int = 16
const BRAKE_AFTER: int = 300
const UNLOAD_AFTER: int = 90
const OPEN_AFTER: int = 120
const STEP_FRAMES: int = 6
const CONSTANTS: Dictionary[String, int] = {
	"METATILE_InsideOfTruck_DoorClosedFloor_Top": 0x20D, "METATILE_InsideOfTruck_DoorClosedFloor_Mid": 0x215,
	"METATILE_InsideOfTruck_DoorClosedFloor_Bottom": 0x21D, "METATILE_InsideOfTruck_ExitLight_Top": 0x208,
	"METATILE_InsideOfTruck_ExitLight_Mid": 0x210, "METATILE_InsideOfTruck_ExitLight_Bottom": 0x218,
}


static func register() -> void:
	TScript.register("executetrucksequence", truck_command)
	TScript.register("setmetatile", set_metatile_command)
	for name: String in CONSTANTS:
		TScript.register_constant(name, CONSTANTS[name])


static func set_metatile_command(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	if ctx.map != null:
		set_metatile(ctx.map, Vector2i(int(TScript.value(TScriptCommands.arg(a, 0))), int(TScript.value(TScriptCommands.arg(a, 1)))),
			int(TScript.value(TScriptCommands.arg(a, 2))))
	return null


## Shows metatile `id` of the map's tileset on `cell`: its bottom on Ground and its top on the layer
## it had there (Over or Cover). False when the tileset has no such metatile.
static func set_metatile(map: TesseraMap, cell: Vector2i, id: int) -> bool:
	var ground: TileMapLayer = map.get_node_or_null("Ground") as TileMapLayer
	if ground == null or ground.tile_set == null:
		return false
	var coords: Vector2i = _find(ground.tile_set, id)
	if coords.x < 0:
		return false
	ground.set_cell(cell, 0, coords)
	var top_source: TileSetAtlasSource = ground.tile_set.get_source(1) as TileSetAtlasSource if ground.tile_set.has_source(1) else null
	for layer_name: String in ["Over", "Cover"]:
		var layer: TileMapLayer = map.get_node_or_null(layer_name) as TileMapLayer
		if layer != null:
			layer.erase_cell(cell)
	var over: TileMapLayer = map.get_node_or_null("Over") as TileMapLayer
	if over != null and top_source != null and top_source.has_tile(coords):
		over.set_cell(cell, 1, coords)
	return true


static func _find(tile_set: TileSet, id: int) -> Vector2i:
	if not tile_set.has_source(0):
		return Vector2i(-1, -1)
	var source: TileSetAtlasSource = tile_set.get_source(0) as TileSetAtlasSource
	if source == null:
		return Vector2i(-1, -1)
	for i: int in source.get_tiles_count():
		var coords: Vector2i = source.get_tile_id(i)
		var data: TileData = source.get_tile_data(coords, 0)
		if data != null and int(data.get_custom_data("metatile")) == id:
			return coords
	return Vector2i(-1, -1)


static func truck_command(ctx: TScriptContext, _a: PackedStringArray) -> Variant:
	var map: TesseraMap = ctx.map
	var player: TesseraPlayer = ctx.player()
	if map == null or player == null:
		return null
	for i: int in 3:
		set_metatile(map, Vector2i(DOOR_X, 1 + i), DOOR_CLOSED[i])
	var cover: ColorRect = _black(map)
	var camera: Camera2D = player.camera if "camera" in player else null
	var state: Dictionary = {"stage": 0, "timer": 0, "bob": 0, "step": 0, "step_timer": 0, "done": false}
	var tick: Callable = _tick.bind(map, camera, cover, state)
	state["tick"] = tick
	map.get_tree().process_frame.connect(tick)
	return _waiter.bind(state, map, tick)


static func _waiter(state: Dictionary, map: TesseraMap, tick: Callable) -> bool:
	if not bool(state["done"]):
		return false
	if is_instance_valid(map) and map.get_tree().process_frame.is_connected(tick):
		map.get_tree().process_frame.disconnect(tick)
	return true


static func _black(map: TesseraMap) -> ColorRect:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 50
	layer.name = "TruckFade"
	var rect: ColorRect = ColorRect.new()
	rect.color = Color.BLACK
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(rect)
	map.add_child(layer)
	return rect


static func _bob(time: int) -> int:
	if time % 120 == 0:
		return -1
	return 1 if time % 10 <= 4 else 0


## One frame of `Task_HandleTruckSequence` and the camera tasks. The nodes come untyped: once the
## map is gone (left by a warp, the game closed) they may be freed, and a typed parameter would fail
## before the function runs; then it disconnects itself.
static func _tick(map_node: Variant, camera_node: Variant, cover_node: Variant, state: Dictionary) -> void:
	if not is_instance_valid(map_node) or bool(state["done"]):
		var tree: SceneTree = Engine.get_main_loop() as SceneTree
		var tick: Callable = state.get("tick", Callable())
		if tree != null and tick.is_valid() and tree.process_frame.is_connected(tick):
			tree.process_frame.disconnect(tick)
		return
	var map: TesseraMap = map_node as TesseraMap
	var camera: Camera2D = camera_node as Camera2D if is_instance_valid(camera_node) else null
	var cover: ColorRect = cover_node as ColorRect if is_instance_valid(cover_node) else null
	var pan: Vector2 = Vector2.ZERO
	var stage: int = int(state["stage"])
	state["timer"] = int(state["timer"]) + 1
	if stage <= 2:
		state["bob"] = int(state["bob"]) + 1
		pan.y = _bob(int(state["bob"]))
	if stage == 0 and int(state["timer"]) >= DRIVE_FRAMES:
		state["stage"] = 1
		state["timer"] = 0
	elif stage == 1:
		if is_instance_valid(cover):
			cover.color.a = maxf(0.0, 1.0 - float(state["timer"]) / FADE_FRAMES)
		if int(state["timer"]) > BRAKE_AFTER:
			state["stage"] = 2
			state["timer"] = 0
	elif stage == 2 or stage == 3:
		state["step_timer"] = int(state["step_timer"]) + 1
		if int(state["step_timer"]) > STEP_FRAMES - 1:
			state["step_timer"] = 0
			state["step"] = int(state["step"]) + 1
		var step: int = int(state["step"])
		if step >= HORIZONTAL.size():
			state["stage"] = 4
			state["timer"] = 0
		else:
			pan.x = HORIZONTAL[step]
			if stage == 2 and HORIZONTAL[step] == 2:
				state["stage"] = 3
			if stage == 3:
				pan.y = 0
	elif stage == 4 and int(state["timer"]) == UNLOAD_AFTER:
		state["stage"] = 5
		state["timer"] = 0
	elif stage == 5 and int(state["timer"]) == OPEN_AFTER:
		for i: int in 3:
			set_metatile(map, Vector2i(DOOR_X, 1 + i), DOOR_LIGHT[i])
		state["done"] = true
		if is_instance_valid(cover):
			cover.get_parent().queue_free()
	if camera != null:
		camera.offset = pan
