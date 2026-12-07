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
## A platform is a picture of any size drawn centred on its node. A set made for other places than
## the scene's (B2W2's own platforms, `bw2_grass`) says where each centre goes, in the stage's
## pixels, in `<set>_bases.json`: `{"near": [x, y], "far": [x, y]}`; without the file the scene's
## places are kept. A new set is two pictures and, if it needs it, that file.
const BATTLEBACK_DIR: String = "res://addons/tessera_pokebw2/battle/scene/art/battlebacks/"

@export var sky: Sprite2D
## The background as a scene of its own (`TBattleBackdrop`: `backdrops/solid_color.tscn`,
## `backdrops/image.tscn` or one made for the game), shown instead of the set's picture. A set can
## bring its own as `<set>_bg.tscn` beside its pictures, which comes before this one.
@export var backdrop_scene: PackedScene
@export var ground: CanvasItem

var environment: String = ""
## The background set and the platform set shown (`battleback`).
var backdrop_set: String = ""
var base_set: String = ""
var _backdrop: Node2D = null


func _init() -> void:
	menu_base = true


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
	var set_scene: String = BATTLEBACK_DIR + backdrop_set + "_bg.tscn"
	show_backdrop(load(set_scene) as PackedScene if ResourceLoader.exists(set_scene) else backdrop_scene)
	if battle_scene == null:
		return
	var near: Texture2D = _texture(base_set, "base0")
	var far: Texture2D = _texture(base_set, "base1")
	for layout: TBattleLayout in battle_scene.layouts:
		var near_platform: Sprite2D = layout.get_node_or_null(^"NearPlatform") as Sprite2D
		var far_platform: Sprite2D = layout.get_node_or_null(^"FarPlatform") as Sprite2D
		var places: Dictionary = _base_places(base_set)
		if near_platform != null and near != null:
			near_platform.texture = near
			_place_platform(near_platform, places.get("near"))
		if far_platform != null and far != null:
			far_platform.texture = far
			_place_platform(far_platform, places.get("far"))


## Shows `scene` as the battle's background, in the stage where the set's picture is (which is
## hidden), or goes back to that picture with null.
func show_backdrop(scene: PackedScene) -> void:
	if _backdrop != null and is_instance_valid(_backdrop):
		_backdrop.queue_free()
	_backdrop = null
	if sky == null:
		return
	sky.visible = scene == null
	if scene == null:
		return
	_backdrop = scene.instantiate() as Node2D
	if _backdrop == null:
		sky.visible = true
		return
	sky.add_sibling(_backdrop)


## The background scene on show, or null while the set's picture is.
func backdrop_node() -> Node2D:
	return _backdrop


## Puts a platform on its set's place, or back on the scene's when the set gives none.
func _place_platform(platform: Sprite2D, place: Variant) -> void:
	if not platform.has_meta(&"scene_position"):
		platform.set_meta(&"scene_position", platform.position)
	var at: Array = place as Array if place is Array else []
	platform.position = Vector2(float(at[0]), float(at[1])) if at.size() == 2 else platform.get_meta(&"scene_position") as Vector2


## Where a platform set puts its two platforms (`<set>_bases.json`), empty when it has no file.
static func _base_places(battleback_set: String) -> Dictionary:
	var path: String = BATTLEBACK_DIR + battleback_set + "_bases.json"
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed as Dictionary if parsed is Dictionary else {}


## The background set and the platform set for an environment, a terrain and a day period, as
## Essentials picks them: routes show `field` with `grass` platforms, dark grass `forest`, water and
## caves their own, a map's own battle background its set when there is one; `_eve` and `_night`
## versions when they exist. B2W2's own places, shot in its emulator, come first when they are
## there: `bw2_grass` platforms, `bw2_cave` (Challenger's Cave: field 5, stage 4), `bw2_water` (the
## sea routes surfing: field 8, stage 8) and `bw2_cave_water` (water in a cave: stage 9).
static func battleback(id: String, terrain: String, period: String) -> PackedStringArray:
	var open_field: String = "bw2_grass" if _has_set("bw2_grass") else "field"
	var backdrop: String = open_field
	var bases: String = "bw2_grass" if _has("bw2_grass", "base0") else "grass"
	var cave: String = "bw2_cave" if _has_set("bw2_cave") else "cave1"
	match id:
		"cave":
			backdrop = cave
			bases = cave
		"indoor":
			backdrop = "indoor1"
			bases = "indoor1"
		"", "ground", "auto", "grass":
			pass
		_:
			if _has(id, "bg") or _has_scene(id):
				backdrop = id
			if _has(id, "base0"):
				bases = id
	match terrain:
		"water":
			var water: String = "bw2_water" if _has_set("bw2_water") else "water"
			backdrop = water if backdrop == open_field else backdrop
			if backdrop.begins_with("bw2_cave"):
				bases = "bw2_cave_water" if _has("bw2_cave_water", "base0") else "cave1_water"
			else:
				bases = "cave1_water" if backdrop.begins_with("cave") else water
		"dark_grass":
			backdrop = "forest" if backdrop == open_field else backdrop
		"cave":
			if backdrop == open_field:
				backdrop = cave
				bases = cave
	if not period.is_empty():
		if _has(backdrop + "_" + period, "bg") or _has_scene(backdrop + "_" + period):
			backdrop += "_" + period
		if _has(bases + "_" + period, "base0"):
			bases += "_" + period
	return PackedStringArray([backdrop, bases])


static func _has(battleback_set: String, part: String) -> bool:
	return ResourceLoader.exists(BATTLEBACK_DIR + "%s_%s.png" % [battleback_set, part])


## Whether a set brings its background as a scene (`<set>_bg.tscn`).
static func _has_scene(battleback_set: String) -> bool:
	return ResourceLoader.exists(BATTLEBACK_DIR + battleback_set + "_bg.tscn")


## Whether a set has its background scene and its platforms (B2W2's places).
static func _has_set(battleback_set: String) -> bool:
	return _has_scene(battleback_set) and _has(battleback_set, "base0")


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
