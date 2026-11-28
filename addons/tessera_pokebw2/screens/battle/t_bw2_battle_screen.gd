class_name TBw2BattleScreen
extends TGameScreen
## The battle as a game screen (id `battle`): `battle_scene.tscn` in its own 640x360 viewport, so
## the battle's HUD layer stays under the screens opened over it (the bag, the party, messages),
## and `fade` over everything. Opened by itself it shows the battle scene's sample; a wild battle
## (`TBw2WildBattle`) opens it and drives it. The battle scene takes its own input, so the screen
## lets every game action through and Cancel does not close it.

@export var battle_scene: TBattleScene
@export var fade: ColorRect
@export var fade_time: float = 0.3
## The battle backgrounds (Pokémon Essentials' battlebacks, tools/pokebw2/import_battlebacks.py):
## `<set>_bg.png` drawn by `sky`, `<set>_base0.png` and `<set>_base1.png` by each layout's
## `NearPlatform` and `FarPlatform`. `ground` is the old plain floor, hidden.
const BATTLEBACK_DIR: String = "res://addons/tessera_pokebw2/battle/scene/art/battlebacks/"

@export var sky: Sprite2D
@export var ground: CanvasItem

var environment: String = ""
## The background set and the platform set shown (`battleback`).
var backdrop_set: String = ""
var base_set: String = ""


func _opened() -> void:
	set_environment(String(args.get("environment", "")), String(args.get("terrain", "")), String(args.get("period", "")))


func _action(_action_name: StringName) -> bool:
	return false


## Shows the background and platforms of an environment id (the map's battle background or
## `ground`, `cave`, `indoor`), the encounter's terrain (`grass`, `dark_grass`, `water`, `cave`) and
## the day period (`eve`, `night` or empty), as `battleback` picks them.
func set_environment(id: String, terrain: String = "", period: String = "") -> void:
	environment = id
	var picked: PackedStringArray = battleback(id, terrain, period)
	backdrop_set = picked[0]
	base_set = picked[1]
	var background: Texture2D = _texture(backdrop_set, "bg")
	if sky != null and background != null:
		sky.texture = background
	if battle_scene == null:
		return
	var near: Texture2D = _texture(base_set, "base0")
	var far: Texture2D = _texture(base_set, "base1")
	for layout: TBattleLayout in battle_scene.layouts:
		var near_platform: Sprite2D = layout.get_node_or_null(^"NearPlatform") as Sprite2D
		var far_platform: Sprite2D = layout.get_node_or_null(^"FarPlatform") as Sprite2D
		if near_platform != null and near != null:
			near_platform.texture = near
		if far_platform != null and far != null:
			far_platform.texture = far


## The background set and the platform set for an environment, a terrain and a day period, as
## Essentials picks them: routes show `field` with `grass` platforms, dark grass `forest`, water and
## caves their own, a map's own battle background its set when there is one; `_eve` and `_night`
## versions when they exist.
static func battleback(id: String, terrain: String, period: String) -> PackedStringArray:
	var backdrop: String = "field"
	var bases: String = "grass"
	match id:
		"cave":
			backdrop = "cave1"
			bases = "cave1"
		"indoor":
			backdrop = "indoor1"
			bases = "indoor1"
		"", "ground", "auto", "grass":
			pass
		_:
			if _has(id, "bg"):
				backdrop = id
			if _has(id, "base0"):
				bases = id
	match terrain:
		"water":
			backdrop = "water" if backdrop == "field" else backdrop
			bases = "cave1_water" if backdrop.begins_with("cave") else "water"
		"dark_grass":
			backdrop = "forest" if backdrop == "field" else backdrop
		"cave":
			if backdrop == "field":
				backdrop = "cave1"
				bases = "cave1"
	if not period.is_empty():
		if _has(backdrop + "_" + period, "bg"):
			backdrop += "_" + period
		if _has(bases + "_" + period, "base0"):
			bases += "_" + period
	return PackedStringArray([backdrop, bases])


static func _has(battleback_set: String, part: String) -> bool:
	return ResourceLoader.exists(BATTLEBACK_DIR + "%s_%s.png" % [battleback_set, part])


static func _texture(battleback_set: String, part: String) -> Texture2D:
	return load(BATTLEBACK_DIR + "%s_%s.png" % [battleback_set, part]) as Texture2D if _has(battleback_set, part) else null


## Fades to `alpha` of black (1 covers the battle, 0 shows it). Instant with `seconds` 0.
func fade_to(alpha: float, seconds: float = -1.0) -> void:
	if fade == null:
		return
	var duration: float = fade_time if seconds < 0.0 else seconds
	if duration <= 0.0 or not is_inside_tree():
		fade.color.a = alpha
		return
	var tween: Tween = create_tween()
	tween.tween_property(fade, "color:a", alpha, duration)
	await tween.finished
