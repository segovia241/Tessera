class_name TBattleCameraRig
extends RefCounted
## Black 2 / White 2's battle camera as data, and its projection onto Tessera's 2D stage.
## The 3D tables are `btlv_effvm.c` (sCamPos*, sCamTarget*) and `btlv_camera.c` (default), the
## Pokémon anchors `DEFAULT_POS_*` of `btlv_mcss.c`. B2W2 uses a perspective camera with a fovy of
## 26 degrees; every preset is a translation of the rig, so on a 2D stage it is a pan and a zoom.
## `frame_for` turns a camera (position, target) into a `TBattleCameraFrame` for a layout whose slot
## markers stand where B2W2's anchors stand: the subject's zoom is its depth ratio to the default
## camera, and its screen point is B2W2's screen point mapped onto the stage.

const FX: float = 4096.0
const HALF_HEIGHT: float = 96.0
const HALF_FOVY_DEGREES: float = 13.0
const STAGE_CENTER: Vector2 = Vector2(320.0, 180.0)

const DEFAULT_POS: Vector3 = Vector3(6.7, 6.7, 17.3)
const DEFAULT_TARGET: Vector3 = Vector3(0.0, 2.6, 0.0)

const SINGLE_PLAYER_POS: Vector3 = Vector3(0x5ca6 / FX, 5.95, 0x13cc3 / FX)
const SINGLE_PLAYER_TARGET: Vector3 = Vector3(-0xe8d / FX, 1.85, 0x27f6 / FX)
const SINGLE_ENEMY_POS: Vector3 = Vector3(0x6994 / FX, 6.95, 0x6e79 / FX)
const SINGLE_ENEMY_TARGET: Vector3 = Vector3(-0x19f / FX, 2.85, -0xa654 / FX)
const PLAYER_1_POS: Vector3 = Vector3(2.7, 5.2, 17.3)
const PLAYER_1_TARGET: Vector3 = Vector3(-4.0, 1.1, 0.0)
const ENEMY_1_POS: Vector3 = Vector3(0x8994 / FX, 6.95, 0x6e79 / FX)
const ENEMY_1_TARGET: Vector3 = Vector3(0x219f / FX, 2.85, -0xa654 / FX)
const PLAYER_2_POS: Vector3 = Vector3(6.7, 5.2, 17.3)
const PLAYER_2_TARGET: Vector3 = Vector3(0.0, 1.1, 0.0)
const ENEMY_2_POS: Vector3 = Vector3(0x4994 / FX, 6.95, 0x6e79 / FX)
const ENEMY_2_TARGET: Vector3 = Vector3(-0x219f / FX, 2.85, -0xa654 / FX)
const WIDE_POS: Vector3 = Vector3(8.7, 7.7, 23.8)
const WIDE_TARGET: Vector3 = Vector3(2.0, 3.6, 6.5)

const ANCHOR_SINGLE_PLAYER: Vector3 = Vector3(0x800 / FX, 0x666 / FX, 0x7000 / FX)
const ANCHOR_SINGLE_ENEMY: Vector3 = Vector3(0x4cd / FX, 0x666 / FX, -0xa000 / FX)
const ANCHOR_PLAYER_1: Vector3 = Vector3(-0x1b00 / FX, 0x666 / FX, 0x6600 / FX)
const ANCHOR_ENEMY_1: Vector3 = Vector3(0x26cd / FX, 0x666 / FX, -0xa600 / FX)
const ANCHOR_PLAYER_2: Vector3 = Vector3(0x2800 / FX, 0x666 / FX, 0x7a00 / FX)
const ANCHOR_ENEMY_2: Vector3 = Vector3(-0x2333 / FX, 0x666 / FX, -0xb900 / FX)

## B2W2's view positions (`BTLV_MCSS_POS_*`): 0 / 1 in singles, 2 to 5 in doubles; odd is the foe.
const POS_SINGLE_PLAYER: int = 0
const POS_SINGLE_ENEMY: int = 1
const POS_PLAYER_1: int = 2
const POS_ENEMY_1: int = 3
const POS_PLAYER_2: int = 4
const POS_ENEMY_2: int = 5
const POS_NONE: int = 0xff

## Shot names, also the keys of `TBattleCameraShots`.
const SHOT_DEFAULT: StringName = &"default"
const SHOT_SINGLE_PLAYER: StringName = &"single_player"
const SHOT_SINGLE_ENEMY: StringName = &"single_enemy"
const SHOT_PLAYER_1: StringName = &"player_1"
const SHOT_ENEMY_1: StringName = &"enemy_1"
const SHOT_PLAYER_2: StringName = &"player_2"
const SHOT_ENEMY_2: StringName = &"enemy_2"
const SHOT_WIDE: StringName = &"wide"

const SINGLES_SHOTS: Array[StringName] = [SHOT_DEFAULT, SHOT_SINGLE_PLAYER, SHOT_SINGLE_ENEMY]
const DOUBLES_SHOTS: Array[StringName] = [SHOT_DEFAULT, SHOT_SINGLE_PLAYER, SHOT_SINGLE_ENEMY, SHOT_PLAYER_1, SHOT_ENEMY_1, SHOT_PLAYER_2, SHOT_ENEMY_2, SHOT_WIDE]

var anchors: Array[Vector3] = []
var markers: Array[Vector2] = []
var _scale: Vector2 = Vector2.ONE
var _offset: Vector2 = Vector2.ZERO
var _defaults: Array[Vector3] = []


## A rig for a layout: `anchors[i]` (B2W2 world) stands on `markers[i]` (stage coordinates). The
## default camera's screen is mapped onto the stage per axis by least squares over the anchors.
func _init(world_anchors: Array[Vector3] = [], stage_markers: Array[Vector2] = []) -> void:
	anchors = world_anchors
	markers = stage_markers
	_defaults.clear()
	for anchor: Vector3 in anchors:
		_defaults.append(project(DEFAULT_POS, DEFAULT_TARGET, anchor))
	_fit()


static func for_singles(near: Vector2, far: Vector2) -> TBattleCameraRig:
	return TBattleCameraRig.new([ANCHOR_SINGLE_PLAYER, ANCHOR_SINGLE_ENEMY], [near, far])


## Doubles: near a is PLAYER_1 (left), near b PLAYER_2, far a ENEMY_1 (right), far b ENEMY_2.
static func for_doubles(near_a: Vector2, far_a: Vector2, near_b: Vector2, far_b: Vector2) -> TBattleCameraRig:
	return TBattleCameraRig.new([ANCHOR_PLAYER_1, ANCHOR_ENEMY_1, ANCHOR_PLAYER_2, ANCHOR_ENEMY_2], [near_a, far_a, near_b, far_b])


## The screen point (DS pixels from the centre, y up) of `point` and its depth along the view.
static func project(pos: Vector3, target: Vector3, point: Vector3) -> Vector3:
	var forward: Vector3 = (target - pos).normalized()
	var right: Vector3 = forward.cross(Vector3.UP).normalized()
	var up: Vector3 = right.cross(forward)
	var d: Vector3 = point - pos
	var depth: float = d.dot(forward)
	var focal: float = HALF_HEIGHT / tan(deg_to_rad(HALF_FOVY_DEGREES))
	return Vector3(d.dot(right) * focal / depth, d.dot(up) * focal / depth, depth)


static func shot_pos_target(shot: StringName) -> PackedVector3Array:
	match shot:
		SHOT_SINGLE_PLAYER:
			return PackedVector3Array([SINGLE_PLAYER_POS, SINGLE_PLAYER_TARGET])
		SHOT_SINGLE_ENEMY:
			return PackedVector3Array([SINGLE_ENEMY_POS, SINGLE_ENEMY_TARGET])
		SHOT_PLAYER_1:
			return PackedVector3Array([PLAYER_1_POS, PLAYER_1_TARGET])
		SHOT_ENEMY_1:
			return PackedVector3Array([ENEMY_1_POS, ENEMY_1_TARGET])
		SHOT_PLAYER_2:
			return PackedVector3Array([PLAYER_2_POS, PLAYER_2_TARGET])
		SHOT_ENEMY_2:
			return PackedVector3Array([ENEMY_2_POS, ENEMY_2_TARGET])
		SHOT_WIDE:
			return PackedVector3Array([WIDE_POS, WIDE_TARGET])
	return PackedVector3Array([DEFAULT_POS, DEFAULT_TARGET])


## The anchor a shot looks at (its index in `anchors`), -1 for the whole field.
func shot_subject(shot: StringName) -> int:
	var singles: bool = anchors.size() == 2
	match shot:
		SHOT_SINGLE_PLAYER:
			return 0
		SHOT_SINGLE_ENEMY:
			return 1
		SHOT_PLAYER_1:
			return -1 if singles else 0
		SHOT_ENEMY_1:
			return -1 if singles else 1
		SHOT_PLAYER_2:
			return -1 if singles else 2
		SHOT_ENEMY_2:
			return -1 if singles else 3
	return -1


func shot_frame(shot: StringName) -> TBattleCameraFrame:
	var pair: PackedVector3Array = shot_pos_target(shot)
	return frame_for(pair[0], pair[1], shot_subject(shot))


## The 2D frame of a camera. With a `subject` anchor, its zoom is the subject's depth ratio and the
## subject lands where B2W2 shows it; without one, the zoom is the mean ratio and the anchors' mean
## position is matched.
func frame_for(pos: Vector3, target: Vector3, subject: int = -1) -> TBattleCameraFrame:
	if anchors.is_empty():
		return TBattleCameraFrame.new()
	var zoom: float = 0.0
	var shift: Vector2 = Vector2.ZERO
	var count: int = 0
	for i: int in anchors.size():
		if subject >= 0 and i != subject:
			continue
		var seen: Vector3 = project(pos, target, anchors[i])
		var ratio: float = _defaults[i].z / seen.z
		zoom += ratio
		count += 1
	zoom /= float(count)
	for i: int in anchors.size():
		if subject >= 0 and i != subject:
			continue
		var seen: Vector3 = project(pos, target, anchors[i])
		shift += to_stage(Vector2(seen.x, seen.y)) - markers[i] * zoom
	shift /= float(count)
	return TBattleCameraFrame.make((STAGE_CENTER - shift) / zoom, zoom)


## Stage pixels that moving `point` (B2W2 world) by `offset` shifts it at the default camera: how
## effects that move a sprite in world units (`TrainerMove`, `McssMoveXY`) move it on the stage.
func stage_shift(point: Vector3, offset: Vector3) -> Vector2:
	var from: Vector3 = project(DEFAULT_POS, DEFAULT_TARGET, point)
	var to: Vector3 = project(DEFAULT_POS, DEFAULT_TARGET, point + offset)
	return to_stage(Vector2(to.x, to.y)) - to_stage(Vector2(from.x, from.y))


## DS screen point (from the centre, y up) to stage coordinates at the default framing.
func to_stage(screen: Vector2) -> Vector2:
	return Vector2(screen.x * _scale.x + _offset.x, screen.y * _scale.y + _offset.y)


## Stage pixels a camera shake of one world unit on x (`axis` 1) or y moves the field by.
func shake_pixels(axis: int) -> Vector2:
	var shift: Vector3 = Vector3(1.0, 0.0, 0.0) if axis == 1 else Vector3(0.0, 1.0, 0.0)
	var total: Vector2 = Vector2.ZERO
	for i: int in anchors.size():
		var moved: Vector3 = project(DEFAULT_POS + shift, DEFAULT_TARGET + shift, anchors[i])
		total += Vector2((moved.x - _defaults[i].x) * _scale.x, (moved.y - _defaults[i].y) * _scale.y)
	return total / float(maxi(anchors.size(), 1))


func _fit() -> void:
	var n: int = anchors.size()
	if n < 2:
		return
	_scale = Vector2(_axis_fit(0).x, _axis_fit(1).x)
	_offset = Vector2(_axis_fit(0).y, _axis_fit(1).y)


func _axis_fit(axis: int) -> Vector2:
	var n: float = float(anchors.size())
	var mean_s: float = 0.0
	var mean_m: float = 0.0
	for i: int in anchors.size():
		mean_s += _defaults[i][axis]
		mean_m += markers[i][axis]
	mean_s /= n
	mean_m /= n
	var num: float = 0.0
	var den: float = 0.0
	for i: int in anchors.size():
		num += (_defaults[i][axis] - mean_s) * (markers[i][axis] - mean_m)
		den += (_defaults[i][axis] - mean_s) * (_defaults[i][axis] - mean_s)
	var slope: float = num / den if den > 0.0 else 1.0
	return Vector2(slope, mean_m - slope * mean_s)
