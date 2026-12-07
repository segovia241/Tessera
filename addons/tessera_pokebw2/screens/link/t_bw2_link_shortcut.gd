class_name TBw2LinkShortcut
extends CanvasLayer
## Opens the connection screen (`TBw2LinkScreen`, screen `link`) from the map in one press: the
## `ACTION` button (L by default, changed in the controls menu) or `button`, a button drawn on the
## field for touch screens. It opens only where the start menu could open (the player standing, no
## screen open) and the map has a `TesseraNetwork`; `button` shows only then.
## A game turns it on by naming its scene in the project setting `SCENE_SETTING`; without it there
## is no shortcut (the start menu's **Connect** entry stays). Black 2 / White 2 have the C-Gear on
## the lower screen, always one touch away.

const ACTION: StringName = &"link_screen"
const SCENE_SETTING: String = "tessera/link/shortcut_scene"

static var _node: TBw2LinkShortcut = null

## Pressed by touch or the mouse, opens the screen. May be left empty (only the button of the pad).
@export var button: BaseButton
## A flag the save must have for the shortcut to work (`FLAG_SYS_LINK_GET`, say); empty: always.
@export var required_flag: StringName = &""
@export var screen_id: StringName = TBw2LinkScreen.SCREEN_ID


## Adds the game's shortcut (`SCENE_SETTING`) to the root once.
static func install() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null or (_node != null and is_instance_valid(_node)):
		return
	var path: String = str(ProjectSettings.get_setting(SCENE_SETTING, ""))
	if path.is_empty() or not ResourceLoader.exists(path):
		return
	var scene: PackedScene = load(path) as PackedScene
	_node = scene.instantiate() as TBw2LinkShortcut if scene != null else null
	if _node != null:
		tree.root.add_child.call_deferred(_node)


## The shortcut on the root, or null.
static func node() -> TBw2LinkShortcut:
	return _node if _node != null and is_instance_valid(_node) else null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if button != null:
		button.pressed.connect(open_screen)
		button.visible = false


func _process(_delta: float) -> void:
	var ready_to_open: bool = can_open()
	if button != null:
		button.visible = ready_to_open
	if ready_to_open and TGameInput.is_just_pressed(ACTION):
		open_screen()


## Whether the screen can open now: a map with a network, its player standing and free, no screen
## open, and the flag when one is asked.
func can_open() -> bool:
	if TGameScreens.any_open() or TGameScreens.just_closed() or not TGameScreens.has(screen_id):
		return false
	if not required_flag.is_empty() and (TSave.state() == null or not TSave.state().flag(required_flag)):
		return false
	var network: TesseraNetwork = TBw2LinkScreen.current_network()
	if network == null or network.map == null:
		return false
	for player: TesseraPlayer in network.map.get_players():
		if player.actor == null or player.actor.is_moving() or player.player_controller == null \
				or player.player_controller.is_locked():
			return false
	return true


func open_screen() -> void:
	if can_open():
		TGameScreens.open(get_tree(), screen_id)
