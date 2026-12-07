class_name TKuroniaPartyLink
extends Node
## Makes the party shown beside an in-game menu lead to the party screen: the plate under the
## pointer takes its selected look, and a click or a touch on it opens `screen_id` with the cursor on
## that Pokémon. Put it inside the menu screen. While the menu does not show the entry `screen_id`
## (its flag of `TStartMenuScreen.entry_flags` off), `hidden_without_entry` hides and the plates open
## nothing.

## The menu the party is shown in. Empty: the parent.
@export var menu: TStartMenuScreen
## The party's plates.
@export var panel: TPartyPanel
## The screen a plate opens, with `cursor` as its argument.
@export var screen_id: StringName = &"party"
## Hidden while the menu does not show the entry `screen_id` (the plates).
@export var hidden_without_entry: CanvasItem

var _menu: TStartMenuScreen = null


func _ready() -> void:
	_menu = menu if menu != null else get_parent() as TStartMenuScreen
	if _menu == null or panel == null:
		return
	_show_plates.call_deferred()
	for plate: TPartyPlate in panel.plates:
		if plate == null:
			continue
		plate.pressed.connect(_on_pressed)
		plate.mouse_entered.connect(_on_pointer.bind(plate, true))
		plate.mouse_exited.connect(_on_pointer.bind(plate, false))


func _on_pointer(plate: TPartyPlate, inside: bool) -> void:
	var lit: bool = inside and plate.pokemon != null and _menu.is_top() and not _menu.is_closing and _shown()
	plate.state = TPartyPlate.State.SELECTED if lit else TPartyPlate.State.NORMAL


func _on_pressed(plate: TPartyPlate) -> void:
	if plate.pokemon == null or not _menu.is_top() or _menu.is_closing or not TGameScreens.has(screen_id) or not _shown():
		return
	plate.state = TPartyPlate.State.NORMAL
	_menu.open(screen_id, {"cursor": plate.index})


func _shown() -> bool:
	return _menu.is_entry_shown(screen_id) if _menu.find_entry(screen_id) != null else true


func _show_plates() -> void:
	if hidden_without_entry != null and _menu != null:
		hidden_without_entry.visible = _shown()
