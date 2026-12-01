class_name TGameQuit
extends Node
## Closes the game in order, so everything is freed before the process ends. The runtime's boot adds
## one to the root (`install`); it takes over closing the window (`auto_accept_quit` off) and
## Android's back button when it used to quit the game, and games call `request_quit` instead of
## `SceneTree.quit` for their own Quit buttons.
##
## Closing then goes: `closing` is emitted (a battle stops its simulator and waits for it, the
## network waits for its router threads), the loader thread still compiling the late boot scripts
## is waited for (`TGameBoot.stop_loading`), every online `TesseraNetwork` leaves its session (the other
## players are told at once instead of waiting for a timeout), the tree is paused so nothing new
## starts, every sound is stopped, and only after `settle_frames` frames, time for the audio server
## to let go of the sounds it was mixing, the tree quits. Without it, a sound freed with its node
## while it is being mixed is reported as still in use at exit.

signal closing

## Frames to wait between stopping the sounds and quitting.
const SETTLE_FRAMES: int = 3

static var _instance: TGameQuit = null

var _quitting: bool = false
var _quit_on_back: bool = false


## Adds the node to the root once (deferred while the tree is being built).
static func install() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null or (_instance != null and is_instance_valid(_instance)):
		return
	_instance = TGameQuit.new()
	_instance.name = "TesseraQuit"
	_instance.process_mode = Node.PROCESS_MODE_ALWAYS
	tree.root.add_child.call_deferred(_instance)


## The installed node, or null.
static func instance() -> TGameQuit:
	return _instance if _instance != null and is_instance_valid(_instance) else null


## Closes the game in order (or at once when no node is installed).
static func request_quit(exit_code: int = 0) -> void:
	var node: TGameQuit = instance()
	if node != null and node.is_inside_tree():
		node._begin(exit_code)
		return
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree != null:
		tree.quit(exit_code)


## Whether the game is closing.
static func is_quitting() -> bool:
	var node: TGameQuit = instance()
	return node != null and node._quitting


func _enter_tree() -> void:
	var tree: SceneTree = get_tree()
	tree.auto_accept_quit = false
	_quit_on_back = tree.quit_on_go_back
	tree.quit_on_go_back = false


func _exit_tree() -> void:
	if _instance == self:
		_instance = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_begin(0)
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST and _quit_on_back:
		_begin(0)


func _begin(exit_code: int) -> void:
	if _quitting:
		return
	_quitting = true
	var tree: SceneTree = get_tree()
	closing.emit()
	TGameBoot.stop_loading()
	for found: Node in tree.root.find_children("*", "TesseraNetwork", true, false):
		var network: TesseraNetwork = found as TesseraNetwork
		if network != null and network.is_online():
			network.leave()
	tree.paused = true
	_stop_sounds(tree.root)
	for i: int in SETTLE_FRAMES:
		await tree.process_frame
	tree.quit(exit_code)


func _stop_sounds(root: Node) -> void:
	for node: Node in root.find_children("*", "AudioStreamPlayer", true, false):
		(node as AudioStreamPlayer).stop()
	for node: Node in root.find_children("*", "AudioStreamPlayer2D", true, false):
		(node as AudioStreamPlayer2D).stop()
	for node: Node in root.find_children("*", "AudioStreamPlayer3D", true, false):
		(node as AudioStreamPlayer3D).stop()
