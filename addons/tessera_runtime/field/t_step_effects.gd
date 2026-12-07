class_name TStepEffects
extends RefCounted
## Little animations where characters step: rustling grass, ripples, footprints. A game lists them
## in `file` (written by Tessera's map editor), one per behavior: the sprite sheet (frames in a
## row), the frame size and count, the seconds per frame, whether it is drawn in front of the
## character (grass over its feet) or behind it, whether it keeps its last frame while the
## character stays on the cell (Emerald's tall grass), how long its last frame stays fading out after
## it plays (`linger`, footprints) and whether it turns with the way the character walks (`turn`: the
## sheet is drawn for walking down, footprints) or has a row for each way (`directions`: down, up,
## left, right). `attach` makes a map play them when any of its characters enters a cell with that
## behavior, and the soft grounds' (`TSoftGrounds`): a splash on the cell entered, a footprint on the
## soft cell just left.

## The project's effects file (`res://data/step_effects.json`); tests point it elsewhere.
static var file: String = "res://data/step_effects.json"

## One effect of the file.
class Effect:
	extends RefCounted
	var behavior: String = ""
	var sheet: String = ""
	var frame_size: Vector2i = Vector2i(16, 16)
	var frames: int = 1
	var seconds: float = 0.1
	var front: bool = true
	var hold: bool = false
	## Seconds the last frame stays, fading out, once the frames have played (0: gone at once).
	var linger: float = 0.0
	## Whether the sprite turns with the character's facing (the sheet drawn facing down).
	var turn: bool = false
	## Whether the sheet has a row of frames for each way the character walks (down, up, left, right).
	var directions: bool = false
	## A tint over the sheet.
	var color: Color = Color.WHITE
	## Waits, unseen, until the character has walked onto the cell, then plays (a splash at the feet).
	var on_arrival: bool = false
	## Pixels the picture is moved from its place, without changing how it is sorted.
	var shift: Vector2 = Vector2.ZERO
	var texture: Texture2D = null

	static func from_dictionary(data: Dictionary) -> Effect:
		var effect: Effect = Effect.new()
		effect.behavior = str(data.get("behavior", ""))
		effect.sheet = str(data.get("sheet", ""))
		var size: Array = data.get("frame", [16, 16]) as Array if data.get("frame") is Array else [16, 16]
		effect.frame_size = Vector2i(int(size[0]), int(size[1])) if size.size() == 2 else Vector2i(16, 16)
		effect.frames = maxi(1, int(data.get("frames", 1)))
		effect.seconds = maxf(0.01, float(data.get("seconds", 0.1)))
		effect.front = data.get("front", true) == true
		effect.hold = data.get("hold", false) == true
		effect.linger = maxf(0.0, float(data.get("linger", 0.0)))
		effect.turn = data.get("turn", false) == true
		effect.directions = data.get("directions", false) == true
		return effect

	func to_dictionary() -> Dictionary:
		var data: Dictionary = {"behavior": behavior, "sheet": sheet, "frame": [frame_size.x, frame_size.y], "frames": frames,
			"seconds": seconds, "front": front, "hold": hold}
		if linger > 0.0:
			data["linger"] = linger
		if turn:
			data["turn"] = true
		if directions:
			data["directions"] = true
		return data

static var _by_behavior: Dictionary[int, Effect] = {}
static var _loaded_from: String = ""


## The effects of a file (`file` by default), in its order.
static func read(path: String = "") -> Array[Effect]:
	if path.is_empty():
		path = file
	var out: Array[Effect] = []
	if not FileAccess.file_exists(path):
		return out
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data is Array:
		for item: Variant in data:
			if item is Dictionary:
				out.append(Effect.from_dictionary(item as Dictionary))
	return out


## Writes `effects` to a file. Returns an error.
static func write(path: String, effects: Array[Effect]) -> Error:
	var data: Array = []
	for effect: Effect in effects:
		data.append(effect.to_dictionary())
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var out: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if out == null:
		return FileAccess.get_open_error()
	out.store_string(JSON.stringify(data, "\t"))
	out.close()
	return OK


## The effect of a behavior id, from `file` (read once), or null.
static func for_behavior(id: int) -> Effect:
	if _loaded_from != file:
		load_effects()
	return _by_behavior.get(id)


## Reads `file` again and loads its sheets.
static func load_effects() -> void:
	_loaded_from = file
	_by_behavior.clear()
	for effect: Effect in read(file):
		var id: int = TBehavior.id_of(effect.behavior)
		if id < 0 or not ResourceLoader.exists(effect.sheet):
			continue
		effect.texture = load(effect.sheet) as Texture2D
		if effect.texture != null:
			_by_behavior[id] = effect


## Plays the effects on `map`: when one of its characters enters a cell whose behavior has one.
## The map is kept by its instance id: its world may outlive it (a multiplayer host keeps the world
## of a map nobody shows, to check the steps of the players there), and a freed map bound to the
## signal would fail to convert before the handler could check it.
static func attach(map: TesseraMap) -> void:
	var handler: Callable = _on_cell_entered.bind(map.get_instance_id())
	if map.world == null or map.world.cell_entered.is_connected(handler):
		return
	map.world.cell_entered.connect(handler)


static func _on_cell_entered(actor: TActor, cell: Vector2i, behavior: int, map_id: int) -> void:
	var map: TesseraMap = instance_from_id(map_id) as TesseraMap if is_instance_id_valid(map_id) else null
	if map == null or not map.is_inside_tree() or map.node_for_actor(actor) == null:
		return
	play(for_behavior(behavior), actor, cell, map)
	if actor.swimming or (actor.is_moving() and TMotion.is_jump(actor.motion)):
		return
	var ground: TSoftGround = TSoftGrounds.for_behavior(behavior)
	if ground != null:
		play(ground.splash_effect(), actor, cell, map)
	var left: Vector2i = actor.previous_cell
	if actor.is_moving() and left != cell and absi(left.x - cell.x) + absi(left.y - cell.y) == 1 and map.grid != null:
		var left_ground: TSoftGround = TSoftGrounds.for_behavior(map.grid.behavior_at(left))
		if left_ground != null:
			play(left_ground.footprint_effect(), actor, left, map)


## Plays `effect` (when not null) on `cell` of `map` for `actor`.
static func play(effect: Effect, actor: TActor, cell: Vector2i, map: TesseraMap) -> void:
	if effect == null or effect.texture == null:
		return
	var sprite: TStepEffectSprite = TStepEffectSprite.new()
	sprite.setup(effect, actor, cell, map)
	map.add_child(sprite)
