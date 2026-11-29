class_name TSummaryScreen
extends TGameScreen
## The summary of a Pokémon (screen id `summary`), after Black 2 / White 2's and NoomEngine's: the
## title bar, the plate with the ball, name, gender and level, the sprite, the markings and the
## held item on the right, and one page at a time on the left, each its own scene listed in
## `pages`.
##
## Overview: left and right (or L and R, or the tabs) change page, up and down (or the arrows)
## change Pokémon (eggs are skipped), Interact enters the page when it has something to operate
## (the moves) and otherwise the markings, Menu (X) is the page's own action, Cancel closes. Inside
## a page the actions go to the page and Cancel comes back to the overview. Every action has a
## button for the mouse or the touch screen.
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
## Parts outside the pages filled with the Pokémon (anything with `show_pokemon`): the name
## plate, the picture, the item box.
@export var parts: Array[Node] = []
@export var markings: TSummaryMarkings
## The name of the current page.
@export var title_label: Label
## One tab per page (a `TSummaryPageDot`) is added to `tabs`.
@export var tab_scene: PackedScene
@export var tabs: Container
## "2/6": which Pokémon of the list is shown.
@export var position_label: Label
@export var previous_button: BaseButton
@export var next_button: BaseButton
## Does what Interact does. Hidden when there is nothing to enter.
@export var enter_button: BaseButton
@export var enter_label: Label
## Does what Menu (X) does on the page. Hidden when the page has no such action.
@export var extra_button: BaseButton
@export var extra_label: Label
@export var back_button: BaseButton
## Closes every open screen.
@export var close_button: BaseButton
@export_group("Texts")
## Translation key of the page name in the title bar, with `{page}`.
@export var title_key: String = "SUMMARY_TITLE_PAGE"
## Translation key of the enter button for the markings, and while inside something.
@export var markings_key: String = "SUMMARY_BUTTON_MARKINGS"
@export var leave_key: String = "SUMMARY_BUTTON_DONE"

var list: Array[TPokemon] = []
var index: int = 0
var page_index: int = 0
var live_pages: Array[TSummaryPage] = []
var page_tabs: Array[TSummaryPageDot] = []
## The pad is operating the current page.
var inside: bool = false
## The pad is operating the markings.
var marking: bool = false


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
	if not forget_move().is_empty():
		_start_forgetting()


## The forget mode (args `forget_move`, a move id): the summary of one Pokémon opens on the moves
## page with the details and the move to learn as a fifth row; it closes with the index of the move
## to forget, `TPokemon.MAX_MOVES` (the new one) or -1 (Cancel) to keep the old moves, as B2W2's
## summary in its forget mode.
func forget_move() -> String:
	return str(args.get("forget_move", ""))


func _start_forgetting() -> void:
	for i: int in live_pages.size():
		var page: TSummaryPageMoves = live_pages[i] as TSummaryPageMoves
		if page != null and page.has_detail():
			page_index = -1
			page.forget_move = forget_move()
			page.cursor = 0
			change_page(i)
			page.action_done.connect(_on_forget_action)
			inside = true
			page.enter()
			return


func _on_forget_action(action: StringName, value: Variant) -> void:
	if action == &"move_forget" and value is int:
		close(int(value))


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
	leave_page()
	index = target
	_show_pokemon()
	pokemon_changed.emit(index)


## Interact in the overview: enters the page, or the markings when the page has nothing to enter.
func enter_page() -> void:
	var page: TSummaryPage = current_page()
	if page == null or inside or marking:
		return
	if page.can_enter():
		inside = true
		page.enter()
	elif markings != null and current() != null and not current().egg:
		marking = true
		markings.editing = true
	else:
		return
	_update_buttons()
	entered_changed.emit(true)


func leave_page() -> void:
	if not inside and not marking:
		return
	var page: TSummaryPage = current_page()
	if inside and page != null:
		page.leave()
	if marking and markings != null:
		markings.editing = false
	inside = false
	marking = false
	_update_buttons()
	entered_changed.emit(false)


## Shows the details of move `move_index` on the first page that has them.
func show_move_details(move_index: int) -> void:
	for i: int in live_pages.size():
		var page: TSummaryPageMoves = live_pages[i] as TSummaryPageMoves
		if page != null and page.has_detail():
			change_page(i)
			page.select(move_index)
			return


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
	if marking:
		match action_name:
			&"move_up", &"move_left":
				markings.move(-1)
			&"move_down", &"move_right":
				markings.move(1)
			&"interact":
				markings.toggle()
			&"cancel":
				leave_page()
		return true
	if inside and page != null:
		if not page.page_action(action_name):
			if not forget_move().is_empty():
				close(-1)
				return true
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
		page.action_done.connect(_on_page_action.bind(page))
		live_pages.append(page)
	if markings != null:
		markings.changed.connect(_on_markings_changed)
	if tab_scene == null or tabs == null:
		return
	for i: int in live_pages.size():
		var tab: TSummaryPageDot = tab_scene.instantiate() as TSummaryPageDot
		if tab == null:
			break
		tabs.add_child(tab)
		tab.pressed.connect(change_page.bind(i))
		page_tabs.append(tab)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for page: TSummaryPage in live_pages:
			if is_instance_valid(page) and page.get_parent() == null:
				page.free()


func _connect_buttons() -> void:
	if previous_button != null:
		previous_button.pressed.connect(change_pokemon.bind(-1))
	if next_button != null:
		next_button.pressed.connect(change_pokemon.bind(1))
	if enter_button != null:
		enter_button.pressed.connect(_on_enter_pressed)
	if extra_button != null:
		extra_button.pressed.connect(_on_extra_pressed)
	if back_button != null:
		back_button.pressed.connect(_on_back_pressed)
	if close_button != null:
		close_button.pressed.connect(TGameScreens.close_menus)


## The pages are made when the screen opens but join it the first time they show (their rows are
## built then), as B2W2 and Emerald load only the page on screen: opening costs one page.
func _show_page() -> void:
	var shown: TSummaryPage = current_page()
	if shown != null and shown.get_parent() == null and page_holder != null:
		page_holder.add_child(shown)
	for i: int in live_pages.size():
		live_pages[i].visible = i == page_index
	for i: int in page_tabs.size():
		page_tabs[i].set_current(i == page_index)
	var page: TSummaryPage = current_page()
	if title_label != null:
		title_label.text = tr(title_key).format({"page": tr(page.title_key) if page != null else ""})
	_update_buttons()


func _show_pokemon() -> void:
	var pokemon: TPokemon = current()
	for part: Node in parts:
		if part != null and part.has_method(&"show_pokemon"):
			part.call(&"show_pokemon", pokemon)
	if markings != null:
		markings.show_pokemon(pokemon)
	var page: TSummaryPage = current_page()
	if page != null:
		page.show_pokemon(pokemon)
	if position_label != null:
		position_label.text = "%d/%d" % [index + 1, list.size()]
	_update_buttons()


func _update_buttons() -> void:
	var page: TSummaryPage = current_page()
	var several: bool = list.size() > 1
	var busy: bool = inside or marking
	if previous_button != null:
		previous_button.visible = several and not busy
	if next_button != null:
		next_button.visible = several and not busy
	var enters_page: bool = page != null and page.can_enter() and not page.enter_key.is_empty()
	if enter_button != null:
		enter_button.visible = busy or enters_page or markings != null
	if enter_label != null and page != null:
		enter_label.text = leave_key if busy else (page.enter_key if enters_page else markings_key)
	if extra_button != null:
		extra_button.visible = page != null and not page.extra_key.is_empty() and not marking and (inside or not enters_page)
	if extra_label != null and page != null:
		extra_label.text = page.extra_key


func _on_enter_pressed() -> void:
	if inside or marking:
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
	if inside or marking:
		leave_page()
	else:
		close(index)


func _on_markings_changed(value: int) -> void:
	action_done.emit(current_page(), &"markings_changed", value)


func _on_page_action(id: StringName, data: Variant, page: TSummaryPage) -> void:
	action_done.emit(page, id, data)
	var moves: TSummaryPageMoves = page as TSummaryPageMoves
	if moves != null and not moves.has_detail() and (id == &"move_selected" or id == &"move_chosen") and data is int:
		show_move_details(int(data))
