class_name TLoadingScreen
extends TGameScreen
## The screen `loading` (`TGameLoading.run`): it fades in over what was shown (the title menu),
## starts the late boot scripts (`TGameBoot.load_late`) and stays while they compile, the screens'
## scenes are warmed (`warm_budget_msec` of each frame) and the loading tasks run. Then `content`
## (the text and the icon) fades out, a black cover above everything takes its place, the `then`
## it was opened with runs under it (Continue changes to the saved map, New Game opens the game's
## start; both close every screen, this one too) and the cover fades out over the game: the map
## fades in. The cover is the one a warp uses (`TMapTravel`: a black `ColorRect` on a layer above
## the screens). What the screen shows is in the scene (a module's, such as the Pokémon module's
## wait icon); it takes no input.

## The layer of the cover, above the screens and under `TMapTravel`'s own.
const COVER_LAYER: int = 99
const COVER_NAME: StringName = &"TesseraLoadingCover"

## The nodes that fade out when loading is done (the text, the icon). The background stays.
@export var content: CanvasItem
## Seconds the screen takes to appear. 0 shows it at once.
@export var fade_in_seconds: float = 16.0 / 60.0
## Seconds `content` takes to fade out when loading is done.
@export var fade_out_seconds: float = 16.0 / 60.0
## Seconds the black cover takes to fade out over the game that starts.
@export var reveal_seconds: float = 16.0 / 60.0
## Frames the cover stays black after `then`, for the scene it changes to to start.
@export var reveal_wait_frames: int = 2
## Milliseconds of each frame spent loading the scenes of screens still being warmed.
@export var warm_budget_msec: int = 8


func _opened() -> void:
	if fade_in_seconds > 0.0:
		modulate.a = 0.0
	_load.call_deferred()


func _action(_action_name: StringName) -> bool:
	return true


func _load() -> void:
	var tree: SceneTree = get_tree()
	TGameBoot.load_late()
	if fade_in_seconds > 0.0:
		var appear: Tween = create_tween()
		appear.tween_property(self, "modulate:a", 1.0, fade_in_seconds)
		await appear.finished
	else:
		await tree.process_frame
	while not TGameBoot.is_complete():
		await tree.process_frame
	while TGameScreens.is_warming():
		TGameScreens.warm_for(warm_budget_msec)
		await tree.process_frame
	while TGameLoading.run_next_task():
		await tree.process_frame
	if content != null and fade_out_seconds > 0.0:
		var leave: Tween = create_tween()
		leave.tween_property(content, "modulate:a", 0.0, fade_out_seconds)
		await leave.finished
	var cover: CanvasLayer = _make_cover(tree)
	var then: Callable = args.get("then", Callable()) as Callable
	if then.is_valid():
		then.call()
	if is_instance_valid(self) and is_inside_tree() and not is_queued_for_deletion():
		close()
	_reveal(tree, cover, reveal_seconds, reveal_wait_frames)


## Whether the cover is still over the game (it is fading out).
static func is_covering(tree: SceneTree) -> bool:
	return tree.root.has_node(NodePath(COVER_NAME))


func _make_cover(tree: SceneTree) -> CanvasLayer:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = COVER_NAME
	layer.layer = COVER_LAYER
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	var shade: ColorRect = ColorRect.new()
	shade.name = "Shade"
	shade.color = Color.BLACK
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(shade)
	tree.root.add_child(layer)
	return layer


static func _reveal(tree: SceneTree, cover: CanvasLayer, seconds: float, wait_frames: int) -> void:
	for i: int in wait_frames:
		await tree.process_frame
	if not is_instance_valid(cover):
		return
	if seconds > 0.0:
		var fade: Tween = cover.create_tween()
		fade.tween_property(cover.get_node("Shade"), "color:a", 0.0, seconds)
		await fade.finished
	if is_instance_valid(cover):
		cover.queue_free()
