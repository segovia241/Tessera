class_name TDebugHotkey
extends Node
## Listens for `TDebugMenu.hotkey` anywhere in the running game and opens or closes the debug menu.
## `TDebugMenu.install()` adds one under the root.


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or key.keycode != TDebugMenu.hotkey:
		return
	if not TDebugMenu.available():
		return
	TDebugMenu.toggle(get_tree())
	var viewport: Viewport = get_viewport()
	if viewport != null:
		viewport.set_input_as_handled()
