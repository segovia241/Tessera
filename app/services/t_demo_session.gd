class_name TDemoSession
extends CanvasLayer
## Plays a module demo inside Tessera itself: the app scene is swapped for the demo's map, and this
## layer, a child of the root, stays on top through every map change with a button to leave. Leaving
## (the button, or back on Android) returns to `return_scene`, which rebuilds the app. While it runs,
## 2D maps are drawn at a game's resolution (`game_size`, the size of a new project by default) with
## unfiltered textures, as they would be in the game, not at the app's. The debug menu (F6, and
## the entry of the in-game menu) is available while a demo runs, in any build.

signal left

const LAYER: int = 90
const MAIN_SCENE: String = "res://app/main.tscn"

static var active: TDemoSession

var return_scene: String = MAIN_SCENE
var exit_button: Button

var _scene: String = ""
var _quit_on_back: bool = false


static func start(tree: SceneTree, scene: String, p_return_scene: String = MAIN_SCENE,
		game_size: Vector2i = TProjectService.DEFAULT_SIZE) -> TDemoSession:
	if active != null or not ResourceLoader.exists(scene):
		return null
	TMapTravel.cancel()
	TesseraWorldView.game_override = {"size": game_size, "texture_filter": Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST}
	ProjectSettings.set_setting(TDebugMenu.SETTING, true)
	TDebugMenu.install(tree)
	active = TDemoSession.new()
	active._scene = scene
	active.return_scene = p_return_scene
	tree.root.add_child(active)
	return active


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	var bar: MarginContainer = TUi.margin(TTokens.SPACE_S)
	bar.set_anchors_preset(Control.PRESET_TOP_LEFT)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)
	exit_button = TUi.button("APP_DEMOS_LEAVE", TTokens.SECONDARY_BUTTON, &"close")
	exit_button.pressed.connect(leave)
	bar.add_child(exit_button)
	_quit_on_back = get_tree().quit_on_go_back
	get_tree().quit_on_go_back = false
	get_tree().change_scene_to_file(_scene)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and active == self:
		leave()


func leave() -> void:
	if active != self:
		return
	active = null
	TMapTravel.cancel()
	TesseraWorldView.game_override = {}
	TDebugMenu.close()
	ProjectSettings.set_setting(TDebugMenu.SETTING, null)
	get_tree().quit_on_go_back = _quit_on_back
	get_tree().change_scene_to_file(return_scene)
	left.emit()
	queue_free()
