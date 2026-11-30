class_name TBw2EncounterTransition
extends Control
## The screen effect between the map and a wild battle, after B2W2's encounter effects
## (`src/ov036/enceff.c`, `EventBattleCall_DecideEnvWild`; `src/ov148`..`ov154`): two white flashes
## over the map, a capture of the screen, then the capture moves by the terrain and the screen fades
## out. `covered` is emitted once the screen is fully covered (the battle starts under it); `release`
## fades the cover away and `finished` follows. Everything runs on physics ticks (60 per second).
##
## - `GRASS` (B2W2's model 7, `ee_yasei1`) and `DARK_GRASS` (model 9, double battles in dark grass):
##   B2W2 deforms the capture with a skinned 3D plane for 30 frames and starts the white fade 20
##   frames before the end; here the capture zooms in and turns.
## - `WATER` (`encounter_effect_ripple.c`, `EncEffRipple_InitWhite`): drops fall in the middle of a
##   33x25 mesh of the capture every 8 frames, 7 of them, the water spreads to the neighbours and the
##   white fade starts at frame 50. Ported as it is.
## - `CAVE` (B2W2's cut-in 25, 3D models and particles that are not extracted): the capture breaks in
##   cells that turn and shrink one after another (`encounter_effect_cells.c`), then black.
## - `TRAINER` (B2W2's model 5, `ee_trnor`, a trainer battle outdoors, `EventBattleCall_DecideEnvTrainer`):
##   measured on the real game, the capture zooms in for 6 frames, back over 8, then its middle
##   shrinks toward the player to 0.3 with the edges held, so the map streaks into a tunnel; the white
##   fade starts at frame 22 and takes 28. Here a grid of the capture is pulled the same way
##   (`trainer_zooms`); the battle then comes in from white (`TBw2WildBattle`).
##
## The scene is the design: every node is exported, and the timings are exported properties.
@warning_ignore_start("integer_division")

signal covered
signal finished

enum Effect { GRASS, DARK_GRASS, WATER, CAVE, TRAINER }
enum Phase { IDLE, FLASH_IN, FLASH_OUT, RUN, COVERED, RELEASE, DONE }

const SCENE: String = "res://addons/tessera_pokebw2/screens/encounter/bw2_encounter_transition.tscn"
const RIPPLE_COLUMNS: int = 33
const RIPPLE_ROWS: int = 25
const FX_ONE: int = 4096
## Hides the on-screen pad from the first flash: the capture is of the map alone, and the battle
## that follows is touched directly.
const HIDES_PAD: StringName = &"encounter_transition"

## Shown behind the capture while it moves (B2W2's clear colour).
@export var background: ColorRect
## Draws the capture.
@export var canvas: Control
## The white flashes.
@export var flash: ColorRect
## The closing fade, which stays until `release`.
@export var fade: ColorRect

@export_group("Flashes")
## White flashes before the capture (B2W2: 2).
@export var flashes: int = 2
## Ticks of each half of a flash (B2W2: 16 levels, in steps of 2 every frame at the field's rate).
@export var flash_half_ticks: int = 8

@export_group("Grass")
## Ticks the grass effect moves (B2W2: the 30 frames of its animation).
@export var grass_ticks: int = 30
## The fade starts this many ticks before the end (B2W2: 20).
@export var grass_fade_before_end: int = 20
## Ticks of the white fade (B2W2: 16 levels, one every 3 frames' wait at the field's rate).
@export var grass_fade_ticks: int = 24
## How much the capture grows and turns (degrees) by the end; dark grass turns the other way, more.
@export var grass_zoom: float = 1.9
@export var grass_turn: float = 18.0
@export var dark_grass_turn: float = -40.0

@export_group("Water")
@export var drops: int = 7
@export var drop_interval: int = 8
## Height of each drop in DS units (FX16_ONE = 4096; B2W2: 0.25).
@export var drop_height: int = 1024
## Ticks from the start to the white fade (B2W2: 50).
@export var water_fade_delay: int = 50
@export var water_fade_ticks: int = 8
## B2W2's grey clear colour behind the mesh (16/31).
@export var water_background: Color = Color(0.516, 0.516, 0.516)

@export_group("Cave")
@export var cave_columns: int = 8
@export var cave_rows: int = 6
## Ticks between one cell and the next starting to turn.
@export var cave_interval: int = 1
## Ticks each cell turns and shrinks (B2W2's cells: 16 + 8 steps).
@export var cave_cell_ticks: int = 24
@export var cave_fade_ticks: int = 8

@export_group("Trainer")
## How much the middle of the capture is drawn at, at the ticks of `trainer_zoom_ticks`: above 1 the
## whole capture zooms, below 1 the middle shrinks and the edges stay.
@export var trainer_zooms: PackedFloat32Array = [1.0, 1.35, 1.0, 0.45, 0.3]
@export var trainer_zoom_ticks: PackedInt32Array = [0, 6, 14, 22, 26]
## The tick the white fade starts at, its ticks and the effect's ticks.
@export var trainer_fade_at: int = 22
@export var trainer_fade_ticks: int = 28
@export var trainer_ticks: int = 50
## How the shrinking spreads from the middle to the held edges (higher: more of the middle shrinks).
@export var trainer_spread: float = 1.6
@export var trainer_columns: int = 24
@export var trainer_rows: int = 14

@export_group("End")
## Ticks the cover takes to fade away after the battle.
@export var release_ticks: int = 16

var effect: Effect = Effect.GRASS
var phase: Phase = Phase.IDLE
var tick: int = 0
var run_tick: int = 0
var capture: Texture2D = null

var _flashes_done: int = 0
var _fade_start: int = -1
var _fade_length: int = 1
var _heights: PackedInt32Array = PackedInt32Array()
var _speeds: PackedInt32Array = PackedInt32Array()
var _drops_left: int = 0
var _drop_timer: int = 0
var _fade_delay: int = 0
var _settled: bool = false
var _settle_timer: int = 0

static var _current: TBw2EncounterTransition = null


## Plays `effect` over the map. Returns the transition (null when the scene is missing).
static func start(tree: SceneTree, which: Effect) -> TBw2EncounterTransition:
	if is_instance_valid(_current):
		_current.queue_free()
	_current = null
	var path: String = TGameScreens.scene_path(TBw2Encounters.SCREEN_ID)
	var packed: PackedScene = load(path if not path.is_empty() else SCENE) as PackedScene
	var node: TBw2EncounterTransition = packed.instantiate() as TBw2EncounterTransition if packed != null else null
	if node == null:
		push_error("TBw2EncounterTransition: %s is not a TBw2EncounterTransition" % path)
		return null
	TMapOverlay.viewport(tree, TMapOverlay.FIELD_EFFECT_LAYER).add_child(node)
	_current = node
	node.play(which)
	return node


## The transition on screen, or null.
static func current() -> TBw2EncounterTransition:
	return _current if is_instance_valid(_current) and _current.phase != Phase.DONE else null


func _ready() -> void:
	TTouchControls.hide_for(get_tree(), HIDES_PAD)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if canvas != null:
		canvas.draw.connect(_draw_canvas)
	_apply_alpha(flash, 0.0)
	_apply_alpha(fade, 0.0)


func _exit_tree() -> void:
	TTouchControls.show_for(get_tree(), HIDES_PAD)


func play(which: Effect) -> void:
	effect = which
	tick = 0
	run_tick = 0
	_flashes_done = 0
	_fade_start = -1
	if background != null:
		background.visible = false
	if canvas != null:
		canvas.visible = false
	if fade != null:
		fade.color = Color.BLACK if effect == Effect.CAVE else Color.WHITE
		_apply_alpha(fade, 0.0)
	phase = Phase.FLASH_IN if flashes > 0 else Phase.RUN
	if phase == Phase.RUN:
		_start_effect()


func is_playing() -> bool:
	return phase != Phase.IDLE and phase != Phase.DONE


func is_covered() -> bool:
	return phase == Phase.COVERED


## Fades the cover away (the battle is over); `finished` follows.
func release() -> void:
	if phase == Phase.DONE:
		return
	if background != null:
		background.visible = false
	if canvas != null:
		canvas.visible = false
	_apply_alpha(flash, 0.0)
	_apply_alpha(fade, 1.0)
	phase = Phase.RELEASE
	run_tick = 0


func _physics_process(_delta: float) -> void:
	if is_playing() and phase != Phase.COVERED:
		step()


## Advances one tick.
func step() -> void:
	tick += 1
	match phase:
		Phase.FLASH_IN:
			run_tick += 1
			_apply_alpha(flash, float(run_tick) / float(maxi(flash_half_ticks, 1)))
			if run_tick >= flash_half_ticks:
				phase = Phase.FLASH_OUT
				run_tick = 0
		Phase.FLASH_OUT:
			run_tick += 1
			_apply_alpha(flash, 1.0 - float(run_tick) / float(maxi(flash_half_ticks, 1)))
			if run_tick >= flash_half_ticks:
				_flashes_done += 1
				run_tick = 0
				if _flashes_done < flashes:
					phase = Phase.FLASH_IN
				else:
					_start_effect()
		Phase.RUN:
			run_tick += 1
			_run()
			if _fade_start >= 0:
				_apply_alpha(fade, float(run_tick - _fade_start) / float(maxi(_fade_length, 1)))
			if canvas != null:
				canvas.queue_redraw()
		Phase.RELEASE:
			run_tick += 1
			_apply_alpha(fade, 1.0 - float(run_tick) / float(maxi(release_ticks, 1)))
			if run_tick >= release_ticks:
				phase = Phase.DONE
				finished.emit()
				queue_free()


func _start_effect() -> void:
	phase = Phase.RUN
	run_tick = 0
	_apply_alpha(flash, 0.0)
	capture = _capture()
	if background != null:
		background.visible = true
		background.color = water_background if effect == Effect.WATER else (Color.BLACK if effect == Effect.CAVE else Color.WHITE)
	if canvas != null:
		canvas.visible = true
		canvas.queue_redraw()
	if effect == Effect.WATER:
		_heights.resize(RIPPLE_COLUMNS * RIPPLE_ROWS)
		_heights.fill(0)
		_speeds.resize(RIPPLE_COLUMNS * RIPPLE_ROWS)
		_speeds.fill(0)
		_drops_left = drops
		_drop_timer = 0
		_fade_delay = water_fade_delay
		_settled = false
		_settle_timer = 0


func _capture() -> Texture2D:
	var image: Image = null
	if DisplayServer.get_name() != "headless":
		var root_texture: ViewportTexture = get_tree().root.get_texture()
		if root_texture != null:
			image = root_texture.get_image()
	if image == null or image.is_empty():
		image = Image.create(64, 36, false, Image.FORMAT_RGBA8)
		image.fill(Color(0.3, 0.55, 0.3))
	return ImageTexture.create_from_image(image)


func _start_fade(length: int) -> void:
	if _fade_start < 0:
		_fade_start = run_tick
		_fade_length = length


func _fade_done() -> bool:
	return _fade_start >= 0 and run_tick - _fade_start >= _fade_length


func _cover() -> void:
	_apply_alpha(fade, 1.0)
	phase = Phase.COVERED
	covered.emit()


func _run() -> void:
	match effect:
		Effect.GRASS, Effect.DARK_GRASS:
			if run_tick >= grass_ticks - grass_fade_before_end:
				_start_fade(grass_fade_ticks)
			if run_tick >= grass_ticks and _fade_done():
				_cover()
		Effect.WATER:
			_run_water()
		Effect.TRAINER:
			if run_tick >= trainer_fade_at:
				_start_fade(trainer_fade_ticks)
			if run_tick >= trainer_ticks and _fade_done():
				_cover()
		Effect.CAVE:
			var last_end: int = (cave_columns * cave_rows - 1) * cave_interval + cave_cell_ticks
			if run_tick >= last_end:
				_start_fade(cave_fade_ticks)
			if _fade_done():
				_cover()


func _run_water() -> void:
	if _fade_delay > 0:
		_fade_delay -= 1
	else:
		_start_fade(water_fade_ticks)
	if not _settled:
		_settled = ripple_update()
		if _settled:
			_settle_timer = 6
	elif _settle_timer > 0:
		_settle_timer -= 1
	elif _fade_done():
		_cover()


## `EncEffRipple_Update`: the next drop when it is time, then every vertex toward the mean of its
## neighbours. True once the drops are over.
func ripple_update() -> bool:
	var before: PackedInt32Array = _heights.duplicate()
	var center: int = RIPPLE_ROWS / 2 * RIPPLE_COLUMNS + RIPPLE_COLUMNS / 2
	if _drops_left > 0:
		if _drop_timer == 0:
			_heights[center] = drop_height
			_drop_timer = drop_interval
			_drops_left -= 1
		else:
			_drop_timer -= 1
		if _drops_left <= 0:
			return true
	for i: int in _heights.size():
		var x: int = i % RIPPLE_COLUMNS
		var y: int = i / RIPPLE_COLUMNS
		var left: int = before[i - 1] if x > 0 else 0
		var right: int = before[i + 1] if x < RIPPLE_COLUMNS - 1 else 0
		var up: int = before[i - RIPPLE_COLUMNS] if y > 0 else 0
		var down: int = before[i + RIPPLE_COLUMNS] if y < RIPPLE_ROWS - 1 else 0
		_speeds[i] += (left + right + up + down) / 4 - _heights[i]
		_heights[i] = clampi(_heights[i] + _speeds[i], -FX_ONE, FX_ONE)
		if x == 0 or x == RIPPLE_COLUMNS - 1 or y == 0 or y == RIPPLE_ROWS - 1:
			_heights[i] = 0
	return false


func _draw_canvas() -> void:
	if capture == null or canvas == null or phase != Phase.RUN:
		return
	var size_now: Vector2 = canvas.size
	match effect:
		Effect.GRASS, Effect.DARK_GRASS:
			var progress: float = clampf(float(run_tick) / float(maxi(grass_ticks, 1)), 0.0, 1.0)
			var eased: float = progress * progress
			var zoom: float = lerpf(1.0, grass_zoom, eased)
			var turn: float = deg_to_rad((dark_grass_turn if effect == Effect.DARK_GRASS else grass_turn) * eased)
			var center: Vector2 = size_now * 0.5
			canvas.draw_set_transform(center, turn, Vector2(zoom, zoom))
			canvas.draw_texture_rect(capture, Rect2(-center, size_now), false)
			canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		Effect.WATER:
			_draw_ripple(size_now)
		Effect.CAVE:
			_draw_cells(size_now)
		Effect.TRAINER:
			_draw_tunnel(size_now)


func _ripple_point(i: int, size_now: Vector2) -> Vector2:
	var x: int = i % RIPPLE_COLUMNS
	var y: int = i / RIPPLE_COLUMNS
	var world_x: float = -16.0 + float(x)
	var world_y: float = 12.0 - float(y)
	var world_z: float = 64.0 * float(_heights[i]) / float(FX_ONE)
	var k: float = 33.0 / maxf(1.0, 33.0 - world_z)
	var t: float = tan(deg_to_rad(20.0))
	var nx: float = world_x * k / (33.0 * t * 4.0 / 3.0)
	var ny: float = world_y * k / (33.0 * t)
	return Vector2((nx + 1.0) * 0.5 * size_now.x, (1.0 - ny) * 0.5 * size_now.y)


func _draw_ripple(size_now: Vector2) -> void:
	var colors: PackedColorArray = PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
	var cols: float = float(RIPPLE_COLUMNS - 1)
	var rows: float = float(RIPPLE_ROWS - 1)
	for y: int in RIPPLE_ROWS - 1:
		for x: int in RIPPLE_COLUMNS - 1:
			var i: int = y * RIPPLE_COLUMNS + x
			var points: PackedVector2Array = PackedVector2Array([_ripple_point(i, size_now), _ripple_point(i + 1, size_now),
				_ripple_point(i + 1 + RIPPLE_COLUMNS, size_now), _ripple_point(i + RIPPLE_COLUMNS, size_now)])
			var uvs: PackedVector2Array = PackedVector2Array([Vector2(x / cols, y / rows), Vector2((x + 1) / cols, y / rows),
				Vector2((x + 1) / cols, (y + 1) / rows), Vector2(x / cols, (y + 1) / rows)])
			canvas.draw_primitive(points, colors, uvs, capture)


func _draw_cells(size_now: Vector2) -> void:
	var cell: Vector2 = Vector2(size_now.x / float(cave_columns), size_now.y / float(cave_rows))
	var texture_size: Vector2 = capture.get_size()
	for index: int in cave_columns * cave_rows:
		var started: int = run_tick - index * cave_interval
		var progress: float = clampf(float(started) / float(maxi(cave_cell_ticks, 1)), 0.0, 1.0)
		if progress >= 1.0:
			continue
		var column: int = index % cave_columns
		var row: int = index / cave_columns
		var origin: Vector2 = Vector2(column * cell.x, row * cell.y)
		var scale_now: float = 1.0 - progress
		canvas.draw_set_transform(origin + cell * 0.5, progress * PI, Vector2(scale_now, scale_now))
		var source: Rect2 = Rect2(origin / size_now * texture_size, cell / size_now * texture_size)
		canvas.draw_texture_rect_region(capture, Rect2(-cell * 0.5, cell), source)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The middle's zoom of the trainer effect at `at` ticks (`trainer_zooms`, straight between them).
func trainer_zoom(at: float) -> float:
	var count: int = mini(trainer_zooms.size(), trainer_zoom_ticks.size())
	if count == 0:
		return 1.0
	for i: int in range(1, count):
		if at <= float(trainer_zoom_ticks[i]):
			var from: float = float(trainer_zoom_ticks[i - 1])
			var span: float = maxf(float(trainer_zoom_ticks[i]) - from, 1.0)
			return lerpf(trainer_zooms[i - 1], trainer_zooms[i], clampf((at - from) / span, 0.0, 1.0))
	return trainer_zooms[count - 1]


## Where a point of the capture (from the middle) is drawn: zoomed as a whole above 1, pulled toward
## the middle below 1 with the screen's border held (how far a point is goes by the nearest edge).
func _tunnel_point(offset: Vector2, half: Vector2, zoom: float) -> Vector2:
	if zoom >= 1.0:
		return offset * zoom
	var reach: float = maxf(absf(offset.x) / maxf(half.x, 1.0), absf(offset.y) / maxf(half.y, 1.0))
	var spread: float = pow(clampf(reach, 0.0, 1.0), trainer_spread)
	return offset * (zoom + (1.0 - zoom) * spread)


func _draw_tunnel(size_now: Vector2) -> void:
	var zoom: float = trainer_zoom(float(run_tick))
	var center: Vector2 = size_now * 0.5
	var colors: PackedColorArray = PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
	var columns: int = maxi(trainer_columns, 1)
	var rows: int = maxi(trainer_rows, 1)
	for y: int in rows:
		for x: int in columns:
			var uvs: PackedVector2Array = PackedVector2Array([Vector2(float(x) / columns, float(y) / rows), Vector2(float(x + 1) / columns, float(y) / rows),
				Vector2(float(x + 1) / columns, float(y + 1) / rows), Vector2(float(x) / columns, float(y + 1) / rows)])
			var points: PackedVector2Array = PackedVector2Array()
			for uv: Vector2 in uvs:
				points.append(center + _tunnel_point(uv * size_now - center, center, zoom))
			canvas.draw_primitive(points, colors, uvs, capture)


func _apply_alpha(rect: ColorRect, alpha: float) -> void:
	if rect == null:
		return
	var color: Color = rect.color
	color.a = clampf(alpha, 0.0, 1.0)
	rect.color = color
	rect.visible = color.a > 0.0
