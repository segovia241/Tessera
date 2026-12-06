class_name TScreenEffects
extends RefCounted
## Which screen effects are on (`TesseraScreenEffects` draws them): a setting each, kept with the
## player's options file but not shown on the options screen. They are switched from the debug
## menu's Effects section (`DEBUG_SECTION`): `ENABLED` is the master switch, which gives back the
## game as its art was drawn, and the others choose which effects it brings. All on by default (the
## owner's choice, 2026-11-30).

const ENABLED: StringName = &"effects/enabled"
const CLOUDS: StringName = &"effects/clouds"
const COLOUR: StringName = &"effects/colour"
const BLOOM: StringName = &"effects/bloom"
const VIGNETTE: StringName = &"effects/vignette"
const DAY_TIME: StringName = &"effects/day_time"
const WEATHER: StringName = &"effects/weather"
const SCENE: String = "res://addons/tessera_runtime/effects/screen_effects.tscn"
## Project setting naming the effects scene a game uses instead of `SCENE` (a scene that inherits it
## with its own values, like a darker night); empty or missing uses `SCENE`.
const SCENE_SETTING: String = "tessera/effects/scene"
const DEBUG_SECTION: String = "DEBUG_SECTION_EFFECTS"
## The settings and the title of each one's debug entry, in the menu's order.
const TITLES: Dictionary[StringName, String] = {
	ENABLED: "EFFECTS_ENABLED",
	CLOUDS: "EFFECTS_CLOUDS",
	COLOUR: "EFFECTS_COLOUR",
	BLOOM: "EFFECTS_BLOOM",
	VIGNETTE: "EFFECTS_VIGNETTE",
	DAY_TIME: "EFFECTS_DAY_TIME",
	WEATHER: "EFFECTS_WEATHER",
}
const DEBUG_ORDER: int = 80

static var _node: TesseraScreenEffects = null


## Defines the settings, adds their entries to the debug menu and puts the effects layer on the
## root.
static func register() -> void:
	var order: int = DEBUG_ORDER
	for key: StringName in TITLES:
		TSettings.define(key, true, _changed)
		var entry: TDebugMenu.Entry = TDebugMenu.register(StringName("effects_" + String(key).get_file()), TITLES[key], DEBUG_SECTION, toggle.bind(key), order)
		entry.status = status.bind(key)
		order += 1
	TSettings.define(TDayTime.HOUR, TDayTime.REAL, _changed)
	var hour: TDebugMenu.Entry = TDebugMenu.register(&"effects_hour", "EFFECTS_HOUR", DEBUG_SECTION, TDayTime.cycle, order)
	hour.status = TDayTime.status
	install()


static func is_on(key: StringName) -> bool:
	return TSettings.is_defined(key) and bool(TSettings.value(key))


## Whether the screen effects draw harsh sun themselves (their sunlight: `TesseraScreenEffects`),
## so the weather's own picture of it (`TWeatherView`'s yellow tint) stays out.
static func draws_sun() -> bool:
	return is_on(ENABLED) and is_on(WEATHER)


## A debug entry's action: switches the setting and keeps it.
static func toggle(key: StringName) -> String:
	TSettings.set_value(key, not is_on(key))
	return ""


static func status(key: StringName) -> String:
	return TDebugBuiltin.on_off(is_on(key))


## Adds the effects layer to the root once.
static func install() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null or (_node != null and is_instance_valid(_node)):
		return
	var scene: PackedScene = load(scene_path()) as PackedScene
	_node = scene.instantiate() as TesseraScreenEffects if scene != null else null
	if _node != null:
		tree.root.add_child.call_deferred(_node)


## The effects scene of this game: `SCENE_SETTING`'s when it names a scene that exists, else `SCENE`.
static func scene_path() -> String:
	var chosen: String = str(ProjectSettings.get_setting(SCENE_SETTING, ""))
	if chosen.is_empty() or not ResourceLoader.exists(chosen):
		return SCENE
	return chosen


## The layer on the root, or null.
static func node() -> TesseraScreenEffects:
	return _node if _node != null and is_instance_valid(_node) else null


static func _changed(_value: Variant) -> void:
	var layer: TesseraScreenEffects = node()
	if layer != null and layer.is_inside_tree():
		layer.refresh()
