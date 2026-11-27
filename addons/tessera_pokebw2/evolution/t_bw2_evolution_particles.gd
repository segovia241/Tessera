class_name TBw2EvolutionParticles
extends RefCounted
## The sparkles of B2W2's evolution scene: the emitters of the scene's particle file
## (`art/evolution/particles.json`, the game's SPL resource as extracted) started on the frames of
## `shinka_demo_effect.c` (`EVENTS`), seen by its camera (13 units away, 20 degrees). A plain reading
## of the SPL emitter: shape, start delay, interval, count, lifetime, speed from the position and the
## axis, air resistance, spin around the axis, and the scale, alpha and color curves.

const FILE: String = "res://addons/tessera_pokebw2/art/evolution/particles.json"
const TEXTURE_DIR: String = "res://addons/tessera_pokebw2/art/evolution/"
## `sParticleEvents`: (frame, emitter).
const EVENTS: Array[Vector2i] = [Vector2i(0, 1), Vector2i(0, 0), Vector2i(0, 2), Vector2i(0, 3), Vector2i(0, 4),
	Vector2i(500, 5), Vector2i(500, 6), Vector2i(755, 7), Vector2i(783, 8)]
const FX: float = 4096.0
const CAMERA_Z: float = 13.0
const FOV_TAN: float = 0.36397023


class Emitter:
	extends RefCounted
	var data: Dictionary = {}
	var age: int = 0
	var carry: float = 0.0


class Spark:
	extends RefCounted
	var data: Dictionary = {}
	var pos: Vector3 = Vector3.ZERO
	var velocity: Vector3 = Vector3.ZERO
	var age: int = 0
	var life: int = 1
	var scale: float = 1.0
	var spin: float = 0.0
	var texture: Texture2D = null


var emitters_data: Array = []
## Per texture name, how it repeats: "st", "s", "t" or "none" (the file's `textures[].flip`).
var texture_flips: Dictionary[String, String] = {}
var textures: Dictionary[String, Texture2D] = {}
var emitters: Array[Emitter] = []
var sparks: Array[Spark] = []
var frame: int = 0
var running: bool = false
var _next_event: int = 0
var _stop_in: int = -1
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(seed_value: int = 0) -> void:
	_rng.seed = seed_value
	if FileAccess.file_exists(FILE):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		if parsed is Dictionary:
			emitters_data = (parsed as Dictionary).get("emitters", [])
			for entry: Variant in (parsed as Dictionary).get("textures", []):
				if entry is Dictionary:
					texture_flips[str((entry as Dictionary).get("name", ""))] = str((entry as Dictionary).get("flip", "none"))


func start() -> void:
	running = true
	frame = 0
	_next_event = 0


## Removes every emitter after `frames` (`EvolutionDemoParticle_Stop` / `SetStopTimer`).
func stop_in(frames: int) -> void:
	_stop_in = frames


func step() -> void:
	if running:
		while _next_event < EVENTS.size() and EVENTS[_next_event].x == frame:
			var index: int = EVENTS[_next_event].y
			if index < emitters_data.size():
				var emitter: Emitter = Emitter.new()
				emitter.data = emitters_data[index]
				emitters.append(emitter)
			_next_event += 1
		frame += 1
	if _stop_in >= 0:
		if _stop_in == 0:
			emitters.clear()
		_stop_in -= 1
	for emitter: Emitter in emitters.duplicate():
		_run_emitter(emitter)
	for spark: Spark in sparks.duplicate():
		_run_spark(spark)


func _run_emitter(emitter: Emitter) -> void:
	var data: Dictionary = emitter.data
	var delay: int = int(data.get("startDelay", 0))
	var life: int = int(data.get("emitterLifeTime", 1))
	emitter.age += 1
	if emitter.age <= delay:
		return
	var active: int = emitter.age - delay - 1
	if active >= life:
		emitters.erase(emitter)
		return
	var interval: int = maxi(1, int(data.get("emissionInterval", 1)))
	if active % interval != 0:
		return
	emitter.carry += float(data.get("emissionCount", FX)) / FX
	while emitter.carry >= 1.0:
		emitter.carry -= 1.0
		_emit(data)


func _emit(data: Dictionary) -> void:
	var radius: float = float(data.get("radius", 0)) / FX
	var length: float = float(data.get("length", 0)) / FX
	var axis: Vector3 = _vec(data.get("axis", {}), Vector3.UP).normalized()
	var base: Vector3 = _vec(data.get("emitterBasePos", {}), Vector3.ZERO)
	var plane_axis: String = str(data.get("emissionAxis", "z"))
	var around: float = _rng.randf() * TAU
	var ring: Vector3 = _ring(plane_axis, around)
	var pos: Vector3 = Vector3.ZERO
	var outward: Vector3 = Vector3.ZERO
	match str(data.get("emissionType", "point")):
		"circle_border", "circle_border_even":
			pos = ring * radius
			outward = ring
		"circle", "circle_even":
			pos = ring * radius * _rng.randf()
			outward = ring
		"sphere_surface":
			outward = Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)).normalized()
			pos = outward * radius
		"sphere":
			outward = Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)).normalized()
			pos = outward * radius * _rng.randf()
		"cylinder_surface":
			pos = ring * radius + _axis_of(plane_axis) * length * _rng.randf_range(-1.0, 1.0)
			outward = ring
		"cylinder":
			pos = ring * radius * _rng.randf() + _axis_of(plane_axis) * length * _rng.randf_range(-1.0, 1.0)
			outward = ring
		_:
			outward = Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)).normalized()
	var speed_variance: float = float(data.get("velocityVariance", 0)) / 255.0
	var speed: float = 1.0 - _rng.randf() * speed_variance
	var spark: Spark = Spark.new()
	spark.data = data
	spark.pos = base + pos
	spark.velocity = (outward * float(data.get("initVelPositionAmplifier", 0)) / FX + axis * float(data.get("initVelAxisAmplifier", 0)) / FX) * speed
	var life: int = int(data.get("particleLifeTime", 1))
	var life_variance: float = float(data.get("lifeTimeVariance", 0)) / 255.0
	spark.life = maxi(1, int(life * (1.0 - _rng.randf() * life_variance)))
	spark.scale = float(data.get("baseScale", FX)) / FX * (1.0 - _rng.randf() * float(data.get("scaleVariance", 0)) / 255.0)
	if bool(data.get("hasRotation", false)):
		spark.spin = _rng.randf() * TAU
	spark.texture = _texture(str(data.get("texture", "")))
	sparks.append(spark)


func _run_spark(spark: Spark) -> void:
	spark.age += 1
	if spark.age >= spark.life:
		sparks.erase(spark)
		return
	var data: Dictionary = spark.data
	var air: float = (float(data.get("airResistance", 128)) + 384.0) / 512.0
	spark.velocity *= air
	spark.pos += spark.velocity
	var spin: Variant = data.get("spinBehavior")
	if spin is Dictionary:
		var turn: float = TAU * float(int((spin as Dictionary).get("angle", 0)) - 65536) / 65536.0
		spark.pos = spark.pos.rotated(Vector3.UP, turn)


## Draws the sparks on `canvas` over a 256x192 stage at `origin`, `zoom` pixels per stage pixel.
func draw(canvas: CanvasItem, origin: Vector2, zoom: float) -> void:
	var ordered: Array[Spark] = sparks.duplicate()
	ordered.sort_custom(func(a: Spark, b: Spark) -> bool: return a.pos.z < b.pos.z)
	for spark: Spark in ordered:
		if spark.texture == null:
			continue
		var depth: float = CAMERA_Z - spark.pos.z
		if depth <= 0.5:
			continue
		var per_unit: float = 96.0 / (FOV_TAN * depth)
		var t: float = float(spark.age) / spark.life
		var data: Dictionary = spark.data
		var scale: float = spark.scale * _curve(data.get("scaleAnim"), t, FX, 1.0)
		var alpha: float = float(data.get("baseAlpha", 31)) / 31.0 * _curve(data.get("alphaAnim"), t, 31.0, 1.0)
		var color: Color = _color(data, t)
		color.a = clampf(alpha, 0.0, 1.0)
		var aspect: float = float(data.get("aspectRatio", FX)) / FX
		var side: float = scale * per_unit * zoom
		var centre: Vector2 = origin + Vector2(128.0 + spark.pos.x * per_unit, 96.0 - spark.pos.y * per_unit) * zoom
		var box: Vector2 = Vector2(side * aspect, side) * 2.0
		var rotation: float = spark.spin
		if str(data.get("drawType", "")) == "directional_billboard" and spark.velocity.length() > 0.0001:
			rotation = Vector2(spark.velocity.x, -spark.velocity.y).angle() + PI / 2.0
		canvas.draw_set_transform(centre, rotation, Vector2.ONE)
		canvas.draw_texture_rect(spark.texture, Rect2(-box / 2.0, box), false, color)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _texture(name: String) -> Texture2D:
	if textures.has(name):
		return textures[name]
	var path: String = TEXTURE_DIR + "particle_" + name.right(2) + ".png"
	var loaded: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	if loaded != null:
		loaded = _mirrored(loaded, texture_flips.get(name, "none"))
	textures[name] = loaded
	return loaded


## The texture as the DS draws it on a particle: a flipped repeat (`flip` "s", "t" or "st") shows the
## image and its mirror side by side, so a quarter of a glow becomes the whole glow.
static func _mirrored(texture: Texture2D, flip: String) -> Texture2D:
	if flip != "s" and flip != "t" and flip != "st":
		return texture
	var image: Image = texture.get_image()
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	var w: int = image.get_width()
	var h: int = image.get_height()
	var across: int = 2 if flip.contains("s") else 1
	var down: int = 2 if flip.contains("t") else 1
	var out: Image = Image.create_empty(w * across, h * down, false, Image.FORMAT_RGBA8)
	for y: int in down:
		for x: int in across:
			var part: Image = image.duplicate() as Image
			if x == 1:
				part.flip_x()
			if y == 1:
				part.flip_y()
			out.blit_rect(part, Rect2i(0, 0, w, h), Vector2i(x * w, y * h))
	return ImageTexture.create_from_image(out)


## An SPL in-peak-out curve: `start` to `mid` until `in`/255 of the life, `mid` until `out`/255,
## then to `end`; values over `unit`.
static func _curve(anim: Variant, t: float, unit: float, fallback: float) -> float:
	if not anim is Dictionary:
		return fallback
	var curve: Dictionary = anim
	var start: float = float(curve.get("start", unit)) / unit
	var mid: float = float(curve.get("mid", unit)) / unit
	var end: float = float(curve.get("end", unit)) / unit
	var in_at: float = float(curve.get("in", 0)) / 255.0
	var out_at: float = float(curve.get("out", 255)) / 255.0
	if t < in_at:
		return lerpf(start, mid, t / maxf(in_at, 0.001))
	if t < out_at:
		return mid
	return lerpf(mid, end, (t - out_at) / maxf(1.0 - out_at, 0.001))


static func _color(data: Dictionary, t: float) -> Color:
	var base: Color = _rgb(data.get("color", {}))
	var anim: Variant = data.get("colorAnim")
	if not anim is Dictionary:
		return base
	var curve: Dictionary = anim
	var start: Color = _rgb(curve.get("start", {}))
	var end: Color = _rgb(curve.get("end", {}))
	var in_at: float = float(curve.get("in", 0)) / 255.0
	var peak: float = float(curve.get("peak", 128)) / 255.0
	var out_at: float = float(curve.get("out", 255)) / 255.0
	if t < in_at:
		return start
	if t < peak:
		return start.lerp(base, (t - in_at) / maxf(peak - in_at, 0.001)) if bool(curve.get("interpolate", true)) else base
	if t < out_at:
		return base.lerp(end, (t - peak) / maxf(out_at - peak, 0.001)) if bool(curve.get("interpolate", true)) else base
	return end


static func _rgb(value: Variant) -> Color:
	if not value is Dictionary:
		return Color.WHITE
	var c: Dictionary = value
	return Color(float(c.get("red", 31)) / 31.0, float(c.get("green", 31)) / 31.0, float(c.get("blue", 31)) / 31.0)


static func _vec(value: Variant, fallback: Vector3) -> Vector3:
	if not value is Dictionary:
		return fallback
	var v: Dictionary = value
	return Vector3(float(v.get("x", 0)), float(v.get("y", 0)), float(v.get("z", 0))) / FX


static func _axis_of(plane_axis: String) -> Vector3:
	match plane_axis:
		"x":
			return Vector3.RIGHT
		"y":
			return Vector3.UP
	return Vector3.BACK


## A point on the unit circle around `plane_axis`.
static func _ring(plane_axis: String, around: float) -> Vector3:
	match plane_axis:
		"x":
			return Vector3(0.0, cos(around), sin(around))
		"y":
			return Vector3(cos(around), 0.0, sin(around))
	return Vector3(cos(around), sin(around), 0.0)
