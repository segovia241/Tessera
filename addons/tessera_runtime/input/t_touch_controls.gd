class_name TTouchControls
extends RefCounted
## The game's one on-screen controller (a `TesseraTouchPad`), kept by the runtime for the whole run:
## a `CanvasLayer` above the screens and the travel fade, with the pad anchored to the full window.
## Being one for the whole game, a finger held on it keeps the player walking from map to map and it
## is there on every screen (menus, battles, messages). Maps start it (`TesseraMap`); a pad placed in
## a map scene (older projects) hands over to it. On a touch screen it is always shown; elsewhere only
## with `tessera/input/touch/show_without_touchscreen`.

const LAYER: int = 110
const LAYER_NAME: StringName = &"TesseraTouchControls"
const PAD_NAME: StringName = &"TouchPad"
const FORCE_SETTING: String = "tessera/input/touch/show_without_touchscreen"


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
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = LAYER_NAME
	layer.layer = LAYER
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	var made: TesseraTouchPad = TesseraTouchPad.new()
	made.name = PAD_NAME
	made.global = true
	made.show_without_touchscreen = true
	made.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(made)
	tree.root.add_child.call_deferred(layer)
	return made


## The game's pad, or null when it has not been made.
static func pad(tree: SceneTree) -> TesseraTouchPad:
	if tree == null or tree.root == null:
		return null
	var layer: Node = tree.root.get_node_or_null(NodePath(String(LAYER_NAME)))
	return layer.get_node_or_null(NodePath(String(PAD_NAME))) as TesseraTouchPad if layer != null else null
