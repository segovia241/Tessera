class_name TKuroniaMenuStates
extends Node
## The pause menu's two states: when the party screen opens right over the menu, `player` plays
## `to_party` (the entries leave), and `from_party` when it closes and the menu is on top again. Put
## it inside the menu screen.

## The menu. Empty: the parent.
@export var menu: TStartMenuScreen
@export var player: AnimationPlayer
@export var party_screen_id: StringName = &"party"
@export var to_party: StringName = &"to_party"
@export var from_party: StringName = &"from_party"

var _menu: TStartMenuScreen = null
var _in_party: bool = false


func _ready() -> void:
	_menu = menu if menu != null else get_parent() as TStartMenuScreen
	TGameScreens.events().screen_opened.connect(_on_screen_opened)
	TGameScreens.events().screen_closed.connect(_on_screen_closed)


func _on_screen_opened(screen: TGameScreen) -> void:
	if _menu == null or player == null or screen == null or screen.screen_id != party_screen_id:
		return
	var stack: Array[TGameScreen] = TGameScreens.stack()
	if stack.size() < 2 or stack[stack.size() - 2] != _menu or screen.opaque:
		return
	_in_party = true
	if player.has_animation(to_party):
		player.play(to_party)


func _on_screen_closed(screen: TGameScreen, _result: Variant) -> void:
	if not _in_party or screen == null or screen.screen_id != party_screen_id:
		return
	_in_party = false
	if _menu != null and not _menu.is_closing and player != null and player.has_animation(from_party):
		player.play(from_party)
