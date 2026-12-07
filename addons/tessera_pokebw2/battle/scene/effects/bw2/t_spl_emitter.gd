class_name TSplEmitter
extends Node2D
## An SPL particle emitter of the DS, the one of Black 2 / White 2's battle effects: a typed port of
## NoomEngine's `SplEmitter`, itself a translation of pokebw2's `lib/spl` (emitter, emission,
## random generator, scale / colour / alpha / texture animations, child particles, billboards and
## polygons) that plays the game's resources as they are (`particles/<N>/particles.json` and its
## textures).
##
## It runs at 60 steps per second, as the DS. Without a `projection`, positions are in the units of
## B2W2's orthographic view (x from -4 to 4, y from -3 to 3 on the 256x192 screen, y up) and are
## drawn at `px_per_unit` pixels per unit with y down; the node stands where unit (0, 0) is. With
## one (a move's emitters, which live in the 3D stage), positions are world units and each particle
## is put on the stage, at the size its depth gives it, by `TBw2Projection.project`; the node then
## stands on the layout's origin.
@warning_ignore_start("integer_division")

signal finished

const STEP: float = 1.0 / 60.0
const AIR_BASE: int = 384
const FX: float = 4096.0

@export var px_per_unit: float = 64.0

## Where the emitter is, in units (the resource's `emitterBasePos` is added).
var origin: Vector3 = Vector3.ZERO
var speed: float = 1.0
## Starts emitting on the first frame, without the emitter's `startDelay`.
var skip_start_delay: bool = false
## Puts world positions on the stage (see above). Null: the orthographic view.
var projection: TBw2Projection = null
## The particle resource's number, for `ParticleDelete`.
var resource_id: int = -1

## SPL's random state (`gSPLRandomState`, spl_random.c). The DS starts it at 0 when it boots and
## every particle of the game moves it on, so by any effect it is as good as random; here it starts
## from Godot's random number the first time an emitter is made (`seed_random` fixes it, for tests).
static var _random: int = 0
static var _seeded: bool = false
static var _cache: Dictionary[String, Dictionary] = {}


class Particle:
	var pos: Vector3 = Vector3.ZERO
	var vel: Vector3 = Vector3.ZERO
	var emitter_pos: Vector3 = Vector3.ZERO
	var base_scale: float = 1.0
	var anim_scale: float = 1.0
	var color: Vector3i = Vector3i(31, 31, 31)
	var base_alpha: int = 31
	var anim_alpha: int = 31
	var rotation: int = 0
	var ang_vel: int = 0
	var life: int = 1
	var age: int = 0
	var texture: String = ""
	var loop_factor: int = 0
	var life_factor: int = 0
	var loop_offset: int = 0


var _h: Dictionary = {}
var _textures: Dictionary = {}
var _wraps: Dictionary = {}
var _pos: Vector3 = Vector3.ZERO
var _axis: Vector3 = Vector3.ZERO
var _cross1: Vector3 = Vector3.ZERO
var _cross2: Vector3 = Vector3.ZERO
var _radius: float = 0.0
var _length: float = 0.0
var _vel_pos_amp: float = 0.0
var _vel_axis_amp: float = 0.0
var _base_scale: float = 0.0
var _life: int = 0
var _emission: float = 0.0
var _emission_frac: float = 0.0
var _age: int = 0
var _started: bool = false
var _done: bool = false
var _acc: float = 0.0
var _particles: Array[Particle] = []
var _children: Array[Particle] = []
var _stopped: bool = false
var _aimed: bool = false
var _aim_target: Vector3 = Vector3.ZERO
var _spin_axis: String = ""
var _batch_texture: Texture2D = null
var _batch_points: PackedVector2Array = PackedVector2Array()
var _batch_uvs: PackedVector2Array = PackedVector2Array()
var _batch_colors: PackedColorArray = PackedColorArray()
var _batch_indices: PackedInt32Array = PackedInt32Array()


## Emitter `index` of the resource in `dir`, or null.
## Starts SPL's random numbers from `value` (a test that wants the same particles every run).
static func seed_random(value: int) -> void:
	_random = value & 0xFFFFFFFF
	_seeded = true


static func create(dir: String, index: int) -> TSplEmitter:
	if not _seeded:
		seed_random(randi())
	var resource: Dictionary = load_resource(dir)
	var list: Array = resource.get("emitters", []) as Array
	if index < 0 or index >= list.size():
		return null
	var emitter: TSplEmitter = TSplEmitter.new()
	emitter.name = "Spl_%s_%d" % [dir.get_file(), index]
	emitter._h = list[index] as Dictionary
	emitter._textures = resource["textures"] as Dictionary
	emitter._wraps = resource.get("wraps", {}) as Dictionary
	emitter._init_emitter()
	return emitter


## `particles.json` and its textures: {"emitters": [...], "textures": {name: Texture2D},
## "wraps": {name: [repeat, flip]}} (each "none", "s", "t" or "st", the texture's `G3_TexImageParam`).
static func load_resource(dir: String) -> Dictionary:
	if _cache.has(dir):
		return _cache[dir]
	var path: String = dir.path_join("particles.json")
	var emitters: Array = []
	var textures: Dictionary = {}
	var wraps: Dictionary = {}
	var file: JSON = load(path) as JSON if ResourceLoader.exists(path) else null
	if file != null:
		if file.data is Dictionary:
			var data: Dictionary = file.data as Dictionary
			emitters = data.get("emitters", []) as Array
			for entry: Variant in data.get("textures", []) as Array:
				var texture_name: String = str((entry as Dictionary).get("name", ""))
				var texture_path: String = dir.path_join(texture_name + ".png")
				if ResourceLoader.exists(texture_path):
					textures[texture_name] = load(texture_path)
				wraps[texture_name] = [str((entry as Dictionary).get("repeat", "none")), str((entry as Dictionary).get("flip", "none"))]
	var out: Dictionary = {"emitters": emitters, "textures": textures, "wraps": wraps}
	_cache[dir] = out
	return out


static func clear_cache() -> void:
	_cache.clear()


## The scales of `BtlvEffvm_InitEmitter` (fx: 4096 = x1, 0 = unchanged): radius and length,
## particle life, size and "camera" (initial speeds).
func apply_scales(radius_scale: int, life_scale: int, scale_scale: int, camera_scale: int) -> void:
	if radius_scale != 0:
		_radius *= radius_scale / FX
		_length *= radius_scale / FX
	if life_scale != 0:
		_life = (_life * life_scale) >> 12
	if scale_scale != 0:
		_base_scale *= scale_scale / FX
	if camera_scale != 0:
		_vel_pos_amp *= camera_scale / FX
		_vel_axis_amp *= camera_scale / FX


## `BtlvEffvm_InitEmitter` for an emitter that goes from one place to another: the magnet and the
## convergence pull towards `to` (relative to the emitter), and the emitter's axis is turned about
## the vertical so that it points there (`flip` mirrors it).
func aim(to: Vector3, flip: bool) -> void:
	_aimed = true
	_aim_target = to
	var flat: Vector3 = Vector3(to.x, 0.0, to.z)
	var along: Vector3 = Vector3(_axis.x, 0.0, _axis.z)
	if flat.length_squared() < 0.000001 or along.length_squared() < 0.000001:
		return
	flat = flat.normalized()
	along = along.normalized()
	var angle: float = acos(clampf(along.dot(flat), -1.0, 1.0))
	var turn_axis: Vector3 = along.cross(flat)
	if turn_axis.length_squared() > 0.000001:
		_axis = _axis.rotated(turn_axis.normalized(), angle).normalized()
	elif angle > 1.0:
		_axis = Vector3(-_axis.x, _axis.y, -_axis.z)
	if flip:
		_axis = Vector3(-_axis.x, _axis.y, -_axis.z)
	_spin_axis = "x" if angle < PI * 0.25 or angle > PI * 0.75 else "z"


## Moves the emitter (world units, or units of the orthographic view).
func move_to(value: Vector3) -> void:
	origin = value
	_pos = origin + _vec(_h.get("emitterBasePos", {}) as Dictionary)


## Whether the emitter never ends by itself (no life time, or not `autoTerminate`).
func is_endless() -> bool:
	return _int("emitterLifeTime", 0) == 0 or not _flag("autoTerminate", true)


## Stops emitting; the emitter ends when its particles are gone.
func stop() -> void:
	_stopped = true


func is_done() -> bool:
	return _done


func particle_count() -> int:
	return _particles.size() + _children.size()


func _ready() -> void:
	_pos = origin + _vec(_h.get("emitterBasePos", {}) as Dictionary)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	if _done:
		return
	_acc += delta * speed
	var steps: int = 0
	while _acc >= STEP and steps < 8:
		_acc -= STEP
		steps += 1
		_step()
		if _done:
			finished.emit()
			queue_free()
			return
	if steps > 0:
		queue_redraw()


static func _next() -> int:
	_random = (_random * 0x5eedf715 + 0x1b0cb173) & 0xFFFFFFFF
	return _random


static func _fx24() -> float:
	var value: int = _next()
	if value >= 0x80000000:
		value -= 0x100000000
	return float(value >> 8) / FX


static func _range(extent: float) -> float:
	return extent * float((_next() >> 23) - 256) / 256.0


static func _vary(value: float, variance: int) -> float:
	return value * float(255 + variance - ((variance * (_next() >> 24)) >> 7)) / 256.0


static func _random_dir(xy_only: bool = false) -> Vector3:
	var direction: Vector3 = Vector3.ZERO
	direction.x = _fx24()
	direction.y = _fx24()
	if not xy_only:
		direction.z = _fx24()
	return direction.normalized() if direction.length_squared() > 0.0 else Vector3.ZERO


func _num(key: String, default: float) -> float:
	return float(_h.get(key, default))


func _int(key: String, default: int) -> int:
	return int(_h.get(key, default))


func _flag(key: String, default: bool = false) -> bool:
	return bool(_h.get(key, default))


func _text(key: String, default: String) -> String:
	return str(_h.get(key, default))


func _part(key: String) -> Dictionary:
	return _h.get(key, {}) as Dictionary


func _init_emitter() -> void:
	_axis = _vec(_part("axis"))
	_radius = _num("radius", 0.0) / FX
	_length = _num("length", 0.0) / FX
	_vel_pos_amp = _num("initVelPositionAmplifier", 0.0) / FX
	_vel_axis_amp = _num("initVelAxisAmplifier", 0.0) / FX
	_base_scale = _num("baseScale", FX) / FX
	_life = _int("particleLifeTime", 1)
	_emission = _num("emissionCount", FX) / FX


func _vec(data: Dictionary) -> Vector3:
	return Vector3(float(data.get("x", 0)), float(data.get("y", 0)), float(data.get("z", 0))) / FX


func _step() -> void:
	if not _started and (skip_start_delay or _age >= _int("startDelay", 0)):
		_started = true
		_age = 0
	_update()
	var life_time: int = _int("emitterLifeTime", 0)
	if _stopped or (_flag("autoTerminate", true) and life_time != 0 and _started and _age > life_time):
		if _particles.is_empty() and _children.is_empty():
			_done = true


func _update() -> void:
	var life_time: int = _int("emitterLifeTime", 0)
	var interval: int = maxi(1, _int("emissionInterval", 1))
	if (life_time == 0 or _age < life_time) and _age % interval == 0 and _started and not _stopped:
		_emit()
	var air: float = float(_int("airResistance", 128) + AIR_BASE) / 512.0
	var scale_anim: Dictionary = _part("scaleAnim")
	var color_anim: Dictionary = _part("colorAnim")
	var alpha_anim: Dictionary = _part("alphaAnim")
	var texture_anim: Dictionary = _part("textureAnim")
	if bool(color_anim.get("randomStart", false)):
		color_anim = {}
	if bool(texture_anim.get("randomStart", false)):
		texture_anim = {}
	var child: Dictionary = _part("childResource")
	var follow: bool = _flag("followEmitter")
	var keep: Array[Particle] = []
	for p: Particle in _particles:
		var life_rate: int = ((p.life_factor * p.age) >> 8) & 0xFF
		var loop_rate: int = (p.loop_offset + ((p.loop_factor * p.age) >> 8)) & 0xFF
		if not scale_anim.is_empty():
			p.anim_scale = _curve(scale_anim, loop_rate if bool(scale_anim.get("loop", false)) else life_rate) / FX
		if not color_anim.is_empty():
			_anim_color(p, color_anim, loop_rate if bool(color_anim.get("loop", false)) else life_rate)
		if not alpha_anim.is_empty():
			var level: int = _curve(alpha_anim, loop_rate if bool(alpha_anim.get("loop", false)) else life_rate)
			p.anim_alpha = (level * (255 - ((int(alpha_anim.get("randomRange", 0)) * (_next() >> 24)) >> 8))) >> 8
		if not texture_anim.is_empty():
			_anim_texture(p, texture_anim, loop_rate if bool(texture_anim.get("loop", false)) else life_rate)
		if follow:
			p.emitter_pos = _pos
		p.rotation = (p.rotation + p.ang_vel) & 0xFFFF
		p.vel = p.vel * air + _behave(p)
		p.pos += p.vel
		if not child.is_empty():
			var since: float = p.age - p.life * int(child.get("emissionDelay", 0)) / 256.0
			if since >= 0.0 and int(since) % maxi(1, int(child.get("emissionInterval", 1))) == 0:
				_emit_children(p, child)
		p.age += 1
		if p.age <= p.life:
			keep.append(p)
	_particles = keep
	if not child.is_empty():
		var kept: Array[Particle] = []
		for p: Particle in _children:
			var rate: int = ((p.age << 8) / p.life) & 0xFF
			if bool(child.get("hasScaleAnim", false)):
				var end_scale: int = int(child.get("endScale", 4096))
				p.anim_scale = (end_scale + (end_scale - 4096) * (rate - 255) / 255) / FX
			if bool(child.get("hasAlphaAnim", false)):
				p.anim_alpha = (255 - rate) * 31 / 255
			if bool(child.get("followEmitter", false)):
				p.emitter_pos = _pos
			p.rotation = (p.rotation + p.ang_vel) & 0xFFFF
			p.vel = p.vel * air + (_behave(p) if bool(child.get("hasBehaviors", false)) else Vector3.ZERO)
			p.pos += p.vel
			p.age += 1
			if p.age <= p.life:
				kept.append(p)
		_children = kept
	_age += 1


## The resource's behaviours (`lib/spl/src/spl_behavior.c`), in the library's order: the
## acceleration gravity, the random force and the magnet give a particle this step; the spin and
## the convergence move it directly.
func _behave(p: Particle) -> Vector3:
	var acc: Vector3 = Vector3.ZERO
	if _h.has("gravityBehavior"):
		acc += _vec(_part("gravityBehavior").get("magnitude", {}) as Dictionary)
	if _h.has("randomBehavior"):
		var random: Dictionary = _part("randomBehavior")
		if p.age % maxi(1, int(random.get("applyInterval", 1))) == 0:
			var extent: Vector3 = _vec(random.get("magnitude", {}) as Dictionary)
			acc += Vector3(_range(extent.x), _range(extent.y), _range(extent.z))
	if _h.has("magnetBehavior"):
		var magnet: Dictionary = _part("magnetBehavior")
		var pull: Vector3 = _aim_target if _aimed else _vec(magnet.get("target", {}) as Dictionary)
		acc += (pull - p.pos - p.vel) * (float(magnet.get("force", 0)) / FX)
	if _h.has("spinBehavior"):
		var spin: Dictionary = _part("spinBehavior")
		var turn: float = float(int(spin.get("angle", 0)) & 0xFFFF) / 65536.0 * TAU
		match _spin_axis if _spin_axis != "" else str(spin.get("axis", "y")):
			"x":
				p.pos = p.pos.rotated(Vector3.RIGHT, turn)
			"z":
				p.pos = p.pos.rotated(Vector3.BACK, turn)
			_:
				p.pos = p.pos.rotated(Vector3.UP, turn)
	if _h.has("convergenceBehavior"):
		var convergence: Dictionary = _part("convergenceBehavior")
		var goal: Vector3 = _aim_target if _aimed else _vec(convergence.get("target", {}) as Dictionary)
		p.pos += (goal - p.pos) * (float(convergence.get("force", 0)) / FX)
	return acc


func _compute_axes() -> void:
	var axis: Vector3 = _axis.normalized()
	match _text("emissionAxis", "y"):
		"x":
			axis = Vector3(1.0, 0.0, 0.0)
		"y":
			axis = Vector3(0.0, 1.0, 0.0)
		"z":
			axis = Vector3(0.0, 0.0, 1.0)
	var up: Vector3 = Vector3(0.0, 1.0, 0.0)
	if absf(absf(up.dot(axis)) - 1.0) < 0.0001:
		up = Vector3(1.0, 0.0, 0.0)
	_cross1 = axis.cross(up).normalized()
	_cross2 = axis.cross(_cross1).normalized()


func _tilt(value: Vector3) -> Vector3:
	var normal: Vector3 = _cross1.cross(_cross2).normalized()
	return _cross1 * value.x + _cross2 * value.y + normal * value.z


func _emit() -> void:
	var total: float = _emission + _emission_frac
	var count: int = int(total)
	_emission_frac = total - count
	var type: String = _text("emissionType", "point")
	if type in ["circle_border", "circle_border_uniform", "circle", "cylinder_surface", "cylinder", "hemisphere_surface", "hemisphere"]:
		_compute_axes()
	var velocity_variance: int = _int("velocityVariance", 0)
	var color_anim: Dictionary = _part("colorAnim")
	var texture_anim: Dictionary = _part("textureAnim")
	var circle_count: int = 0
	for i: int in count:
		var p: Particle = Particle.new()
		var pos: Vector3 = Vector3.ZERO
		var out_dir: Vector3 = Vector3.ZERO
		match type:
			"sphere_surface":
				pos = _random_dir() * _radius
			"circle_border":
				var d: Vector3 = _random_dir(true)
				pos = _tilt(Vector3(d.x * _radius, d.y * _radius, 0.0))
			"circle_border_uniform":
				var angle: float = float((circle_count * 0x10000) / count) / 65536.0 * TAU
				circle_count += 1
				pos = _tilt(Vector3(sin(angle) * _radius, cos(angle) * _radius, 0.0))
			"sphere":
				var d: Vector3 = _random_dir()
				pos = Vector3(d.x * _radius * _range(1.0), d.y * _radius * _range(1.0), d.z * _radius * _range(1.0))
			"circle":
				var d: Vector3 = _random_dir(true)
				var x: float = d.x * _radius * _range(1.0)
				var y: float = d.y * _radius * _range(1.0)
				pos = _tilt(Vector3(x, y, 0.0))
			"hemisphere_surface", "hemisphere":
				var d: Vector3 = _random_dir()
				var facing: float = _cross1.cross(_cross2).dot(d)
				if facing < 0.0 or (facing == 0.0 and type == "hemisphere_surface"):
					d = -d
				if type == "hemisphere":
					d = Vector3(d.x * (_range(1.0) * 0.5 + 0.5), d.y * (_range(1.0) * 0.5 + 0.5), d.z * (_range(1.0) * 0.5 + 0.5))
				pos = d * _radius
			"cylinder_surface", "cylinder":
				var d: Vector3 = _random_dir(true)
				out_dir = d
				var on_surface: bool = type == "cylinder_surface"
				var x: float = d.x * _radius * (1.0 if on_surface else _range(1.0))
				var y: float = d.y * _radius * (1.0 if on_surface else _range(1.0))
				pos = _tilt(Vector3(x, y, _range(_length)))
		var pos_amp: float = _vary(_vel_pos_amp, velocity_variance)
		var axis_amp: float = _vary(_vel_axis_amp, velocity_variance)
		var direction: Vector3 = Vector3.ZERO
		if type == "cylinder_surface":
			direction = (_cross1 * out_dir.x + _cross2 * out_dir.y).normalized()
		elif pos == Vector3.ZERO:
			direction = _random_dir()
		else:
			direction = pos.normalized()
		p.pos = pos
		p.vel = direction * pos_amp + _axis * axis_amp
		p.emitter_pos = _pos
		p.base_scale = _vary(_base_scale, _int("scaleVariance", 0))
		if not color_anim.is_empty() and bool(color_anim.get("randomStart", false)):
			var choices: Array[Dictionary] = [color_anim["start"] as Dictionary, _part("color"), color_anim["end"] as Dictionary]
			p.color = _rgb(choices[(_next() >> 20) % 3])
		else:
			p.color = _rgb(_part("color"))
		p.base_alpha = _int("baseAlpha", 31)
		if _flag("randomInitAngle"):
			p.rotation = _next() & 0xFFFF
		else:
			p.rotation = _int("initAngle", 0) & 0xFFFF
		if _flag("hasRotation"):
			var low: int = _int("minRotation", 0)
			var high: int = _int("maxRotation", 0)
			p.ang_vel = ((high - low) * (_next() >> 20) + (low << 12)) >> 12
		var life_variance: int = _int("lifeTimeVariance", 0)
		p.life = ((_life * (255 - ((life_variance * (_next() >> 24)) >> 8))) >> 8) + 1
		if not texture_anim.is_empty() and bool(texture_anim.get("randomStart", false)):
			var names: Array = texture_anim["textures"] as Array
			p.texture = str(names[(_next() >> 20) % names.size()])
		elif not texture_anim.is_empty():
			p.texture = str((texture_anim["textures"] as Array)[0])
		else:
			p.texture = _text("texture", "")
		p.loop_factor = 0xffff / maxi(1, _int("loopTime", 1))
		p.life_factor = 0xffff / p.life
		p.loop_offset = (_next() >> 24) if _flag("randomLoopOffset") else 0
		_particles.append(p)


func _emit_children(parent: Particle, child: Dictionary) -> void:
	var ratio: float = float(child.get("velocityRatio", 0)) / 256.0
	var random_speed: float = float(child.get("randomInitVelMag", 0)) / FX
	for i: int in int(child.get("emissionCount", 1)):
		var p: Particle = Particle.new()
		p.pos = parent.pos
		var velocity: Vector3 = parent.vel * ratio
		velocity.x += _range(random_speed)
		velocity.y += _range(random_speed)
		velocity.z += _range(random_speed)
		p.vel = velocity
		p.emitter_pos = parent.emitter_pos
		p.base_scale = parent.base_scale * parent.anim_scale * (int(child.get("scaleRatio", 0)) + 1) / 64.0
		p.color = _rgb(child.get("color", {}) as Dictionary) if bool(child.get("useChildColor", false)) else parent.color
		p.base_alpha = (parent.base_alpha * (parent.anim_alpha + 1)) >> 5
		match str(child.get("rotationType", "none")):
			"angle":
				p.rotation = parent.rotation
			"angle_and_velocity":
				p.rotation = parent.rotation
				p.ang_vel = parent.ang_vel
		p.life = maxi(1, int(child.get("lifeTime", 1)))
		p.texture = str(child.get("texture", ""))
		_children.append(p)


func _rgb(data: Dictionary) -> Vector3i:
	return Vector3i(int(data.get("red", 31)), int(data.get("green", 31)), int(data.get("blue", 31)))


## The start / mid / end curve of the scale and alpha animations, with the life from 0 to 255.
func _curve(anim: Dictionary, rate: int) -> int:
	var start: int = int(anim["start"])
	var mid: int = int(anim["mid"])
	var end: int = int(anim["end"])
	var fade_in: int = int(anim["in"])
	var fade_out: int = int(anim["out"])
	if rate < fade_in:
		return start + (mid - start) * rate / fade_in
	if rate < fade_out:
		return mid
	return end + (end - mid) * (rate - 255) / (255 - fade_out)


func _anim_color(p: Particle, anim: Dictionary, rate: int) -> void:
	var fade_in: int = int(anim["in"])
	var peak: int = int(anim["peak"])
	var fade_out: int = int(anim["out"])
	var start: Vector3i = _rgb(anim["start"] as Dictionary)
	var mid: Vector3i = _rgb(_part("color"))
	var end: Vector3i = _rgb(anim["end"] as Dictionary)
	var interpolate: bool = bool(anim.get("interpolate", false))
	if rate < fade_in:
		p.color = start
	elif rate < peak:
		p.color = _mix(start, mid, rate - fade_in, peak - fade_in) if interpolate else mid
	elif rate < fade_out:
		p.color = _mix(mid, end, rate - peak, fade_out - peak) if interpolate else end
	else:
		p.color = end


func _mix(from: Vector3i, to: Vector3i, step: int, steps: int) -> Vector3i:
	return Vector3i(from.x + step * (to.x - from.x) / steps, from.y + step * (to.y - from.y) / steps, from.z + step * (to.z - from.z) / steps)


func _anim_texture(p: Particle, anim: Dictionary, rate: int) -> void:
	var names: Array = anim["textures"] as Array
	var step: int = int(anim.get("step", 255))
	for i: int in names.size():
		if rate < step * (i + 1):
			p.texture = str(names[i])
			return


## Draws every particle as quads gathered into triangle arrays: the particles one after another
## that share a texture go to the GPU in one draw call (`_flush_batch`), in the order the DS draws
## them. Drawn one by one, with a transform each and a polygon for every repeat of a texture, the
## Ball's opening (48 particles) took about 200 draw calls, which held the Android emulator at about
## 15 frames a second while it showed.
func _draw() -> void:
	var draw_type: String = _text("drawType", "billboard")
	var child: Dictionary = _part("childResource")
	var child_type: String = str(child.get("drawType", "billboard"))
	var children_first: bool = _flag("drawChildrenFirst")
	if children_first:
		_draw_list(_children, child_type, true)
	if not _flag("hideParent"):
		_draw_list(_particles, draw_type, false)
	if not children_first:
		_draw_list(_children, child_type, true)
	_flush_batch()


func _draw_list(list: Array[Particle], draw_type: String, is_child: bool) -> void:
	var aspect: float = _num("aspectRatio", FX) / FX
	var direction_mode: String = _text("scaleAnimDir", "xy")
	var polygon: Vector2 = Vector2.ZERO if is_child else Vector2(_num("polygonX", 0.0), _num("polygonY", 0.0)) / FX
	var stretch: float = _num("dirStretch", 0.0) / FX
	var plane_xz: bool = _text("polygonReferencePlane", "xy") == "xz"
	var shifts: Dictionary = _part("childResource") if is_child else _h
	var tiles: Vector2i = Vector2i(1 << int(shifts.get("textureRepeatShiftS", 0)), 1 << int(shifts.get("textureRepeatShiftT", 0)))
	for index: int in range(list.size() - 1, -1, -1):
		var p: Particle = list[index]
		var alpha: int = (p.base_alpha * (p.anim_alpha + 1)) >> 5
		if alpha <= 0:
			continue
		var texture: Texture2D = _textures.get(p.texture) as Texture2D
		if texture == null:
			continue
		var size_x: float = p.base_scale * aspect
		var size_y: float = p.base_scale
		if direction_mode == "xy" or direction_mode == "x":
			size_x *= p.anim_scale
		if direction_mode == "xy" or direction_mode == "y":
			size_y *= p.anim_scale
		var at: Vector3 = p.pos + p.emitter_pos
		var unit: float = px_per_unit
		var seen: Vector3 = p.vel
		if projection != null:
			var placed: Vector3 = projection.project(at)
			var ahead: Vector3 = projection.project(at + p.vel)
			unit = placed.z
			seen = Vector3(ahead.x - placed.x, placed.y - ahead.y, TBw2Projection.depth_of(p.vel) * unit)
			at = Vector3(placed.x / unit, -placed.y / unit, 0.0)
		var basis_x: Vector2 = Vector2.ZERO
		var basis_y: Vector2 = Vector2.ZERO
		match draw_type:
			"directional_billboard":
				var across: Vector3 = Vector3(seen.y, -seen.x, 0.0)
				if across.length_squared() == 0.0:
					continue
				across = across.normalized()
				size_y *= (1.0 - absf(seen.normalized().z)) * stretch + 1.0
				basis_x = Vector2(across.x, across.y) * size_x
				basis_y = Vector2(-across.y, across.x) * size_y
			"polygon", "directional_polygon", "directional_polygon_center":
				var turn: float = float(p.rotation) / 65536.0 * TAU
				var rows: Array[Vector3] = _rotation_rows(sin(turn), cos(turn))
				var second: Vector3 = rows[2] if plane_xz else rows[1]
				basis_x = Vector2(rows[0].x, rows[0].y) * size_x
				basis_y = Vector2(second.x, second.y) * size_y
			_:
				var turn: float = float(p.rotation) / 65536.0 * TAU
				basis_x = Vector2(cos(turn), sin(turn)) * size_x
				basis_y = Vector2(-sin(turn), cos(turn)) * size_y
		var place: Transform2D = Transform2D(Vector2(basis_x.x, -basis_x.y) * unit, Vector2(-basis_y.x, basis_y.y) * unit, Vector2(at.x, -at.y) * unit)
		var tint: Color = Color(p.color.x / 31.0, p.color.y / 31.0, p.color.z / 31.0, alpha / 31.0)
		_draw_wrapped(texture, p.texture, place, Rect2(polygon.x - 1.0, -polygon.y - 1.0, 2.0, 2.0), tiles, tint)


## Draws a particle's quad as the DS does (spl_draw.c): its texture coordinates run to `tiles`
## times the texture (`FX16_ONE << textureRepeatShift`), so a texture that repeats is drawn that
## many times across, every other copy mirrored when it flips (a quarter of a circle becomes the
## whole circle, half a ray the ray); one that does not repeat clamps, and only its first copy is
## drawn. `place` puts the quad's corners on the stage; the quads join the current batch.
func _draw_wrapped(texture: Texture2D, texture_name: String, place: Transform2D, rect: Rect2, tiles: Vector2i, tint: Color) -> void:
	if texture != _batch_texture:
		_flush_batch()
		_batch_texture = texture
	if tiles == Vector2i.ONE:
		_add_quad(place, rect.position, rect.size, Vector2(0.0, 1.0), Vector2(0.0, 1.0), tint)
		return
	var wrap_mode: Array = _wraps.get(texture_name, ["none", "none"]) as Array
	var repeat: String = str(wrap_mode[0])
	var flip: String = str(wrap_mode[1])
	var across: int = tiles.x if repeat.contains("s") else 1
	var down: int = tiles.y if repeat.contains("t") else 1
	var cell: Vector2 = rect.size / Vector2(tiles)
	for j: int in down:
		for i: int in across:
			var u: Vector2 = Vector2(1.0, 0.0) if flip.contains("s") and i % 2 == 1 else Vector2(0.0, 1.0)
			var v: Vector2 = Vector2(1.0, 0.0) if flip.contains("t") and j % 2 == 1 else Vector2(0.0, 1.0)
			_add_quad(place, rect.position + cell * Vector2(i, j), cell, u, v, tint)


## Adds a quad from `corner` of `size` (texture coordinates from `u.x` to `u.y` across and `v.x`
## to `v.y` down), placed by `place`, to the batch.
func _add_quad(place: Transform2D, corner: Vector2, size: Vector2, u: Vector2, v: Vector2, tint: Color) -> void:
	var first: int = _batch_points.size()
	_batch_points.append(place * corner)
	_batch_points.append(place * (corner + Vector2(size.x, 0.0)))
	_batch_points.append(place * (corner + size))
	_batch_points.append(place * (corner + Vector2(0.0, size.y)))
	_batch_uvs.append(Vector2(u.x, v.x))
	_batch_uvs.append(Vector2(u.y, v.x))
	_batch_uvs.append(Vector2(u.y, v.y))
	_batch_uvs.append(Vector2(u.x, v.y))
	for k: int in 4:
		_batch_colors.append(tint)
	_batch_indices.append_array(PackedInt32Array([first, first + 1, first + 2, first, first + 2, first + 3]))


## Sends the gathered quads as one draw call and starts an empty batch.
func _flush_batch() -> void:
	if _batch_texture != null and not _batch_indices.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _batch_indices, _batch_points, _batch_colors,
			_batch_uvs, PackedInt32Array(), PackedFloat32Array(), _batch_texture.get_rid())
	_batch_texture = null
	_batch_points = PackedVector2Array()
	_batch_uvs = PackedVector2Array()
	_batch_colors = PackedColorArray()
	_batch_indices = PackedInt32Array()


func _rotation_rows(sine: float, cosine: float) -> Array[Vector3]:
	if _text("polygonRotAxis", "y") == "xyz":
		var a: float = (1.0 - cosine) / 3.0
		var b: float = sine * float(0x93d) / FX
		var sum: float = a + b
		var difference: float = a - b
		a += cosine
		return [Vector3(a, difference, sum), Vector3(sum, a, difference), Vector3(difference, sum, a)]
	return [Vector3(cosine, 0.0, -sine), Vector3(0.0, 1.0, 0.0), Vector3(sine, 0.0, cosine)]
