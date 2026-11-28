class_name TCutsceneCamera
extends Camera2D
## The camera of a cutscene. Normally the view follows the player (its camera); a script can take
## the view off it and move it on its own (pokeemerald's camera object):
## - `camerafree`: the view stays where it is, no longer following the player;
## - `cameramoveto X, Y[, SPEED]`: glides to the middle of cell X, Y; `cameramovetoxy X, Y[, SPEED]`
##   to the map pixel X, Y; `cameramoveby DX, DY[, SPEED]` by cells. SPEED in cells per second
##   (`DEFAULT_SPEED`, a walking step's). They free the camera first when it follows the player;
## - `camerawait`: waits until it gets there;
## - `camerabind ID`: follows that character (`PLAYER`/0 is the player); `camerareturn[ SPEED]`
##   glides back to the player and gives the view back to its camera;
## - `camerashake POWER, FRAMES`: shakes whichever camera is in use, POWER pixels for FRAMES ticks.
## The specials `SpawnCameraObject` and `RemoveCameraObject` free it and give it back at once.
## The view stays inside the map's limits, as the player's camera does.

const NODE_NAME: String = "CutsceneCamera"
const DEFAULT_SPEED: float = 3.75

var map: TesseraMap = null
var follow: Node2D = null
var target: Vector2 = Vector2.ZERO
var speed_px: float = 0.0
var moving: bool = false
var returning: bool = false
var shake_power: float = 0.0
var shake_ticks: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


static func register() -> void:
	TScript.register("camerafree", _free)
	TScript.register("cameramoveto", _move_to_cell)
	TScript.register("cameramovetoxy", _move_to_pixel)
	TScript.register("cameramoveby", _move_by)
	TScript.register("camerawait", _wait)
	TScript.register("camerareturn", _return)
	TScript.register("camerabind", _bind)
	TScript.register("camerashake", _shake)
	TScript.register_special("SpawnCameraObject", _spawn_special)
	TScript.register_special("RemoveCameraObject", _remove_special)


static func _free(ctx: TScriptContext, _a: PackedStringArray) -> Variant:
	take(ctx.map)
	return null


static func _spawn_special(ctx: TScriptContext) -> Variant:
	take(ctx.map)
	return 0


static func _remove_special(ctx: TScriptContext) -> Variant:
	give_back(ctx.map)
	return 0


## The cutscene camera of `on_map`, or null when the view follows the player.
static func of(on_map: TesseraMap) -> TCutsceneCamera:
	return on_map.get_node_or_null(NODE_NAME) as TCutsceneCamera if on_map != null else null


## Takes the view off the player's camera, where it is now. Returns the cutscene camera.
static func take(on_map: TesseraMap) -> TCutsceneCamera:
	if on_map == null:
		return null
	var existing: TCutsceneCamera = of(on_map)
	if existing != null:
		existing.follow = null
		existing.returning = false
		return existing
	var made: TCutsceneCamera = TCutsceneCamera.new()
	made.name = NODE_NAME
	made.map = on_map
	var player: TesseraPlayer = _local_player(on_map)
	var current: Camera2D = player.camera if player != null and player.camera != null else on_map.get_viewport().get_camera_2d()
	on_map.add_child(made, false, Node.INTERNAL_MODE_BACK)
	if current != null:
		made.zoom = current.zoom
		made.limit_left = current.limit_left
		made.limit_top = current.limit_top
		made.limit_right = current.limit_right
		made.limit_bottom = current.limit_bottom
		made.global_position = current.get_screen_center_position()
	made.target = made.global_position
	made.make_current()
	return made


## Gives the view back to the player's camera at once.
static func give_back(on_map: TesseraMap) -> void:
	var cutscene: TCutsceneCamera = of(on_map)
	if cutscene == null:
		return
	var player: TesseraPlayer = _local_player(on_map)
	if player != null and player.camera != null:
		player.camera.make_current()
	cutscene.name = NODE_NAME + "Gone"
	cutscene.set_process(false)
	cutscene.queue_free()


## Glides to `where` (global) at `cells_per_second`.
func glide_to(where: Vector2, cells_per_second: float) -> void:
	follow = null
	target = where
	speed_px = maxf(0.01, cells_per_second) * float(map.get_tile_size())
	moving = true


func _process(delta: float) -> void:
	if follow != null and is_instance_valid(follow):
		global_position = _view_point(follow)
	elif moving:
		global_position = global_position.move_toward(target, speed_px * delta)
		if global_position.distance_to(target) < 0.5:
			global_position = target
			moving = false
			if returning:
				TCutsceneCamera.give_back(map)
				return
	if shake_ticks > 0:
		shake_ticks -= 1
		offset = Vector2(_rng.randf_range(-shake_power, shake_power), _rng.randf_range(-shake_power, shake_power))
	else:
		offset = Vector2.ZERO


## Where the view centers on a character: its camera's spot (half a cell up from its feet).
func _view_point(node: Node2D) -> Vector2:
	return node.global_position + Vector2(0, -map.get_tile_size() / 2.0)


static func _local_player(on_map: TesseraMap) -> TesseraPlayer:
	for player: TesseraPlayer in on_map.get_players():
		if player.player_controller != null and player.actor != null and player.actor.controller == player.player_controller:
			return player
	return null


static func _speed(a: PackedStringArray, index: int) -> float:
	var given: String = TScriptCommands.arg(a, index)
	return float(TScript.value(given)) if not given.is_empty() else DEFAULT_SPEED


static func _move_to_cell(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var camera: TCutsceneCamera = take(ctx.map)
	if camera == null:
		return null
	var cell: Vector2i = Vector2i(TScript.value(TScriptCommands.arg(a, 0, "0")), TScript.value(TScriptCommands.arg(a, 1, "0")))
	var tile: float = float(ctx.map.get_tile_size())
	camera.glide_to(ctx.map.to_global(Vector2(cell) * tile + Vector2(tile, tile) / 2.0), _speed(a, 2))
	return null


static func _move_to_pixel(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var camera: TCutsceneCamera = take(ctx.map)
	if camera == null:
		return null
	var at: Vector2 = Vector2(TScript.value(TScriptCommands.arg(a, 0, "0")), TScript.value(TScriptCommands.arg(a, 1, "0")))
	camera.glide_to(ctx.map.to_global(at), _speed(a, 2))
	return null


static func _move_by(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var camera: TCutsceneCamera = take(ctx.map)
	if camera == null:
		return null
	var by: Vector2 = Vector2(TScript.value(TScriptCommands.arg(a, 0, "0")), TScript.value(TScriptCommands.arg(a, 1, "0"))) * float(ctx.map.get_tile_size())
	var start: Vector2 = camera.target if camera.moving else camera.global_position
	camera.glide_to(start + by, _speed(a, 2))
	return null


static func _wait(ctx: TScriptContext, _a: PackedStringArray) -> Variant:
	var current_map: TesseraMap = ctx.map
	return func() -> bool:
		var camera: TCutsceneCamera = of(current_map)
		return camera == null or not camera.moving


static func _return(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var camera: TCutsceneCamera = of(ctx.map)
	var player: TesseraPlayer = _local_player(ctx.map)
	if camera == null or player == null:
		return null
	camera.glide_to(camera._view_point(player), _speed(a, 0))
	camera.returning = true
	return null


static func _bind(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var id: String = TScriptCommands.arg(a, 0, "0")
	var node: TesseraActor = TScriptCommands.object_of(ctx, id)
	if node == null or node == _local_player(ctx.map):
		give_back(ctx.map)
		return null
	var camera: TCutsceneCamera = take(ctx.map)
	if camera != null:
		camera.moving = false
		camera.follow = node
	return null


static func _shake(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var power: float = float(TScript.value(TScriptCommands.arg(a, 0, "2")))
	var ticks: int = TScript.value(TScriptCommands.arg(a, 1, "30"))
	var camera: TCutsceneCamera = of(ctx.map)
	if camera == null:
		camera = take(ctx.map)
		camera.follow = _local_player(ctx.map)
	camera.shake_power = power
	camera.shake_ticks = ticks
	return null
