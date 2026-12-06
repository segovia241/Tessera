class_name TWeatherView
extends Node2D
## Draws one weather over the screen (`TWeather`): falling rain and snow, drifting fog, blowing sand
## and ash, rising bubbles, a tint for clouds, overcast skies and harsh sun, and lightning flashes in
## a thunderstorm. It sits in the map, over everything on it (`Z`), and follows the view each frame,
## so it draws in the game's pixels at whatever zoom the map is shown; particles wrap around the
## visible area. Changing the weather fades the old one out and the new one in.

const SETTINGS: Dictionary[int, Dictionary] = {
	TMapProperties.Weather.CLOUDY: {"tint": Color(0.0, 0.0, 0.05, 0.07)},
	TMapProperties.Weather.OVERCAST: {"tint": Color(0.05, 0.05, 0.12, 0.16)},
	TMapProperties.Weather.RAIN: {"tint": Color(0.02, 0.04, 0.12, 0.12), "kind": "rain", "count": 80, "speed": Vector2(-90, 420), "length": 10.0, "color": Color(0.8, 0.86, 1.0, 0.75)},
	TMapProperties.Weather.DOWNPOUR: {"tint": Color(0.02, 0.04, 0.12, 0.22), "kind": "rain", "count": 170, "speed": Vector2(-150, 620), "length": 13.0, "color": Color(0.75, 0.82, 1.0, 0.7)},
	TMapProperties.Weather.THUNDERSTORM: {"tint": Color(0.02, 0.03, 0.1, 0.26), "kind": "rain", "count": 150, "speed": Vector2(-150, 600), "length": 12.0, "color": Color(0.75, 0.82, 1.0, 0.7), "lightning": true},
	TMapProperties.Weather.SNOW: {"tint": Color(0.9, 0.95, 1.0, 0.05), "kind": "flake", "count": 70, "speed": Vector2(-8, 32), "size": 1.4, "sway": 14.0, "color": Color(1, 1, 1, 0.9)},
	TMapProperties.Weather.BLIZZARD: {"tint": Color(0.9, 0.95, 1.0, 0.2), "kind": "flake", "count": 170, "speed": Vector2(-220, 140), "size": 1.6, "sway": 6.0, "color": Color(1, 1, 1, 0.9)},
	TMapProperties.Weather.FOG: {"tint": Color(0.92, 0.95, 1.0, 0.24), "kind": "fog", "count": 10, "speed": Vector2(12, 0), "size": 70.0, "color": Color(1, 1, 1, 0.1)},
	TMapProperties.Weather.SANDSTORM: {"tint": Color(0.78, 0.62, 0.38, 0.24), "kind": "streak", "count": 130, "speed": Vector2(460, 50), "length": 6.0, "color": Color(0.85, 0.7, 0.45, 0.7)},
	TMapProperties.Weather.ASH: {"tint": Color(0.3, 0.28, 0.27, 0.08), "kind": "flake", "count": 55, "speed": Vector2(6, 26), "size": 1.2, "sway": 10.0, "color": Color(0.55, 0.53, 0.52, 0.9)},
	TMapProperties.Weather.HARSH_SUN: {"tint": Color(1.0, 0.82, 0.45, 0.14), "pulse": 0.04},
	TMapProperties.Weather.UNDERWATER_BUBBLES: {"tint": Color(0.1, 0.3, 0.65, 0.16), "kind": "bubble", "count": 26, "speed": Vector2(0, -38), "size": 2.5, "sway": 8.0, "color": Color(0.85, 0.95, 1.0, 0.75)},
}
## Over the map's layers, characters, fliers and balloons.
const Z: int = 50
const FLASH_MIN: float = 3.5
const FLASH_SPREAD: float = 6.0
const FLASH_TIME: float = 0.35

var weather: int = TMapProperties.Weather.NONE
## How strong it shows (0 to 1), for fading.
var strength: float = 0.0
var time: float = 0.0
var particles: Array[Vector3] = []
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _target: int = TMapProperties.Weather.NONE
var _fade: float = 0.0
var _next_flash: float = 0.0
var _flash: float = 0.0


func _init() -> void:
	z_as_relative = false
	z_index = Z
	rng.seed = 0x5EED


## Changes to `value` over `seconds` (0: at once).
## The weather it shows or is fading to (`change_to`'s last value).
func target() -> int:
	return _target


func change_to(value: int, seconds: float) -> void:
	_target = value
	_fade = maxf(0.0, seconds)
	if seconds <= 0.0 or weather == TMapProperties.Weather.NONE or strength <= 0.0:
		_switch(value)
		strength = 1.0 if seconds <= 0.0 else 0.0


func _switch(value: int) -> void:
	weather = value
	particles.clear()
	var setting: Dictionary = SETTINGS.get(weather, {})
	var area: Vector2 = _area()
	for i: int in int(setting.get("count", 0)):
		particles.append(Vector3(rng.randf() * area.x, rng.randf() * area.y, rng.randf() * TAU))
	_next_flash = FLASH_MIN + rng.randf() * FLASH_SPREAD


## The visible area in game pixels.
func _area() -> Vector2:
	if not is_inside_tree():
		return Vector2(640, 360)
	var zoom: float = get_viewport().get_canvas_transform().get_scale().x
	return get_viewport_rect().size / maxf(0.01, zoom)


## Puts the view's corner on the screen's top-left corner, in the map's space.
func _follow_view() -> void:
	global_position = get_viewport().get_canvas_transform().affine_inverse() * Vector2.ZERO


func _process(delta: float) -> void:
	time += delta
	_follow_view()
	var step: float = delta / _fade if _fade > 0.0 else 1.0
	if _target != weather:
		strength = maxf(0.0, strength - step)
		if strength <= 0.0:
			_switch(_target)
	elif strength < 1.0:
		strength = minf(1.0, strength + step)
	var setting: Dictionary = SETTINGS.get(weather, {})
	var speed: Vector2 = setting.get("speed", Vector2.ZERO)
	var area: Vector2 = _area()
	for i: int in particles.size():
		var p: Vector3 = particles[i]
		p.x = fposmod(p.x + speed.x * delta, area.x + 40.0)
		p.y = fposmod(p.y + speed.y * delta, area.y + 40.0)
		particles[i] = p
	if setting.get("lightning", false):
		_next_flash -= delta
		if _next_flash <= 0.0:
			_flash = FLASH_TIME
			_next_flash = FLASH_MIN + rng.randf() * FLASH_SPREAD
	_flash = maxf(0.0, _flash - delta)
	queue_redraw()


func _draw() -> void:
	var setting: Dictionary = SETTINGS.get(weather, {})
	if setting.is_empty() or strength <= 0.0:
		return
	if weather == TMapProperties.Weather.HARSH_SUN and TScreenEffects.draws_sun():
		return
	var area: Vector2 = _area()
	var tint: Color = setting.get("tint", Color.TRANSPARENT)
	if setting.has("pulse"):
		tint.a += sin(time * 2.0) * float(setting["pulse"])
	tint.a *= strength
	if tint.a > 0.0:
		draw_rect(Rect2(Vector2.ZERO, area), tint)
	var color: Color = setting.get("color", Color.WHITE)
	color.a *= strength
	var speed: Vector2 = setting.get("speed", Vector2.ZERO)
	match str(setting.get("kind", "")):
		"rain", "streak":
			var length: float = float(setting.get("length", 8.0))
			var along: Vector2 = speed.normalized() * length
			for p: Vector3 in particles:
				var at: Vector2 = Vector2(p.x, p.y) - Vector2(20, 20)
				draw_line(at, at + along, color, 1.0, false)
		"flake":
			var size: float = float(setting.get("size", 1.5))
			var sway: float = float(setting.get("sway", 0.0))
			for p: Vector3 in particles:
				var at: Vector2 = Vector2(p.x + sin(time * 1.5 + p.z) * sway, p.y) - Vector2(20, 20)
				draw_circle(at, size, color)
		"bubble":
			var radius: float = float(setting.get("size", 2.5))
			var drift: float = float(setting.get("sway", 0.0))
			for p: Vector3 in particles:
				var at: Vector2 = Vector2(p.x + sin(time * 2.0 + p.z) * drift, p.y) - Vector2(20, 20)
				draw_arc(at, radius, 0.0, TAU, 10, color, 1.0)
		"fog":
			var big: float = float(setting.get("size", 60.0))
			for p: Vector3 in particles:
				draw_circle(Vector2(p.x, p.y + sin(time * 0.3 + p.z) * 10.0) - Vector2(20, 20), big, color)
	if _flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, area), Color(1, 1, 1, 0.55 * _flash / FLASH_TIME * strength))
