class_name TGameScreen
extends Control
## Base of every game screen (title, menus, bag, summary, options...): a scene designed at the base
## resolution and opened through `TGameScreens`. A screen is its scene plus this script: game makers
## restyle it by editing or replacing the scene (nodes are reached through exported properties,
## never by path), and the logic stays in the script.
## Override `_opened`, `_closing` and `_action`; call `close(result)` to leave and `open(id, args)`
## to put another screen on top.

@warning_ignore("unused_signal")
signal closed(result: Variant)

const ACTIONS: Array[StringName] = [&"interact", &"cancel", &"menu", &"pause", &"move_up", &"move_down", &"move_left", &"move_right"]

## A screen that fills the view hides the screens under it while it is on top.
@export var opaque: bool = true
## Cancel (B) closes the screen with a null result.
@export var close_on_cancel: bool = true
## Keeps the on-screen pad while this screen shows. Screens are played by touching them (their
## buttons, lists and messages), so by default the pad hides while one is open and comes back when
## it closes: a phone has either the screen's own touch or the pad, never both. A screen that is
## part of walking on a map (its messages) keeps it. A keyboard or a real controller always works.
@export var keeps_touch_pad: bool = false
## Freezes the field while it is open (`TGameScreens.field_paused`): the map's people and wild
## Pokémon stand still and nothing starts a battle or an event, as when the game is paused. The
## players stay locked as under any screen; the network keeps running.
@export var pauses_field: bool = false
## A screen the menus opened over it return to (a battle, the title menu): their "close all"
## buttons (`TGameScreens.close_menus`) stop here instead of closing it too.
@export var menu_base: bool = false
## Screens this one opens in a look of its own: a screen id to the scene `open` uses instead of the
## one registered for that id (a bag that picks a Pokémon on its own party cards instead of the
## whole party screen). Screens opened from elsewhere are not changed.
@export var own_screens: Dictionary[StringName, PackedScene] = {}
@export_group("Sounds")
## Played when the screen opens and when it closes (on the UI bus, `TAudio.play_ui`).
@export var open_sound: AudioStream
@export var close_sound: AudioStream
## Music started when the screen opens, on the music player of the maps (`TMapMusic`): the same track
## already playing goes on without starting over, so screens that follow each other (the title, its
## menu, the New Game rules) share one. Empty: the music playing is left as it is.
@export var music: AudioStream
@export_group("")

var screen_id: StringName = &""
var args: Dictionary = {}
var result: Variant = null
var is_closing: bool = false


## The screen is in the tree with `args` set.
func _opened() -> void:
	pass


## The screen is about to leave the tree; `result` is set.
func _closing() -> void:
	pass


## A game action (`TGameInput`) was pressed while this is the top screen. Return true when used.
func _action(_action_name: StringName) -> bool:
	return false


## This screen is on top again after the one above closed with `child_result`.
func _resumed(_child: TGameScreen, _child_result: Variant) -> void:
	pass


func _notification(what: int) -> void:
	if keeps_touch_pad or not is_inside_tree():
		return
	if what == NOTIFICATION_ENTER_TREE:
		TTouchControls.hide_for(get_tree(), _pad_reason())
	elif what == NOTIFICATION_EXIT_TREE:
		TTouchControls.show_for(get_tree(), _pad_reason())


func _pad_reason() -> StringName:
	return StringName("screen_%d" % get_instance_id())


func is_top() -> bool:
	return TGameScreens.top() == self


func close(value: Variant = null) -> void:
	TGameScreens.close(self, value)


## Opens another screen on top of this one. Await its `closed` signal for the result.
func open(id: StringName, screen_args: Dictionary = {}) -> TGameScreen:
	var own: PackedScene = own_screens.get(id) as PackedScene
	var screen: TGameScreen = own.instantiate() as TGameScreen if own != null else null
	if screen != null:
		return TGameScreens.push(get_tree(), screen, id, screen_args)
	return TGameScreens.open(get_tree(), id, screen_args)


func _unhandled_input(event: InputEvent) -> void:
	if is_closing or not is_top():
		return
	for action: StringName in ACTIONS:
		if not TGameInput.is_event_pressed(action, event):
			continue
		if _action(action):
			accept_event()
			return
		if action == &"cancel" and close_on_cancel:
			accept_event()
			close()
			return
