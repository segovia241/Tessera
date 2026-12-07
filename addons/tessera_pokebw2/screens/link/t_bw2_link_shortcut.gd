class_name TBw2LinkShortcut
extends CanvasLayer
## Opens the connection screen (`TBw2LinkScreen`, screen `link`) from the map in one press: the
## `ACTION` button (L by default, changed in the controls menu) or `button`, a button drawn on the
## field for touch screens. It opens only where the start menu could open (the player standing, no
## screen open) and the map has a `TesseraNetwork`. `button` shows while the map has a network and
## no screen is open, walking included (it does not blink with each step): a press while the
## player walks opens the screen as soon as the step ends. While the screen it opened is on top, the
## button stays (put the shortcut's layer above `TGameScreens.LAYER`) and it, or the action again,
## closes it (`TBw2LinkScreen.leave`, the panel sliding back).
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

var _waiting: bool = false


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
	process_physics_priority = -100
	if button != null:
		button.pressed.connect(request_open)
		button.visible = false


func _process(_delta: float) -> void:
	var open_screen_now: TBw2LinkScreen = _open_screen()
	if open_screen_now != null:
		if button != null and not button.visible:
			button.visible = true
		_waiting = false
		if TGameInput.is_just_pressed(ACTION):
			open_screen_now.leave()
		return
	var shown: bool = available()
	if button != null and button.visible != shown:
		button.visible = shown
	if not shown:
		_waiting = false
		return
	if TGameInput.is_just_pressed(ACTION):
		_waiting = true


## Before the map's tick (`process_physics_priority`): between two steps the player stands, so a
## press made while walking opens the screen there, before the next step starts.
func _physics_process(_delta: float) -> void:
	if _waiting:
		open_screen()


## Whether the shortcut is there at all: a map with a network, no screen open, and the flag when
## one is asked. The button shows while it is.
func available() -> bool:
	if TGameScreens.any_open() or TGameScreens.just_closed() or not TGameScreens.has(screen_id):
		return false
	if not required_flag.is_empty() and (TSave.state() == null or not TSave.state().flag(required_flag)):
		return false
	var network: TesseraNetwork = TBw2LinkScreen.current_network()
	return network != null and network.map != null


## Whether the screen can open now: `available` and every player standing and free. Walking into a
## wall (the bump, repeated while the direction is held) counts as standing.
func can_open() -> bool:
	if not available():
		return false
	var network: TesseraNetwork = TBw2LinkScreen.current_network()
	for player: TesseraPlayer in network.map.get_players():
		if player.actor == null or player.player_controller == null or player.player_controller.is_locked():
			return false
		if player.actor.is_moving() and player.actor.motion != player.player_controller.bump_speed:
			return false
	return true


## The button: closes the screen when it is the one on top, otherwise opens it now when it can, or
## as soon as the player stands (a press mid-step).
func request_open() -> void:
	var open_screen_now: TBw2LinkScreen = _open_screen()
	if open_screen_now != null:
		open_screen_now.leave()
	elif available():
		_waiting = true


## The connection screen when it is the top screen and not closing.
func _open_screen() -> TBw2LinkScreen:
	var top: TBw2LinkScreen = TGameScreens.top() as TBw2LinkScreen
	if top != null and top.screen_id == screen_id and not top.is_closing:
		return top
	return null


func open_screen() -> void:
	if can_open():
		_waiting = false
		TGameScreens.open(get_tree(), screen_id)
