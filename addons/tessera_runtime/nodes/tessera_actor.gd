@tool
class_name TesseraActor
extends Node2D
## A character on a TesseraMap. Its origin sits on the bottom center of its anchor cell, so a
## y-sorted parent draws actors in the right order. The sheet follows Tessera's character sheet layout
## (docs/user/CHARACTER_SHEETS.md): square frames in 3 columns (idle, step 1, step 2) and 4 rows (down,
## up, left, right), plus 4 more rows in the same order for running.
@warning_ignore_start("integer_division")

const SHEET_COLUMNS: int = 3
const WALK_ROWS: int = 4
const RUN_ROWS: int = 8
const RUN_STEP_EIGHTHS: int = 5
const RUN_GRACE_TICKS: int = 1
const SHADOW_ALPHA: float = 19.0 / 31.0
const SHADOW_COLOR: Color = Color(0.1, 0.1, 0.12)
const SURF_SHEET_SUFFIX: String = "_surf"
const SURF_MOUNT_FRAMES: int = 3
const SURF_MOUNT_RISE: int = 8
const SURF_BOB_MIN: int = 4
const SURF_BOB_MAX: int = 16
const IDLE_TICKS: int = 16
## The columns a never-ending cycle shows (`flap_ticks`).
const FLAP_CYCLE: Array[int] = [0, 1, 0, 2]
const SINK_SHADER: Shader = preload("res://addons/tessera_runtime/field/soft_ground/sink.gdshader")

static var _shadows: Dictionary[int, ImageTexture] = {}
## What characters ride on while they surf when they have no `surf_mount` of their own. Modules set it.
static var default_surf_mount: Texture2D

enum Movement { FACE, LOOK_AROUND, WANDER, BACK_AND_FORTH, ROTATE, ROUTE, SWING, PATROL }

## Character sheet: 3 columns of square frames, 4 rows (walk) or 8 rows (walk, then run).
@export var sheet: Texture2D:
	set(value):
		sheet = value
		_refresh_editor()
## Direction the character faces when the map starts.
@export_enum("Down:1", "Up:2", "Left:3", "Right:4") var facing: int = TDir.DOWN:
	set(value):
		facing = value
		_refresh_editor()
## Collision footprint in cells, growing right and up from the anchor cell.
@export var footprint: Vector2i = Vector2i.ONE:
	set(value):
		footprint = Vector2i(maxi(value.x, 1), maxi(value.y, 1))
		_refresh_editor()
## Starting elevation. -1 takes it from the map cell.
@export_range(-1, 15) var elevation: int = -1
## Solid actors block others and are blocked by them.
@export var solid: bool = true
## The player pushes it one cell by walking into it while pushing is allowed (a Strength boulder:
## [TFieldObstacles]).
@export var pushable: bool = false
## Turn to face whoever talks to it.
@export var turns_to_talker: bool = true
## Draw a soft oval shadow on the ground under the character, as in Black 2 and White 2. It stays on
## the ground while the character jumps.
@export var shadow: bool = true:
	set(value):
		shadow = value
		_refresh_editor()
## Fixed actor id, useful for scripts and networking. 0 assigns one automatically.
@export var actor_id: int = 0
## While standing, alternate the standing frame and the first step frame every IDLE_TICKS ticks,
## like the Pokémon that follow the player in HeartGold and SoulSilver.
@export var idle_animation: bool = false
## Ticks per frame of a cycle that never stops (standing, step, standing, other step), moving or
## not: a flier's wings keep beating (`TBw2WildActor` sets it while it flies). 0: off.
@export_range(0, 60) var flap_ticks: int = 0

@export_group("Movement")
## How the character moves on its own, after the BW2 move codes: Face stays, Look around turns at
## random, Wander steps at random, Back and forth paces from its start, Rotate spins, Route walks a
## list of steps, Swing turns a full circle one way then the other, Patrol walks a BW2 route.
@export var movement: Movement = Movement.FACE:
	set(value):
		movement = value
		notify_property_list_changed()
## How far it may go from its starting cell on each axis. -1 means no limit, 0 locks the axis.
@export var walk_area: Vector2i = Vector2i(-1, -1)
## Directions Look around turns to and Wander steps in. Each set picks the matching BW2 direction
## table (all four, up and down, left and right, any pair or any three).
@export_flags("Down", "Up", "Left", "Right") var directions: int = 15
## Wander steps into walls and other characters and stops only at the walk area edge, like BW2's
## bump variant of the left and right wander.
@export var bump: bool = false
## Route steps as letters U, D, L, R (for Route), or the first letter is the starting direction
## for Back and forth (defaults to the facing direction).
@export var route: String = ""
## Rotate turns clockwise when on, counterclockwise when off.
@export var clockwise: bool = true
## The BW2 route of Patrol: Route walks the first direction to the walk area edge, the second to
## the edge, the third back to the starting row or column, the fourth back home. Loop codes walk
## the same way along a loop.
@export_enum("Up Right Left Down:14", "Right Left Down Up:15", "Down Up Right Left:16",
		"Left Down Up Right:17", "Left Right Down Up:18", "Down Up Left Right:20", "Right Down Up Left:21",
		"Left Up Down Right:22", "Up Down Right Left:23", "Right Left Up Down:24", "Down Right Left Up:25",
		"Right Up Down Left:26", "Up Down Left Right:27", "Left Right Up Down:28", "Down Left Right Up:29",
		"Loop Up Left Down Right:30", "Loop Down Right Up Left:31", "Loop Left Down Right Up:32",
		"Loop Right Up Left Down:33", "Loop Up Right Down Left:34", "Loop Down Left Up Right:35",
		"Loop Left Up Right Down:36", "Loop Right Down Left Up:37") var patrol: int = 14
## Step speed for its own movement. BW2 walks every pattern at Walk.
@export_enum("Walk slow:0", "Walk:1", "Run:2") var speed: int = TMotion.WALK

@export_group("Surf")
## Sheet worn while surfing, laid out like the walking rows (3 columns, rows down, up, left, right).
## Empty uses the PNG named like the sheet plus `_surf` next to it, when there is one.
@export var surf_sheet: Texture2D
## What the character rides on the water, drawn under it: 3 square frames side by side (down, up,
## left; right is left flipped). Empty uses `default_surf_mount`.
@export var surf_mount: Texture2D

var actor: TActor
var map: TesseraMap

var _sprite: Sprite2D
var _was_running: bool = false
var _still_ticks: int = RUN_GRACE_TICKS + 1
var _shadow: Sprite2D
var _mount: Sprite2D
var _riding: bool = false
var _was_swimming: bool = false
var _bob: int = SURF_BOB_MIN
var _bob_speed: int = 1
var _mount_pinned: bool = false
var _mount_cell: Vector2i = Vector2i.ZERO
var _surf_sheet_for: Texture2D
var _found_surf_sheet: Texture2D
var _pose_texture: Texture2D
var _pose_frame: int = 0
var _pose_size: Vector2i = Vector2i.ZERO
var _pose_lift: int = 0
var _overhead: Sprite2D
var _overhead_rise: int = 0
var _overhead_ticks: int = 0
var _overhead_age: int = 0
var _overhead_start: int = 0
var _sink_material: ShaderMaterial
var _sink: int = 0


func _ready() -> void:
	_ensure_sprite()
	set_physics_process(is_overhead_shown())
	if Engine.is_editor_hint():
		set_notify_transform(true)
		_refresh_editor()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED and Engine.is_editor_hint():
		_snap_to_grid()


func _exit_tree() -> void:
	if not Engine.is_editor_hint() and map != null:
		map.unregister_actor_node(self)


func find_map() -> TesseraMap:
	var node: Node = get_parent()
	while node != null:
		if node is TesseraMap:
			return node as TesseraMap
		node = node.get_parent()
	return null


func tile_size() -> int:
	var m: TesseraMap = map if map != null else find_map()
	return m.get_tile_size() if m != null else 16


func cell_from_position() -> Vector2i:
	var m: TesseraMap = map if map != null else find_map()
	return cell_for_local(m.to_local(global_position) if m != null else position)


func cell_for_local(p: Vector2) -> Vector2i:
	var t: int = tile_size()
	var left: float = p.x - (footprint.x * t) / 2.0
	return Vector2i(floori((left + t / 2.0) / t), floori((p.y - 1.0) / t))


func position_for_pixel(pixel: Vector2i) -> Vector2:
	var t: int = tile_size()
	return Vector2(pixel) + Vector2((footprint.x * t) / 2.0, t)


func create_actor(p_map: TesseraMap) -> TActor:
	map = p_map
	var a: TActor = TActor.new(cell_from_position(), facing)
	a.id = actor_id
	a.size = footprint
	a.elevation = elevation
	a.walk_area = walk_area
	a.solid = solid
	a.pushable = pushable
	a.controller = _make_controller(p_map.world_seed * 7919 + actor_id * 31 + a.cell.x * 1031 + a.cell.y)
	if not turns_to_talker:
		a.add_component(TTalkTarget.NAME, TTalkTarget.new(false))
	return a


func bind(p_map: TesseraMap, p_actor: TActor) -> void:
	map = p_map
	actor = p_actor
	var holder: CanvasItem = get_parent() as CanvasItem
	if holder != null and not holder.y_sort_enabled:
		holder.y_sort_enabled = true


func sync_view() -> void:
	if actor == null or map == null:
		return
	var p: Vector2 = position_for_pixel(actor.pixel)
	global_position = map.to_global(p)
	_ensure_sprite()
	if actor.is_moving():
		_was_running = actor.motion == TMotion.RUN
		_still_ticks = 0
	elif _still_ticks < RUN_GRACE_TICKS + 1:
		_still_ticks += 1
	_update_surf()
	_apply_frame(actor.facing, _step_column(), actor.jump_offset)
	_place_mount()
	z_index = z_for_elevation(actor.draw_elevation)


static func z_for_elevation(e: int) -> int:
	if e >= 13 and e <= 14:
		return 3
	if e >= 4 and e <= 12 and e % 2 == 0:
		return 2
	return 0


func _make_controller(p_seed: int) -> TController:
	return TNpcController.from_settings(movement, p_seed, facing, directions, bump, route, clockwise, patrol, speed)


func _validate_property(property: Dictionary) -> void:
	var used: bool = true
	match property.name:
		"directions":
			used = movement == Movement.LOOK_AROUND or movement == Movement.WANDER
		"bump":
			used = movement == Movement.WANDER
		"route":
			used = movement == Movement.ROUTE or movement == Movement.BACK_AND_FORTH
		"clockwise":
			used = movement == Movement.ROTATE
		"patrol":
			used = movement == Movement.PATROL
		"speed":
			used = movement == Movement.WANDER or movement == Movement.BACK_AND_FORTH \
				or movement == Movement.ROUTE or movement == Movement.PATROL
		_:
			return
	if not used:
		property.usage = PROPERTY_USAGE_NO_EDITOR


func _step_column() -> int:
	if flap_ticks > 0 and map != null and map.world != null:
		return FLAP_CYCLE[(map.world.frame / flap_ticks) % FLAP_CYCLE.size()]
	if actor != null and idle_animation and not actor.is_moving() and map != null and map.world != null:
		return (map.world.frame / IDLE_TICKS) % 2
	if actor == null or not actor.is_moving() or actor.sliding:
		return 0
	var length: int = actor.motion_length()
	var step_ticks: int = length / 2
	if actor.motion == TMotion.RUN:
		step_ticks = (length * RUN_STEP_EIGHTHS + 4) / 8
	if actor.motion_frame <= step_ticks:
		return 1 + (actor.step_count & 1)
	return 0


## Whether the character is drawn running now (its run row): in a run step, or just out of one.
func is_shown_running() -> bool:
	return actor != null and _shows_run_row()


## Draws the character as just out of a run step, so it keeps its run row through the tick before
## its next step: the player that takes over after walking into a connected map, a new node whose
## own last step never was.
func continue_running() -> void:
	_was_running = true
	_still_ticks = 0


func _shows_run_row() -> bool:
	if actor.is_moving():
		return actor.motion == TMotion.RUN
	return _was_running and _still_ticks <= RUN_GRACE_TICKS


func _ensure_sprite() -> void:
	if _sprite != null:
		return
	_shadow = Sprite2D.new()
	add_child(_shadow, false, Node.INTERNAL_MODE_FRONT)
	_mount = Sprite2D.new()
	_mount.centered = false
	_mount.hframes = SURF_MOUNT_FRAMES
	_mount.visible = false
	add_child(_mount, false, Node.INTERNAL_MODE_FRONT)
	_sprite = Sprite2D.new()
	_sprite.centered = false
	_sprite.hframes = SHEET_COLUMNS
	_sprite.vframes = WALK_ROWS
	add_child(_sprite, false, Node.INTERNAL_MODE_FRONT)


func _apply_frame(dir: int, column: int, jump: int) -> void:
	if _pose_texture != null:
		_apply_pose_frame(jump)
		return
	var drawn: Texture2D = sheet
	if _riding and resolved_surf_sheet() != null:
		drawn = resolved_surf_sheet()
	_sprite.texture = drawn
	_shadow.visible = shadow and drawn != null and not _riding and not (actor != null and actor.swimming)
	if drawn == null:
		return
	var rows: int = sheet_rows(drawn)
	var frame_size: Vector2i = Vector2i(drawn.get_width() / SHEET_COLUMNS, drawn.get_height() / rows)
	_shadow.texture = shadow_texture(frame_size.x)
	_shadow.position = Vector2(0, -_shadow.texture.get_height() / 2.0)
	var row: int = clampi(dir - 1, 0, 3)
	if rows >= RUN_ROWS and actor != null and _shows_run_row():
		row += 4
	_sprite.hframes = SHEET_COLUMNS
	_sprite.vframes = rows
	_sprite.frame = row * SHEET_COLUMNS + column
	_sprite.position = Vector2(-frame_size.x / 2, -frame_size.y + jump - surf_bob_pixels())
	_apply_sink(frame_size.y)


## Whether `sprite` is this character's ground shadow, for a view that lays it on the ground itself
## (TMapView3D).
func is_shadow(sprite: Sprite2D) -> bool:
	return sprite != null and sprite == _shadow


## The shadow for a character whose frames are `frame_width` pixels wide: a pixel oval a bit under half
## that wide, like the one Black 2 and White 2 draw under their 32-pixel characters.
static func shadow_texture(frame_width: int) -> ImageTexture:
	if _shadows.has(frame_width):
		return _shadows[frame_width]
	var w: int = maxi(4, int(frame_width * 0.44) / 2 * 2)
	var h: int = maxi(2, int(w * 0.6) / 2 * 2)
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var c: Color = Color(SHADOW_COLOR, SHADOW_ALPHA)
	for y: int in h:
		for x: int in w:
			var dx: float = (x + 0.5 - w / 2.0) / (w / 2.0)
			var dy: float = (y + 0.5 - h / 2.0) / (h / 2.0)
			if dx * dx + dy * dy <= 1.0:
				img.set_pixel(x, y, c)
	_shadows[frame_width] = ImageTexture.create_from_image(img)
	return _shadows[frame_width]


## Rows of a character sheet: its frames are square, so 8 when it is twice as tall as a walk-only sheet.
static func sheet_rows(texture: Texture2D) -> int:
	var frame: int = maxi(1, texture.get_width() / SHEET_COLUMNS)
	return RUN_ROWS if texture.get_height() / frame >= RUN_ROWS else WALK_ROWS


## The sheet worn while surfing: `surf_sheet`, else the sheet's `_surf` sibling, else null.
func resolved_surf_sheet() -> Texture2D:
	if surf_sheet != null:
		return surf_sheet
	if _surf_sheet_for != sheet:
		_surf_sheet_for = sheet
		_found_surf_sheet = surf_sheet_beside(sheet)
	return _found_surf_sheet


## The `_surf` sheet next to `texture` (`nate.png` gives `nate_surf.png`), or null.
static func surf_sheet_beside(texture: Texture2D) -> Texture2D:
	if texture == null or texture.resource_path.is_empty() or not texture.resource_path.begins_with("res://"):
		return null
	var path: String = texture.resource_path
	var candidate: String = path.get_basename() + SURF_SHEET_SUFFIX + "." + path.get_extension()
	if not ResourceLoader.exists(candidate, "Texture2D"):
		return null
	return load(candidate) as Texture2D


## What the character rides on the water: `surf_mount`, else `default_surf_mount`.
func resolved_surf_mount() -> Texture2D:
	return surf_mount if surf_mount != null else default_surf_mount


## True while the character sits on its mount: on the water, and during the hop back to land.
func is_riding() -> bool:
	return _riding


## How many pixels the bobbing lifts the character and its mount right now.
func surf_bob_pixels() -> int:
	if not _riding or (actor != null and actor.is_moving() and actor.motion == TMotion.HOP):
		return 0
	return _bob / 4 - 1


## Shows the mount on `cell` before the character hops onto it (the start of Surf).
func show_surf_mount_at(cell: Vector2i) -> void:
	_mount_pinned = true
	_mount_cell = cell
	if actor != null:
		sync_view()


func clear_surf_mount() -> void:
	_mount_pinned = false
	if actor != null:
		sync_view()


func is_surf_mount_shown() -> bool:
	return _mount != null and _mount.visible


func _update_surf() -> void:
	if actor.swimming != _was_swimming:
		_was_swimming = actor.swimming
		set_surfing(actor.swimming)
	var hopping: bool = actor.is_moving() and actor.motion == TMotion.HOP
	var from_water: bool = hopping and map.grid != null and map.grid.is_water(actor.motion_from)
	if hopping:
		_riding = not actor.swimming and from_water
	else:
		_riding = actor.swimming
	if _riding:
		_bob += _bob_speed
		if _bob >= SURF_BOB_MAX:
			_bob = SURF_BOB_MAX
			_bob_speed = -1
		elif _bob <= SURF_BOB_MIN:
			_bob = SURF_BOB_MIN
			_bob_speed = 1
	else:
		_bob = SURF_BOB_MIN
		_bob_speed = 1


func _place_mount() -> void:
	var texture: Texture2D = resolved_surf_mount()
	var hopping: bool = actor.is_moving() and actor.motion == TMotion.HOP
	var shown: bool = _riding or _mount_pinned or (hopping and actor.swimming)
	_mount.visible = shown and texture != null
	if not _mount.visible:
		return
	_mount.texture = texture
	var pixel: Vector2i = actor.pixel
	if _mount_pinned:
		pixel = map.grid.cell_to_pixel(_mount_cell)
	elif hopping and actor.swimming:
		pixel = map.grid.cell_to_pixel(actor.motion_to)
	elif hopping:
		pixel = map.grid.cell_to_pixel(actor.motion_from)
	var frame: int = texture.get_width() / SURF_MOUNT_FRAMES
	var size: Vector2i = Vector2i(frame, texture.get_height())
	var dir: int = actor.facing
	_mount.frame = 0 if dir == TDir.DOWN else (1 if dir == TDir.UP else 2)
	_mount.flip_h = dir == TDir.RIGHT
	var offset: Vector2 = Vector2(pixel - actor.pixel)
	_mount.position = offset + Vector2(-size.x / 2, -SURF_MOUNT_RISE - size.y / 2 - surf_bob_pixels())


func _refresh_editor() -> void:
	if not is_inside_tree():
		return
	_ensure_sprite()
	_apply_frame(facing, 0, 0)


func _snap_to_grid() -> void:
	var m: TesseraMap = find_map()
	if m == null:
		return
	var t: int = m.get_tile_size()
	var snapped_position: Vector2 = m.to_global(position_for_pixel(cell_from_position() * t))
	if not global_position.is_equal_approx(snapped_position):
		set_notify_transform(false)
		global_position = snapped_position
		set_notify_transform(true)


## Emitted when the actor starts or stops surfing.
signal surfing_changed(surfing: bool)

## True while the actor rides on water (field Surf). Followers hide while it is true.
var surfing: bool = false


func is_surfing() -> bool:
	return surfing


func set_surfing(on: bool) -> void:
	if surfing == on:
		return
	surfing = on
	surfing_changed.emit(on)


## Draws frame `frame` of `texture` (a pose strip or grid of `frame_size` frames; zero: square frames
## as tall as the texture) instead of the walking frames, lifted `lift` pixels, until `clear_pose`.
## A field pose, such as the player raising a Poké Ball or an item ([TFieldPose]).
func set_pose_frame(texture: Texture2D, frame: int, frame_size: Vector2i = Vector2i.ZERO, lift: int = 0) -> void:
	_pose_texture = texture
	_pose_frame = maxi(frame, 0)
	_pose_size = frame_size
	_pose_lift = lift
	if actor != null:
		sync_view()
	elif is_inside_tree():
		_ensure_sprite()
		_apply_frame(facing, 0, 0)


func clear_pose() -> void:
	if _pose_texture == null:
		return
	_pose_texture = null
	_pose_frame = 0
	_pose_lift = 0
	if actor != null:
		sync_view()


func is_posing() -> bool:
	return _pose_texture != null


func pose_texture() -> Texture2D:
	return _pose_texture


func pose_frame() -> int:
	return _pose_frame


func pose_lift() -> int:
	return _pose_lift


## The size of one frame of the pose `texture` drawn with `frame_size` (zero: square, as tall as it).
static func pose_frame_size(texture: Texture2D, frame_size: Vector2i = Vector2i.ZERO) -> Vector2i:
	if texture == null:
		return Vector2i.ZERO
	if frame_size.x > 0 and frame_size.y > 0:
		return frame_size
	return Vector2i(texture.get_height(), texture.get_height())


func _apply_pose_frame(jump: int) -> void:
	var size: Vector2i = pose_frame_size(_pose_texture, _pose_size)
	var columns: int = maxi(1, _pose_texture.get_width() / maxi(1, size.x))
	var rows: int = maxi(1, _pose_texture.get_height() / maxi(1, size.y))
	_sprite.texture = _pose_texture
	_sprite.hframes = columns
	_sprite.vframes = rows
	_sprite.frame = mini(_pose_frame, columns * rows - 1)
	_sprite.position = Vector2(-size.x / 2, -size.y + jump - surf_bob_pixels() - _pose_lift)
	_apply_sink(size.y)
	_shadow.visible = shadow and not _riding and not (actor != null and actor.swimming)
	_shadow.texture = shadow_texture(size.x)
	_shadow.position = Vector2(0, -_shadow.texture.get_height() / 2.0)


## Whether the character can sink into soft ground (`TSoftGround`). Subclasses that fly or float say no.
func sinks_in_ground() -> bool:
	return true


## Rows of the character sunk into the ground now (`TSoftGrounds.sink_depth` of its cell; between two
## cells, row by row along the step). 0 while it swims, rides or jumps.
func sink_pixels() -> int:
	if actor == null or map == null or map.grid == null or actor.swimming or _riding or not sinks_in_ground():
		return 0
	if not actor.is_moving():
		return TSoftGrounds.sink_depth(map.grid.behavior_at(actor.cell))
	if TMotion.is_jump(actor.motion):
		return 0
	var from: int = TSoftGrounds.sink_depth(map.grid.behavior_at(actor.motion_from))
	var to: int = TSoftGrounds.sink_depth(map.grid.behavior_at(actor.motion_to))
	var length: int = maxi(1, actor.motion_length())
	return roundi(lerpf(float(from), float(to), clampf(float(actor.motion_frame) / float(length), 0.0, 1.0)))


## Rows hidden in the last frame drawn.
func shown_sink() -> int:
	return _sink


func _sink_ground() -> TSoftGround:
	if actor == null or map == null or map.grid == null:
		return null
	var ground: TSoftGround = TSoftGrounds.for_behavior(map.grid.behavior_at(actor.cell))
	if ground == null and actor.is_moving():
		ground = TSoftGrounds.for_behavior(map.grid.behavior_at(actor.motion_from))
	return ground


func _apply_sink(frame_height: int) -> void:
	_sink = mini(sink_pixels(), frame_height)
	if _sink <= 0:
		if _sprite.material == _sink_material and _sink_material != null:
			_sprite.material = null
		return
	var ground: TSoftGround = _sink_ground()
	if _sink_material == null:
		_sink_material = ShaderMaterial.new()
		_sink_material.shader = SINK_SHADER
	_sink_material.set_shader_parameter(&"frame_height", float(frame_height))
	_sink_material.set_shader_parameter(&"depth", float(_sink))
	_sink_material.set_shader_parameter(&"edge", float(ground.sink_edge if ground != null else 0))
	_sprite.material = _sink_material
	if ground == null or ground.sink_lowers:
		_sprite.position.y += _sink


## Shows `texture` over the character's head (an item held up), its centre rising `rise` pixels in
## `rise_ticks` ticks from `start_height` pixels above the feet, until `clear_overhead`.
func show_overhead(texture: Texture2D, start_height: int, rise: int, rise_ticks: int) -> void:
	if _overhead == null:
		_overhead = Sprite2D.new()
		_overhead.centered = true
		_overhead.z_index = 1
		add_child(_overhead, false, Node.INTERNAL_MODE_BACK)
	_overhead.texture = texture
	_overhead.visible = texture != null
	_overhead_rise = rise
	_overhead_ticks = maxi(rise_ticks, 0)
	_overhead_age = 0
	_overhead_start = start_height
	_place_overhead()
	set_physics_process(true)


func clear_overhead() -> void:
	if _overhead != null:
		_overhead.visible = false
		_overhead.texture = null


func is_overhead_shown() -> bool:
	return _overhead != null and _overhead.visible


## The sprite the character is drawn with (its sheet's current frame), null before it is made.
func body_sprite() -> Sprite2D:
	return _sprite


func overhead_sprite() -> Sprite2D:
	return _overhead


## Pixels the overhead picture has risen so far (its whole `rise` once `rise_ticks` have passed).
func overhead_risen() -> int:
	if _overhead_ticks <= 0:
		return _overhead_rise
	var t: float = clampf(float(_overhead_age) / float(_overhead_ticks), 0.0, 1.0)
	return roundi(_overhead_rise * (1.0 - (1.0 - t) * (1.0 - t)))


func _physics_process(_delta: float) -> void:
	if _overhead == null or not _overhead.visible:
		set_physics_process(false)
		return
	if _overhead_age < _overhead_ticks:
		_overhead_age += 1
		_place_overhead()


func _place_overhead() -> void:
	_overhead.position = Vector2(0, -_overhead_start - overhead_risen())
