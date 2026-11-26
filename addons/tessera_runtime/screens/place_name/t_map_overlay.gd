class_name TMapOverlay
extends RefCounted
## Layers drawn over the map that are not game screens: the place name banner, field effects (a
## module's field move cut-in), the season banner.
## Each is a `CanvasLayer` under the root with a see-through [TesseraScreenHost], so its content is
## designed at the base resolution (640x360) and scaled like every screen, and nothing in it takes
## input: the player keeps walking while a banner shows (a screen would lock the players).
## The layers outlive map scenes, so a banner keeps animating across a walk into a connected map.

const NAME_PREFIX: String = "TesseraOverlay"
const PLACE_NAME_LAYER: int = 50
const FIELD_EFFECT_LAYER: int = 55
const SEASON_LAYER: int = 110


## The viewport of the overlay at `layer`, created on first use.
static func viewport(tree: SceneTree, layer: int) -> SubViewport:
	return host(tree, layer).viewport


static func host(tree: SceneTree, layer: int) -> TesseraScreenHost:
	var layer_name: String = NAME_PREFIX + str(layer)
	var canvas: CanvasLayer = tree.root.get_node_or_null(layer_name) as CanvasLayer
	if canvas == null:
		canvas = CanvasLayer.new()
		canvas.name = layer_name
		canvas.layer = layer
		canvas.process_mode = Node.PROCESS_MODE_ALWAYS
		var screen_host: TesseraScreenHost = TesseraScreenHost.new()
		screen_host.name = &"Host"
		screen_host.base_size = TesseraScreenHost.project_size()
		screen_host.see_through = true
		screen_host.container.mouse_filter = Control.MOUSE_FILTER_IGNORE
		screen_host.viewport.gui_disable_input = true
		canvas.add_child(screen_host)
		tree.root.add_child(canvas)
	return canvas.get_node(^"Host") as TesseraScreenHost


## Removes every overlay layer (tests, leaving a game).
static func clear(tree: SceneTree) -> void:
	for child: Node in tree.root.get_children():
		if child is CanvasLayer and String(child.name).begins_with(NAME_PREFIX):
			child.queue_free()
