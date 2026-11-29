class_name TBw2Projection
extends RefCounted
## Black 2 / White 2's battle is a 3D stage seen by a perspective camera; Tessera's is flat. This
## puts a point of that stage (world units, y up) on Tessera's stage for an effect that goes from
## one Pokémon to another: the point is projected as B2W2's default camera does (`btlv_camera.c`,
## onto the DS screen) and that screen is then laid over Tessera's so that each of the two Pokémon
## falls on its slot at its size, blending from one to the other in between. The camera's own
## moves are not here: `TBattleCamera` moves the whole stage.

const CAMERA_POS: Vector3 = Vector3(6.7, 6.7, 17.3)
const CAMERA_TARGET: Vector3 = Vector3(0.0, 2.6, 0.0)
const TAN_FOVY: float = 921.0 / 3991.0
const ASPECT: float = 1.35
## DS pixels per unit of the orthographic view of the particles (x -4 to 4, y -3 to 3).
const ORTHO_PIXELS: float = 32.0
## Sprite pixels per world unit of a Pokémon drawn at scale 1.
const SPRITE_PIXELS: float = 16.0
## `DEFAULT_POS_SINGLE` and `DEFAULT_POS_DOUBLE` of `btlv_mcss.c`, by B2W2 place (0 and 1 in a
## single battle, 2 to 5 in a double one; even the player's).
const PLACES: Array[Vector3] = [
	Vector3(0.5, 0.39990234, 7.0), Vector3(0.30004883, 0.39990234, -10.0),
	Vector3(-1.6875, 0.39990234, 6.375), Vector3(2.4250488, 0.39990234, -10.375),
	Vector3(2.5, 0.39990234, 7.625), Vector3(-2.199951, 0.39990234, -11.5625),
]
## `DEFAULT_SCALE_SINGLE` and `DEFAULT_SCALE_DOUBLE`.
const SCALES: PackedFloat64Array = [1.0117188, 1.1091309, 1.1074219, 1.0971680, 0.9008789, 1.1953125]
## Emitters stand this far in front of the Pokémon (`BtlvEffvm_InitEmitter`).
const EMITTER_Z: float = 0.3125

var from_world: Vector3 = Vector3.ZERO
var to_world: Vector3 = Vector3.ZERO

var _from_screen: Vector3 = Vector3.ZERO
var _to_screen: Vector3 = Vector3.ZERO
var _from_stage: Vector2 = Vector2.ZERO
var _to_stage: Vector2 = Vector2.ZERO
var _from_scale: float = 1.0
var _to_scale: float = 1.0
var _span: Vector2 = Vector2.ZERO


## A world point on the DS screen: x and y in pixels from its centre (y down) and, in z, how many
## pixels a world unit is at that depth.
static func screen(point: Vector3) -> Vector3:
	var forward: Vector3 = (CAMERA_TARGET - CAMERA_POS).normalized()
	var side: Vector3 = forward.cross(Vector3.UP).normalized()
	var up: Vector3 = side.cross(forward)
	var offset: Vector3 = point - CAMERA_POS
	var depth: float = maxf(offset.dot(forward), 0.5)
	var x: float = offset.dot(side) / (depth * TAN_FOVY * ASPECT) * 4.0 * ORTHO_PIXELS
	var y: float = offset.dot(up) / (depth * TAN_FOVY) * 3.0 * ORTHO_PIXELS
	return Vector3(x, -y, 3.0 * ORTHO_PIXELS / (depth * TAN_FOVY))


## How deep into the view a direction of the world points (1 away from the camera).
static func depth_of(direction: Vector3) -> float:
	return direction.dot((CAMERA_TARGET - CAMERA_POS).normalized())


static func place_world(place: int) -> Vector3:
	return PLACES[clampi(place, 0, PLACES.size() - 1)]


## Stage pixels per DS pixel at a slot: its sprite's scale over the size B2W2 draws it at there.
static func slot_scale(slot: TBattleSlot, place: int) -> float:
	var index: int = clampi(place, 0, PLACES.size() - 1)
	return absf(slot.full_scale().x) * SPRITE_PIXELS / (SCALES[index] * screen(PLACES[index]).z)


## Stage pixels per world unit at a slot.
static func slot_unit(slot: TBattleSlot, place: int) -> float:
	return absf(slot.full_scale().x) * SPRITE_PIXELS / SCALES[clampi(place, 0, PLACES.size() - 1)]


## Lays the view between two slots (the same one twice for an effect on one Pokémon); `from_place`
## and `to_place` are their B2W2 places.
func setup(from_slot: TBattleSlot, from_place: int, to_slot: TBattleSlot, to_place: int) -> void:
	from_world = place_world(from_place)
	to_world = place_world(to_place)
	_from_screen = screen(from_world)
	_to_screen = screen(to_world)
	_from_stage = from_slot.position
	_to_stage = to_slot.position
	_from_scale = slot_scale(from_slot, from_place)
	_to_scale = slot_scale(to_slot, to_place)
	_span = Vector2(_to_screen.x - _from_screen.x, _to_screen.y - _from_screen.y)


## A world point on the stage: x and y in the layout's coordinates and, in z, the pixels a world
## unit is there.
func project(point: Vector3) -> Vector3:
	var at: Vector3 = screen(point)
	var flat: Vector2 = Vector2(at.x, at.y)
	var from_flat: Vector2 = Vector2(_from_screen.x, _from_screen.y)
	var weight: float = 0.0
	if _span.length_squared() > 0.0001:
		weight = clampf((flat - from_flat).dot(_span) / _span.length_squared(), -0.5, 1.5)
	var size: float = maxf(lerpf(_from_scale, _to_scale, weight), 0.05)
	var near: Vector2 = _from_stage + (flat - from_flat) * _from_scale
	var far: Vector2 = _to_stage + (flat - Vector2(_to_screen.x, _to_screen.y)) * _to_scale
	var stage: Vector2 = near.lerp(far, weight)
	return Vector3(stage.x, stage.y, at.z * size)
