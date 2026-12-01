class_name TWindowKeys
extends Node
## F11 in a game on the desktop: switches the Fullscreen option (`TSettings.DISPLAY_FULLSCREEN`),
## saved like the options screen does. Added once to the root by `TSettings.ensure_builtin`; it does
## nothing where the window is not the game's (`TSettings.controls_window`, off in the Tessera app,
## which has its own F11).

const NODE_NAME: StringName = &"TesseraWindowKeys"


## Adds the node to the root of the running tree, once.
static func install() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null or not TSettings.has_window() or DisplayServer.get_name() == "headless":
		return
	if tree.root.has_node(NodePath(String(NODE_NAME))):
		return
	var keys: TWindowKeys = TWindowKeys.new()
	keys.name = NODE_NAME
	tree.root.add_child.call_deferred(keys)


func _input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or key.keycode != KEY_F11 or not TSettings.controls_window:
		return
	TSettings.set_value(TSettings.DISPLAY_FULLSCREEN, not bool(TSettings.value(TSettings.DISPLAY_FULLSCREEN, false)))
	get_viewport().set_input_as_handled()
