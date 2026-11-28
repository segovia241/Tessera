class_name TTouchControls
extends RefCounted
## The game's one on-screen controller (a `TesseraTouchPad`), kept for the whole run: the global scene
## touch_controls.tscn (`TesseraTouchLayer`), a layer above the screens and the travel fade that draws
## in the screen's own pixels, so it never moves or changes size. New projects have it as the autoload
## `TesseraTouchControls`; in older ones the first map or screen adds it.
## Being one for the whole game, a finger held on it keeps the player walking from map to map and it
## is there on every screen (menus, battles, messages). Maps start it (`TesseraMap`); a pad placed in
## a map scene (older projects) hands over to it. On a touch screen it is always shown; elsewhere only
## with `tessera/input/touch/show_without_touchscreen`.

const LAYER: int = 110
const LAYER_NAME: StringName = &"TesseraTouchControls"
const PAD_NAME: StringName = &"TouchPad"
const FORCE_SETTING: String = "tessera/input/touch/show_without_touchscreen"
const SCENE: String = "res://addons/tessera_runtime/input/touch_controls.tscn"


## Whether the game shows an on-screen controller here.
static func wanted() -> bool:
	return DisplayServer.is_touchscreen_available() or bool(ProjectSettings.get_setting(FORCE_SETTING, false))


## The game's pad, made on first use under the root of `tree`; null where none is wanted.
static func ensure(tree: SceneTree) -> TesseraTouchPad:
	if tree == null or tree.root == null or not wanted():
		return null
	var existing: TesseraTouchPad = pad(tree)
	if existing != null:
		return existing
	var layer: TesseraTouchLayer = (load(SCENE) as PackedScene).instantiate() as TesseraTouchLayer
	layer.name = LAYER_NAME
	var made: TesseraTouchPad = layer.get_node(NodePath(String(PAD_NAME))) as TesseraTouchPad
	made.global = true
	tree.root.add_child.call_deferred(layer)
	return made


## The game's pad, or null when it has not been made.
static func pad(tree: SceneTree) -> TesseraTouchPad:
	if tree == null or tree.root == null:
		return null
	var layer: CanvasLayer = tree.root.get_node_or_null(NodePath(String(LAYER_NAME))) as CanvasLayer
	if layer == null or not layer.visible:
		return null
	return layer.get_node_or_null(NodePath(String(PAD_NAME))) as TesseraTouchPad
