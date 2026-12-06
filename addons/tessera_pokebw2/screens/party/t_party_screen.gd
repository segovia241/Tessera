class_name TPartyScreen
extends TGameScreen
## The party menu (screen id `party`), a port of NoomEngine's B2W2 party list: six plates in two
## columns, the bar with the message and the buttons, the menu of each Pokémon (Summary, Switch,
## Item, Cancel) and switching places with the plates sliding out and back.
##
## `args`: `mode` ("field", the default, or "choose": pick a Pokémon and close with its index as
## the result, null when cancelled), `party` (a `TParty`, default `TParty.current()`), `cursor`
## (start index), `can_cancel` (false: cancel does not close), `prompt` (translation key of the
## message), `filter` (`func(pokemon, index) -> bool`, choose mode: which may be picked),
## `validate` (`func(pokemon, index) -> String`, choose mode: a translation key saying why not, or
## ""), `on_choose` (`func(screen, index) -> bool`, awaited, choose mode: the Pokémon picked is
## handed to it with the screen still open, which takes no input meanwhile; true keeps the screen
## open to pick again, false closes it: how a medicine is used on one Pokémon after another),
## `menu_entries` (`func(index, entries)`: append `{"id", "text", "action": func(index)}` to
## the menu of a Pokémon, field mode). Modules add entries to every field mode menu with
## `add_field_entries`: they go right after Summary, where B2W2 lists a Pokémon's field moves
## (`PokeList_OpenMenu`, `POKELIST_MENU_FIELD_MOVES`).

signal switched(a: int, b: int)
signal item_given(index: int, item: String, previous: String)
signal item_taken(index: int, item: String)
## The plates were painted again with the cursor on `pokemon` (null on an empty slot).
signal cursor_shown(pokemon: TPokemon)

enum Mode { FIELD, CHOOSE }
enum State { CHOOSING, MENU, ITEM_MENU, SWITCH_TARGET, SWITCHING }

const SUMMARY_SCREEN: StringName = &"summary"

## `hook.call(screen: TPartyScreen, index: int, entries: Array[Dictionary])` appends entries
## (`{"id", "text", "action": func(index)}`) for the Pokémon at `index`, field mode only.
static var _field_entries: Array[Callable] = []

## The plate of each party slot (a `TPartyPlate`), added to each of `plate_slots`.
@export var plate_scene: PackedScene
## One node per party slot, in party order: where its plate goes.
@export var plate_slots: Array[Control] = []
@export_group("Nodes")
@export var menu: TPartyMenu
@export var message_label: Label
## Darkens everything but the menu while it is open.
@export var dim: Control
@export var back_button: BaseButton
## Closes every open screen (field mode only).
@export var close_button: BaseButton
## The background: a still tile repeated 1:1 over the screen (a TextureRect). Restyle it in the scene.
@export var background: TextureRect
## Played before the screen closes on cancel (`leave_animation`), which waits for it to end.
@export var leave_player: AnimationPlayer
@export var leave_animation: StringName = &"leave"
## Shows the Pokémon under the cursor (its front sprite, when its `kind` says so). B2W2's party
## list has none.
@export var cursor_picture: TPokemonPicture
@export_group("Behaviour")
## Steps (8 pixels each, one per tick) the plates slide out when two Pokémon switch places.
@export var switch_steps: int = 16
## Ticks a held direction waits before repeating, and between repeats.
@export var repeat_delay: int = 20
@export var repeat_interval: int = 6
## The pointer over a plate moves the cursor to it, as the pad does. Off: only a click does.
@export var hover_moves_cursor: bool = false
## Plates up and down move the cursor by: the number of columns (2, B2W2's list; 1 for a single
## column of plates, where left and right move by one as well).
@export var vertical_step: int = 2
@export_group("Party sounds")
## Played (`TAudio.play_ui`) when the cursor moves, over the plates or in a Pokémon's menu; when a
## plate or a menu entry is chosen; when a menu or a switch is cancelled; and when two Pokémon
## switch places (as they leave and as they come back). Empty: silent, as the B2W2 scene is.
@export var move_sound: AudioStream
@export var choose_sound: AudioStream
@export var cancel_sound: AudioStream
@export var switch_sound: AudioStream
@export_group("Texts")
@export var prompt_key: String = "PARTY_PROMPT_CHOOSE"
@export var what_to_do_key: String = "PARTY_PROMPT_WHAT"
@export var switch_key: String = "PARTY_PROMPT_SWITCH"
@export var item_key: String = "PARTY_PROMPT_ITEM"
@export var cannot_choose_key: String = "PARTY_MSG_CANNOT_CHOOSE"
@export var no_item_key: String = "PARTY_MSG_NO_ITEM"
@export var item_taken_key: String = "PARTY_MSG_ITEM_TAKEN"
@export var item_given_key: String = "PARTY_MSG_ITEM_GIVEN"
@export var bag_full_key: String = "PARTY_MSG_BAG_FULL"
@export var no_bag_key: String = "PARTY_MSG_NO_BAG"

var mode: Mode = Mode.FIELD
var state: State = State.CHOOSING
var party: TParty = null
var cursor: int = 0
## The plate chosen to switch places (-1: none).
var marked: int = -1
var plates: Array[TPartyPlate] = []
var can_cancel: bool = true
var filter: Callable = Callable()
var validate: Callable = Callable()
var menu_entries: Callable = Callable()
var on_choose: Callable = Callable()
## True while `on_choose` works on the Pokémon picked.
var busy: bool = false

var _step: int = 0
var _leaving: bool = true
var _held: int = 0
var _menu_items: Array[Dictionary] = []
var _giving: int = -1


func _opened() -> void:
	close_on_cancel = false
	mode = Mode.CHOOSE if str(args.get("mode", "field")) == "choose" else Mode.FIELD
	var given: Variant = args.get("party")
	party = given as TParty if given is TParty else TParty.current()
	can_cancel = args.get("can_cancel", true) != false
	filter = args.get("filter", Callable()) as Callable if args.get("filter") is Callable else Callable()
	validate = args.get("validate", Callable()) as Callable if args.get("validate") is Callable else Callable()
	menu_entries = args.get("menu_entries", Callable()) as Callable if args.get("menu_entries") is Callable else Callable()
	on_choose = args.get("on_choose", Callable()) as Callable if args.get("on_choose") is Callable else Callable()
	if args.get("prompt") is String:
		prompt_key = str(args["prompt"])
	if menu != null:
		menu.chosen.connect(_on_menu_chosen)
		menu.cancelled.connect(_on_menu_cancelled)
	if back_button != null:
		back_button.pressed.connect(_cancel)
	if close_button != null:
		close_button.pressed.connect(_close_everything)
	_build_plates()
	cursor = clampi(int(args.get("cursor", 0)) if args.get("cursor") is int else 0, 0, maxi(0, party.size() - 1))
	marked = -1
	_go(State.CHOOSING)


static func add_field_entries(hook: Callable) -> void:
	if hook.is_valid() and not _field_entries.has(hook):
		_field_entries.append(hook)


static func remove_field_entries(hook: Callable) -> void:
	_field_entries.erase(hook)


## Shows the message `key` (formatted with the Pokémon's name as `{name}`) in the screen's bar.
func say(key: String, pokemon: TPokemon = null) -> void:
	_say(key, pokemon)


func pokemon_at(index: int) -> TPokemon:
	return party.at(index) if party != null else null


## Shows every plate again (after the party changed outside the screen).
func refresh() -> void:
	for i: int in plates.size():
		plates[i].show_pokemon(pokemon_at(i), i)
	_paint()


func _build_plates() -> void:
	for plate: TPartyPlate in plates:
		plate.queue_free()
	plates.clear()
	if plate_scene == null:
		return
	for i: int in plate_slots.size():
		var plate: TPartyPlate = plate_scene.instantiate() as TPartyPlate
		if plate == null or plate_slots[i] == null:
			break
		plate.leader = i == 0
		plate.index = i
		plate.pokemon = pokemon_at(i)
		plate.pressed.connect(_on_plate_pressed)
		plate.mouse_entered.connect(_on_plate_hovered.bind(plate))
		plate_slots[i].add_child(plate)
		plates.append(plate)


func _go(next: State) -> void:
	state = next
	var in_menu: bool = next == State.MENU or next == State.ITEM_MENU
	if dim != null:
		dim.visible = in_menu
	if back_button != null:
		back_button.visible = not in_menu and next != State.SWITCHING and can_cancel
	if close_button != null:
		close_button.visible = not in_menu and next != State.SWITCHING and can_cancel and mode == Mode.FIELD
	if not in_menu and menu != null and menu.is_open():
		menu.close_menu()
	if next == State.CHOOSING:
		_say(prompt_key)
	elif next == State.SWITCH_TARGET:
		_say(switch_key)
	_paint()


func _paint() -> void:
	for i: int in plates.size():
		var look: TPartyPlate.State = TPartyPlate.State.NORMAL
		if state == State.SWITCH_TARGET:
			if i == cursor:
				look = TPartyPlate.State.MARKED_SELECTED
			elif i == marked:
				look = TPartyPlate.State.MARKED
		elif state == State.SWITCHING:
			if i == cursor or i == marked:
				look = TPartyPlate.State.MARKED
		elif i == cursor:
			look = TPartyPlate.State.SELECTED
		plates[i].state = look
	if cursor_picture != null:
		cursor_picture.show_pokemon(pokemon_at(cursor))
	cursor_shown.emit(pokemon_at(cursor))


func _say(key: String, pokemon: TPokemon = null, item: String = "") -> void:
	if message_label == null:
		return
	var values: Dictionary = {"name": pokemon.display_name() if pokemon != null else "", "item": item}
	message_label.text = tr(key).format(values)


func _action(action_name: StringName) -> bool:
	if state == State.SWITCHING or busy:
		return true
	if state == State.MENU or state == State.ITEM_MENU:
		if menu != null:
			if action_name == &"move_up" or action_name == &"move_down":
				TAudio.play_ui(move_sound)
			menu.handle_action(action_name)
		return true
	match action_name:
		&"move_up":
			_move(-maxi(1, vertical_step))
		&"move_down":
			_move(maxi(1, vertical_step))
		&"move_left":
			_move(-1)
		&"move_right":
			_move(1)
		&"interact":
			_confirm()
		&"cancel":
			_cancel()
		&"menu":
			if state == State.CHOOSING and can_cancel and mode == Mode.FIELD:
				_close_everything()
	return true


func _move(step: int) -> void:
	var count: int = plates.size()
	if count == 0:
		return
	var place: int = cursor
	for _i: int in count:
		place = posmod(place + step, count)
		if pokemon_at(place) != null:
			break
	if place != cursor and pokemon_at(place) != null:
		cursor = place
		TAudio.play_ui(move_sound)
		_paint()


func _confirm() -> void:
	var pokemon: TPokemon = pokemon_at(cursor)
	if pokemon == null:
		return
	if state == State.SWITCH_TARGET:
		if cursor == marked:
			_cancel()
		else:
			_start_switch()
		return
	if mode == Mode.CHOOSE:
		if filter.is_valid() and filter.call(pokemon, cursor) != true:
			_say(cannot_choose_key, pokemon)
			return
		if validate.is_valid():
			var reason: String = str(validate.call(pokemon, cursor))
			if not reason.is_empty():
				_say(reason, pokemon)
				return
		TAudio.play_ui(choose_sound)
		if on_choose.is_valid():
			_run_choice()
			return
		close(cursor)
		return
	TAudio.play_ui(choose_sound)
	_open_menu()


func _run_choice() -> void:
	busy = true
	var keep: bool = await on_choose.call(self, cursor) == true
	busy = false
	if is_closing:
		return
	if not keep:
		close(null)
		return
	refresh()
	_go(State.CHOOSING)


func plate_at(index: int) -> TPartyPlate:
	return plates[index] if index >= 0 and index < plates.size() else null


func _cancel() -> void:
	if state == State.SWITCHING or busy:
		return
	if state == State.MENU or state == State.ITEM_MENU:
		_go(State.CHOOSING)
	elif state == State.SWITCH_TARGET:
		marked = -1
		TAudio.play_ui(cancel_sound)
		_go(State.CHOOSING)
	elif can_cancel:
		_leave()


func _leave() -> void:
	if leave_player != null and leave_player.has_animation(leave_animation):
		busy = true
		leave_player.play(leave_animation)
		await leave_player.animation_finished
		busy = false
		if is_closing:
			return
	close(null)


func _close_everything() -> void:
	if can_cancel and state == State.CHOOSING and not busy:
		TGameScreens.close_menus()


func _open_menu() -> void:
	var pokemon: TPokemon = pokemon_at(cursor)
	_menu_items = [{"id": &"summary", "text": "PARTY_MENU_SUMMARY"}]
	if mode == Mode.FIELD and not pokemon.egg:
		for hook: Callable in _field_entries:
			if hook.is_valid():
				hook.call(self, cursor, _menu_items)
	_menu_items.append({"id": &"switch", "text": "PARTY_MENU_SWITCH"})
	if not pokemon.egg:
		_menu_items.append({"id": &"item", "text": "PARTY_MENU_ITEM"})
	if menu_entries.is_valid():
		menu_entries.call(cursor, _menu_items)
	_menu_items.append({"id": &"cancel", "text": "PARTY_MENU_CANCEL"})
	_go(State.MENU)
	_say(what_to_do_key, pokemon)
	if menu != null:
		menu.open_menu(_menu_items)


func _on_menu_chosen(id: StringName) -> void:
	var pokemon: TPokemon = pokemon_at(cursor)
	TAudio.play_ui(cancel_sound if id == &"cancel" else choose_sound)
	if state == State.ITEM_MENU:
		if id == &"give":
			_give_item()
		elif id == &"take":
			_take_item()
		else:
			_go(State.CHOOSING)
		return
	match id:
		&"summary":
			_go(State.CHOOSING)
			open(SUMMARY_SCREEN, {"party": party, "index": cursor})
		&"switch":
			marked = cursor
			_go(State.SWITCH_TARGET)
		&"item":
			state = State.ITEM_MENU
			_say(item_key, pokemon)
			var items: Array[Dictionary] = [{"id": &"give", "text": "PARTY_MENU_GIVE"},
				{"id": &"take", "text": "PARTY_MENU_TAKE"}, {"id": &"cancel", "text": "PARTY_MENU_CANCEL"}]
			menu.open_menu(items)
		&"cancel":
			_go(State.CHOOSING)
		_:
			for entry: Dictionary in _menu_items:
				if StringName(str(entry.get("id", ""))) == id:
					_go(State.CHOOSING)
					if entry.get("action") is Callable:
						(entry["action"] as Callable).call(cursor)
					return


func _on_menu_cancelled() -> void:
	TAudio.play_ui(cancel_sound)
	_go(State.CHOOSING)


func _give_item() -> void:
	var pokemon: TPokemon = pokemon_at(cursor)
	_go(State.CHOOSING)
	if not TPartyItems.can_give():
		_say(no_bag_key, pokemon)
		return
	_giving = cursor
	open(TPartyItems.GIVE_SCREEN, {"mode": "give", "pokemon": cursor})


func _take_item() -> void:
	var pokemon: TPokemon = pokemon_at(cursor)
	_go(State.CHOOSING)
	if pokemon.item.is_empty():
		_say(no_item_key, pokemon)
		return
	if not TPartyItems.can_take():
		_say(no_bag_key, pokemon)
		return
	var item: String = pokemon.item
	var item_name: String = pokemon.item_name()
	if not TPartyItems.put_back(item):
		_say(bag_full_key, pokemon, item_name)
		return
	pokemon.item = ""
	plates[cursor].show_pokemon(pokemon, cursor)
	_paint()
	item_taken.emit(cursor, item)
	_say(item_taken_key, pokemon, item_name)


func _resumed(child: TGameScreen, child_result: Variant) -> void:
	if child != null and child.screen_id == SUMMARY_SCREEN:
		if child_result is int and pokemon_at(int(child_result)) != null:
			cursor = int(child_result)
		refresh()
		return
	if child != null and child.screen_id == TPartyItems.GIVE_SCREEN and _giving >= 0:
		var index: int = _giving
		_giving = -1
		var pokemon: TPokemon = pokemon_at(index)
		var item: String = TPartyItems.item_of(child_result)
		if pokemon == null or item.is_empty():
			return
		var previous: String = pokemon.item
		if not previous.is_empty() and not TPartyItems.put_back(previous):
			TPartyItems.put_back(item)
			_say(bag_full_key, pokemon, pokemon.item_name())
			return
		pokemon.item = item
		refresh()
		item_given.emit(index, item, previous)
		_say(item_given_key, pokemon, pokemon.item_name())


func _start_switch() -> void:
	TAudio.play_ui(switch_sound)
	_go(State.SWITCHING)
	_step = 0
	_leaving = true


func _advance_switch() -> void:
	var first: TPartyPlate = plates[cursor]
	var second: TPartyPlate = plates[marked]
	if _leaving:
		_step += 1
		first.slide_step = _step
		second.slide_step = _step
		if _step >= switch_steps:
			party.swap(cursor, marked)
			first.show_pokemon(pokemon_at(cursor), cursor)
			second.show_pokemon(pokemon_at(marked), marked)
			_leaving = false
			TAudio.play_ui(switch_sound)
	else:
		_step -= 1
		first.slide_step = _step
		second.slide_step = _step
		if _step <= 0:
			var other: int = marked
			marked = -1
			_go(State.CHOOSING)
			switched.emit(cursor, other)


func _physics_process(_delta: float) -> void:
	var frozen: bool = state == State.MENU or state == State.ITEM_MENU
	if state == State.SWITCHING:
		_advance_switch()
		return
	if is_closing or not is_top() or frozen:
		_held = 0
		return
	var step: int = 0
	if TGameInput.is_pressed(&"move_up"):
		step = -maxi(1, vertical_step)
	elif TGameInput.is_pressed(&"move_down"):
		step = maxi(1, vertical_step)
	elif TGameInput.is_pressed(&"move_left"):
		step = -1
	elif TGameInput.is_pressed(&"move_right"):
		step = 1
	if step == 0:
		_held = 0
		return
	_held += 1
	if _held > repeat_delay and (_held - repeat_delay) % maxi(1, repeat_interval) == 0:
		_move(step)


func _on_plate_hovered(plate: TPartyPlate) -> void:
	if not hover_moves_cursor or not is_top() or is_closing or busy:
		return
	if state != State.CHOOSING and state != State.SWITCH_TARGET:
		return
	if plate.index == cursor or pokemon_at(plate.index) == null:
		return
	cursor = plate.index
	TAudio.play_ui(move_sound)
	_paint()


func _on_plate_pressed(plate: TPartyPlate) -> void:
	if not is_top() or busy or (state != State.CHOOSING and state != State.SWITCH_TARGET):
		return
	if pokemon_at(plate.index) == null:
		return
	cursor = plate.index
	_paint()
	_confirm()
