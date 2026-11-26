class_name TSummaryScreen
extends TGameScreen
## The summary of a Pokémon (screen id `summary`), a port of NoomEngine's: the identity header and
## one page at a time (information, stats, moves, origin), each its own scene listed in `pages`.
##
## Overview: left and right (or L and R, or the page marks) change page, up and down change
## Pokémon (eggs are skipped), Interact enters the page when it has something to operate, Menu (X)
## is the page's own action, Cancel closes. Inside a page the actions go to the page and Cancel
## comes back to the overview. Every action has a button for the mouse or the touch screen.
##
## `args`: `party` (a `TParty`, default `TParty.current()`) or `pokemon` (an `Array[TPokemon]`),
## `index` (which one to show first), `page` (which page). Closes with the index last shown.

signal page_changed(index: int)
signal pokemon_changed(index: int)
signal entered_changed(inside: bool)
signal action_done(page: TSummaryPage, id: StringName, data: Variant)

const PAGE_PREVIOUS: StringName = &"page_previous"
const PAGE_NEXT: StringName = &"page_next"

## The pages, in order (each a `TSummaryPage`).
@export var pages: Array[PackedScene] = []
@export_group("Nodes")
## Where the pages are added.
@export var page_holder: Control
@export var header: TSummaryHeader
## The name of the current page.
@export var title_label: Label
## One mark per page (a `TSummaryPageDot`) is added to `dots`.
@export var dot_scene: PackedScene
@export var dots: Container
## "2/6": which Pokémon of the list is shown.
@export var position_label: Label
@export var previous_button: BaseButton
@export var next_button: BaseButton
@export var page_previous_button: BaseButton
@export var page_next_button: BaseButton
## Does what Interact does: enters the page. Hidden when the page has nothing to enter.
@export var enter_button: BaseButton
@export var enter_label: Label
## Does what Menu (X) does on the page. Hidden when the page has no such action.
@export var extra_button: BaseButton
@export var extra_label: Label
@export var back_button: BaseButton
@export_group("Texts")
## Translation key of the enter button while inside a page.
@export var leave_key: String = "SUMMARY_BUTTON_DONE"

var list: Array[TPokemon] = []
var index: int = 0
var page_index: int = 0
var live_pages: Array[TSummaryPage] = []
var page_dots: Array[TSummaryPageDot] = []
var inside: bool = false


func _opened() -> void:
	close_on_cancel = false
	var given: Variant = args.get("pokemon")
	if given is Array:
		for entry: Variant in given as Array:
			if entry is TPokemon:
				list.append(entry as TPokemon)
	else:
		var party: TParty = args.get("party") as TParty if args.get("party") is TParty else TParty.current()
		list = party.members.duplicate()
	_build_pages()
	_connect_buttons()
	index = clampi(int(args.get("index", 0)) if args.get("index") is int else 0, 0, maxi(0, list.size() - 1))
	page_index = clampi(int(args.get("page", 0)) if args.get("page") is int else 0, 0, maxi(0, live_pages.size() - 1))
	_show_page()
	_show_pokemon()


func current() -> TPokemon:
	return list[index] if index >= 0 and index < list.size() else null


func current_page() -> TSummaryPage:
	return live_pages[page_index] if page_index >= 0 and page_index < live_pages.size() else null


func change_page(to: int) -> void:
	if live_pages.is_empty():
		return
	var target: int = posmod(to, live_pages.size())
	if target == page_index:
		return
	if inside:
		leave_page()
	page_index = target
	_show_page()
	current_page().show_pokemon(current())
	_update_buttons()
	page_changed.emit(page_index)


## Shows the next (1) or previous (-1) Pokémon that is not an egg.
func change_pokemon(step: int) -> void:
	if list.size() < 2:
		return
	var target: int = index
	for _i: int in list.size():
		target = posmod(target + step, list.size())
		if list[target] != null and not list[target].egg:
			break
	go_to_pokemon(target)


func go_to_pokemon(target: int) -> void:
	if target == index or target < 0 or target >= list.size() or list[target] == null:
		return
	if inside:
		leave_page()
	index = target
	_show_pokemon()
	pokemon_changed.emit(index)


func enter_page() -> void:
	var page: TSummaryPage = current_page()
	if page == null or inside or not page.can_enter():
		return
	inside = true
	page.enter()
	_update_buttons()
	entered_changed.emit(true)


func leave_page() -> void:
	var page: TSummaryPage = current_page()
	if not inside:
		return
	inside = false
	if page != null:
		page.leave()
	_update_buttons()
	entered_changed.emit(false)


func _unhandled_input(event: InputEvent) -> void:
	if is_closing or not is_top():
		return
	for action: StringName in [PAGE_PREVIOUS, PAGE_NEXT]:
		if TGameInput.is_event_pressed(action, event):
			_action(action)
			accept_event()
			return
	super(event)


func _action(action_name: StringName) -> bool:
	var page: TSummaryPage = current_page()
	if inside and page != null:
		if not page.page_action(action_name):
			leave_page()
		return true
	match action_name:
		PAGE_PREVIOUS, &"move_left":
			change_page(page_index - 1)
		PAGE_NEXT, &"move_right":
			change_page(page_index + 1)
		&"move_up":
			change_pokemon(-1)
		&"move_down":
			change_pokemon(1)
		&"interact":
			enter_page()
		&"cancel":
			close(index)
		_:
			if page != null:
				page.overview_action(action_name)
	return true


func _build_pages() -> void:
	for scene: PackedScene in pages:
		var page: TSummaryPage = scene.instantiate() as TSummaryPage if scene != null else null
		if page == null or page_holder == null:
			continue
		page.visible = false
		page_holder.add_child(page)
		page.action_done.connect(_on_page_action.bind(page))
		live_pages.append(page)
	if dot_scene == null or dots == null:
		return
	for i: int in live_pages.size():
		var dot: TSummaryPageDot = dot_scene.instantiate() as TSummaryPageDot
		if dot == null:
			break
		dots.add_child(dot)
		dot.pressed.connect(change_page.bind(i))
		page_dots.append(dot)


func _connect_buttons() -> void:
	if previous_button != null:
		previous_button.pressed.connect(change_pokemon.bind(-1))
	if next_button != null:
		next_button.pressed.connect(change_pokemon.bind(1))
	if page_previous_button != null:
		page_previous_button.pressed.connect(_on_page_step.bind(-1))
	if page_next_button != null:
		page_next_button.pressed.connect(_on_page_step.bind(1))
	if enter_button != null:
		enter_button.pressed.connect(_on_enter_pressed)
	if extra_button != null:
		extra_button.pressed.connect(_on_extra_pressed)
	if back_button != null:
		back_button.pressed.connect(_on_back_pressed)


func _show_page() -> void:
	for i: int in live_pages.size():
		live_pages[i].visible = i == page_index
	for i: int in page_dots.size():
		page_dots[i].set_current(i == page_index)
	var page: TSummaryPage = current_page()
	if title_label != null:
		title_label.text = page.title_key if page != null else ""
	_update_buttons()


func _show_pokemon() -> void:
	var pokemon: TPokemon = current()
	if header != null:
		header.show_pokemon(pokemon)
	var page: TSummaryPage = current_page()
	if page != null:
		page.show_pokemon(pokemon)
	if position_label != null:
		position_label.text = "%d/%d" % [index + 1, list.size()]
	_update_buttons()


func _update_buttons() -> void:
	var page: TSummaryPage = current_page()
	var several: bool = list.size() > 1
	if previous_button != null:
		previous_button.visible = several and not inside
	if next_button != null:
		next_button.visible = several and not inside
	if enter_button != null:
		enter_button.visible = page != null and (inside or (page.can_enter() and not page.enter_key.is_empty()))
	if enter_label != null and page != null:
		enter_label.text = leave_key if inside else page.enter_key
	if extra_button != null:
		extra_button.visible = page != null and not page.extra_key.is_empty() and (inside or page.enter_key.is_empty())
	if extra_label != null and page != null:
		extra_label.text = page.extra_key


func _on_page_step(step: int) -> void:
	change_page(page_index + step)


func _on_enter_pressed() -> void:
	if inside:
		leave_page()
	else:
		enter_page()


func _on_extra_pressed() -> void:
	var page: TSummaryPage = current_page()
	if page == null:
		return
	if inside:
		page.page_action(&"menu")
	else:
		page.overview_action(&"menu")


func _on_back_pressed() -> void:
	if inside:
		leave_page()
	else:
		close(index)


func _on_page_action(id: StringName, data: Variant, page: TSummaryPage) -> void:
	action_done.emit(page, id, data)
