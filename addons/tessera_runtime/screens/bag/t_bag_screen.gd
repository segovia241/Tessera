class_name TBagScreen
extends TCursorScreen
## The bag (screen id `bag`): one tab per pocket (`TItems.pockets()`), the items of the pocket
## shown with their icon, name and quantity, and the description of the selected one. Left and
## right (or a tab, or the arrow buttons) change pocket, up and down pick an item.
## `args`: `mode` is `field` (default: Interact opens the item's menu: Use, Give, Toss, Register,
## Cancel), `give` (the party's Give: the chosen item leaves the bag and the screen closes with its
## id; `pokemon` is passed along) or `choose` (closes with the chosen item's id and leaves it in the
## bag; `prompt` is a translation key). `pockets` limits the pockets shown, `pocket` picks the first
## one, `bag` is another `TBag` than `TBag.current()`. Cancel closes with null.
## Sounds: `move_sound` when the cursor, the pocket or the toss count changes, `choose_sound` when an
## item, an entry of its menu or the count is chosen (with A or by touch), `cancel_sound` when the
## item's menu or the toss count is left, and the screen's `close_sound` when the bag closes.

signal item_used(item_id: StringName)
signal item_given(item_id: StringName)
signal item_tossed(item_id: StringName, quantity: int)
signal item_registered(item_id: StringName, on: bool)

enum State { ITEMS, ACTIONS, QUANTITY, BUSY }
enum Look { FROM_STATE, FIRST, SECOND }

const SCREEN_ID: StringName = &"bag"
const MODE_FIELD: String = "field"
const MODE_GIVE: String = "give"
const MODE_CHOOSE: String = "choose"
const ACTION_USE: StringName = &"use"
const ACTION_GIVE: StringName = &"give"
const ACTION_TOSS: StringName = &"toss"
const ACTION_REGISTER: StringName = &"register"
const ACTION_CANCEL: StringName = &"cancel"
const QUANTITY_STEP: int = 10

@export_group("Pockets")
## Where one `pocket_tab_scene` per pocket is added, when `pocket_slots` is empty.
@export var pocket_tabs: Container
## Nodes that each take the tab of one pocket, in pocket order (a design with tabs placed by hand).
@export var pocket_slots: Array[Control] = []
@export var pocket_tab_scene: PackedScene
## Shows the name of the pocket shown.
@export var pocket_label: Label
## Shows the current pocket's picture from the art, else the pocket's icon.
@export var bag_picture: TextureRect
@export var previous_pocket_button: BaseButton
@export var next_pocket_button: BaseButton
## Pictures of the bag (`look` FIRST, and FROM_STATE when the game state says so).
@export var art: TBagArt
## The other look of the bag (a girl's when `art` is a boy's).
@export var second_art: TBagArt
## Which art the bag uses. FROM_STATE reads the game state variable `look_var`: 1 is `second_art`.
@export var look: Look = Look.FROM_STATE
@export var look_var: StringName = &"player_gender"

@export_group("Items")
@export var rows: Container
@export var item_row_scene: PackedScene
## Shown when the pocket is empty.
@export var empty_label: CanvasItem
@export var item_icon: TextureRect
@export var item_name_label: Label
@export var description_label: Label
@export var money_label: Label
## Says what the bag is open for in the give and choose modes.
@export var prompt_label: Label
## Shown while the list goes on above / below what `scroll` shows.
@export var more_above: CanvasItem
@export var more_below: CanvasItem
@export var close_button: BaseButton

@export_group("Item menu")
## Shown while the item's menu is open.
@export var action_panel: CanvasItem
@export var action_list: Container
@export var action_button_scene: PackedScene
## Shown while choosing how many to toss.
@export var quantity_panel: CanvasItem
@export var quantity_label: Label
@export var quantity_less: BaseButton
@export var quantity_more: BaseButton
@export var quantity_ok: BaseButton
## Panels placed beside the selected row when they open (the item's menu, the toss count), as Sword
## and Shield put the item's menu next to the item: the panel's top goes to the row's top plus
## `beside_row_offset`, kept so the panel stays between the y of `beside_row_limits` (top, bottom, in
## the screen). Empty: the panels stay where the scene puts them.
@export var beside_row_panels: Array[Control] = []
@export var beside_row_offset: float = 0.0
@export var beside_row_limits: Vector2 = Vector2(0, 360)

@export_group("Texts")
@export var money_key: String = "BAG_MONEY"
@export var quantity_key: String = "BAG_COUNT"
@export var prompt_give_key: String = "BAG_PROMPT_GIVE"
@export var prompt_choose_key: String = "BAG_PROMPT_CHOOSE"
@export var cannot_use_key: String = "BAG_MSG_CANNOT_USE"
@export var cannot_hold_key: String = "BAG_MSG_CANNOT_HOLD"
@export var toss_ask_key: String = "BAG_MSG_TOSS_ASK"
@export var tossed_key: String = "BAG_MSG_TOSSED"
@export var registered_key: String = "BAG_MSG_REGISTERED"
@export var deselected_key: String = "BAG_MSG_DESELECTED"

@export_group("Sounds")
## Played when the item's menu or the toss count is left without choosing.
@export var cancel_sound: AudioStream
@export_group("")

var bag: TBag = null
var mode: String = MODE_FIELD
var state: State = State.ITEMS
var pocket_ids: Array[StringName] = []
var pocket_index: int = 0
var tabs: Array[TBagPocketTab] = []
var item_rows: Array[TBagItemRow] = []
var action_buttons: Array[TBagActionButton] = []
var quantity: int = 1
var quantity_max: int = 1
var action_item: StringName = &""

var _list_cursor: int = 0


func _opened() -> void:
	TGameBoot.ensure()
	bag = args.get("bag") as TBag if args.get("bag") is TBag else TBag.current()
	mode = str(args.get("mode", MODE_FIELD))
	pocket_ids = _pockets_shown()
	_build_tabs()
	_connect_buttons()
	_show_panels()
	_show_prompt()
	_show_money()
	if scroll != null and (more_above != null or more_below != null):
		var bar: VScrollBar = scroll.get_v_scroll_bar()
		bar.changed.connect(_update_more)
		bar.value_changed.connect(_update_more.unbind(1))
	var start: StringName = StringName(str(args.get("pocket", bag.last_pocket)))
	var index: int = pocket_ids.find(start)
	show_pocket(maxi(index, 0))


func _resumed(_child: TGameScreen, _child_result: Variant) -> void:
	if state == State.ITEMS:
		show_pocket(pocket_index, selected)
	_show_money()


func current_pocket() -> StringName:
	return pocket_ids[pocket_index] if pocket_index >= 0 and pocket_index < pocket_ids.size() else &""


func current_art() -> TBagArt:
	var second: bool = look == Look.SECOND
	if look == Look.FROM_STATE and look_var != &"":
		second = TSave.state().get_var(look_var) == 1
	return second_art if second and second_art != null else art


## Shows a pocket with the cursor on `cursor` (the place the bag remembers when negative).
func show_pocket(index: int, p_cursor: int = -1) -> void:
	if pocket_ids.is_empty():
		pocket_index = 0
		_fill_rows(&"", 0)
		return
	pocket_index = posmod(index, pocket_ids.size())
	var pocket_id: StringName = current_pocket()
	bag.last_pocket = pocket_id
	for tab: TBagPocketTab in tabs:
		tab.set_current(tab.pocket != null and tab.pocket.id == pocket_id)
	var pocket: TItemPocket = TItems.pocket(pocket_id)
	if pocket_label != null:
		pocket_label.text = pocket.title_key if pocket != null else String(pocket_id)
	if bag_picture != null:
		var chosen_art: TBagArt = current_art()
		var texture: Texture2D = chosen_art.picture(pocket_id, true) if chosen_art != null else null
		bag_picture.texture = texture if texture != null else (pocket.icon if pocket != null else null)
	_fill_rows(pocket_id, p_cursor if p_cursor >= 0 else bag.cursor(pocket_id))


## Shows the next (1) or previous (-1) pocket.
func change_pocket(direction: int) -> void:
	if pocket_ids.size() > 1:
		show_pocket(pocket_index + direction)
		TAudio.play_ui(move_sound)


func selected_row() -> TBagItemRow:
	return selected_item() as TBagItemRow if state == State.ITEMS else null


## What Interact on an item does in the current mode.
func choose_item(id: StringName) -> void:
	var item: TItem = TItems.item(id)
	match mode:
		MODE_GIVE:
			if item == null or not item.can_hold():
				await _say(cannot_hold_key, item)
				return
			if bag.remove(id):
				item_given.emit(id)
				close(String(id))
		MODE_CHOOSE:
			close(String(id))
		_:
			open_actions(id)


## The entries of an item's menu in the field.
func actions_for(item: TItem) -> Array[StringName]:
	var list: Array[StringName] = []
	if item == null:
		return [ACTION_CANCEL]
	if item.has_field_use():
		list.append(ACTION_USE)
	if TItemUse.can_give(item):
		list.append(ACTION_GIVE)
	if item.can_toss():
		list.append(ACTION_TOSS)
	if item.registrable:
		list.append(ACTION_REGISTER)
	list.append(ACTION_CANCEL)
	return list


func open_actions(id: StringName) -> void:
	action_item = id
	_list_cursor = selected
	if action_list == null or action_button_scene == null:
		return
	for child: Node in action_list.get_children():
		action_list.remove_child(child)
		child.queue_free()
	action_buttons.clear()
	var list: Array[Control] = []
	for action_id: StringName in actions_for(TItems.item(id)):
		var entry: TBagActionButton = action_button_scene.instantiate() as TBagActionButton
		if entry == null:
			continue
		action_list.add_child(entry)
		entry.setup(action_id, _action_key(action_id, id))
		entry.chosen.connect(_on_action_chosen)
		action_buttons.append(entry)
		list.append(entry)
	_set_state(State.ACTIONS)
	set_items(list, 0)
	_place_beside_row.call_deferred()


## Runs an entry of the item's menu.
func run_action(action_id: StringName) -> void:
	var item: TItem = TItems.item(action_item)
	match action_id:
		ACTION_USE:
			await use_item(item)
		ACTION_GIVE:
			await give_item(item)
		ACTION_TOSS:
			start_toss(item)
		ACTION_REGISTER:
			await toggle_register(item)
		_:
			TAudio.play_ui(cancel_sound)
			back_to_items()


func use_item(item: TItem) -> void:
	_set_state(State.BUSY)
	if not TItemUse.can_use(item):
		await _say(cannot_use_key, item)
	else:
		var used: bool = await TItemUse.use(self, item)
		if is_closing:
			return
		if used:
			if item.consumable:
				bag.remove(item.id)
			item_used.emit(item.id)
	back_to_items()


func give_item(item: TItem) -> void:
	_set_state(State.BUSY)
	var given: bool = await TItemUse.give(self, item)
	if is_closing:
		return
	if given:
		bag.remove(item.id)
		item_given.emit(item.id)
	back_to_items()


func toggle_register(item: TItem) -> void:
	_set_state(State.BUSY)
	var on: bool = bag.toggle_registered(item.id)
	item_registered.emit(item.id, on)
	await _say(registered_key if on else deselected_key, item)
	back_to_items()


## Asks how many to toss (or goes straight to the question when there is one).
func start_toss(item: TItem) -> void:
	var held: int = bag.count(item.id)
	if held <= 1 or not item.countable:
		await confirm_toss(1)
		return
	quantity = 1
	quantity_max = held
	_set_state(State.QUANTITY)
	set_items([], 0)
	_show_quantity()
	_place_beside_row.call_deferred()


func set_quantity(value: int) -> void:
	quantity = clampi(value, 1, quantity_max)
	_show_quantity()


func confirm_toss(amount: int) -> void:
	var item: TItem = TItems.item(action_item)
	_set_state(State.BUSY)
	var values: Dictionary = {"item": _item_text(item, amount), "count": amount}
	var yes: bool = await TMessage.ask(get_tree(), tr(toss_ask_key).format(values))
	if is_closing:
		return
	if yes and bag.remove(action_item, amount):
		item_tossed.emit(action_item, amount)
		await TMessage.show(get_tree(), tr(tossed_key).format(values))
		if is_closing:
			return
	back_to_items()


func back_to_items() -> void:
	_set_state(State.ITEMS)
	show_pocket(pocket_index, _list_cursor)
	_show_money()


func _action(action_name: StringName) -> bool:
	match state:
		State.BUSY:
			return true
		State.QUANTITY:
			match action_name:
				&"move_up":
					quantity = quantity + 1 if quantity < quantity_max else 1
					_show_quantity()
					TAudio.play_ui(move_sound)
				&"move_down":
					quantity = quantity - 1 if quantity > 1 else quantity_max
					_show_quantity()
					TAudio.play_ui(move_sound)
				&"move_right":
					_step_quantity(QUANTITY_STEP)
				&"move_left":
					_step_quantity(-QUANTITY_STEP)
				&"interact":
					TAudio.play_ui(choose_sound)
					confirm_toss(quantity)
				&"cancel", &"menu":
					TAudio.play_ui(cancel_sound)
					back_to_items()
			return true
		State.ACTIONS:
			if action_name == &"cancel" or action_name == &"menu":
				TAudio.play_ui(cancel_sound)
				back_to_items()
				return true
			if action_name == &"move_left" or action_name == &"move_right":
				return true
			return super._action(action_name)
	match action_name:
		&"cancel", &"menu":
			close()
			return true
		&"move_left":
			change_pocket(-1)
			return true
		&"move_right":
			change_pocket(1)
			return true
	return super._action(action_name)


func _item_activate(item: Control) -> void:
	if state == State.ITEMS and item is TBagItemRow:
		choose_item((item as TBagItemRow).item_id)
	elif state == State.ACTIONS and item is TBagActionButton:
		run_action((item as TBagActionButton).action_id)


func _item_selected(item: Control, on: bool) -> void:
	if item is TBagItemRow:
		(item as TBagItemRow).set_selected(on)
	elif item is TBagActionButton:
		(item as TBagActionButton).set_selected(on)


func _shows_cursor(item: Control) -> bool:
	if item is TBagItemRow:
		return (item as TBagItemRow).selected_frame == null
	if item is TBagActionButton:
		return (item as TBagActionButton).selected_frame == null
	return true


func _selection_changed() -> void:
	if state == State.ITEMS:
		if selected >= 0:
			bag.set_cursor(current_pocket(), selected)
		_show_selected()


func _pockets_shown() -> Array[StringName]:
	var wanted: Variant = args.get("pockets")
	var list: Array[StringName] = []
	for id: StringName in TItems.pocket_ids():
		if wanted is Array and not (wanted as Array).has(id) and not (wanted as Array).has(String(id)):
			continue
		list.append(id)
	return list


func _build_tabs() -> void:
	tabs.clear()
	if pocket_tab_scene == null:
		return
	if pocket_slots.is_empty() and pocket_tabs != null:
		for child: Node in pocket_tabs.get_children():
			pocket_tabs.remove_child(child)
			child.queue_free()
	var chosen_art: TBagArt = current_art()
	for i: int in pocket_ids.size():
		var parent: Control = pocket_tabs
		if not pocket_slots.is_empty():
			parent = pocket_slots[i] if i < pocket_slots.size() else null
		if parent == null:
			continue
		var tab: TBagPocketTab = pocket_tab_scene.instantiate() as TBagPocketTab
		if tab == null:
			continue
		parent.add_child(tab)
		tab.setup(TItems.pocket(pocket_ids[i]), chosen_art)
		tab.chosen.connect(_on_tab_chosen)
		tabs.append(tab)


func _fill_rows(pocket_id: StringName, p_cursor: int) -> void:
	item_rows.clear()
	var list: Array[Control] = []
	if rows != null and item_row_scene != null:
		for child: Node in rows.get_children():
			rows.remove_child(child)
			child.queue_free()
		for id: StringName in bag.items_in(pocket_id):
			var row: TBagItemRow = item_row_scene.instantiate() as TBagItemRow
			if row == null:
				continue
			rows.add_child(row)
			row.setup(id, TItems.item(id), bag.count(id), bag.is_registered(id))
			row.chosen.connect(_on_row_chosen)
			item_rows.append(row)
			list.append(row)
	if empty_label != null:
		empty_label.visible = list.is_empty()
	set_items(list, clampi(p_cursor, 0, maxi(0, list.size() - 1)))
	_show_selected()
	_update_more.call_deferred()


## Shows `more_above` and `more_below` by where the list is scrolled.
func _update_more() -> void:
	if scroll == null or not is_instance_valid(scroll):
		return
	var bar: VScrollBar = scroll.get_v_scroll_bar()
	var end: float = bar.max_value - bar.page
	if more_above != null:
		more_above.visible = bar.value > 0.5
	if more_below != null:
		more_below.visible = bar.value < end - 0.5


## Moves `beside_row_panels` next to the row the menu was opened on.
func _place_beside_row() -> void:
	if _list_cursor < 0 or _list_cursor >= item_rows.size():
		return
	var row: TBagItemRow = item_rows[_list_cursor]
	if row == null or not is_instance_valid(row):
		return
	var origin: float = get_global_rect().position.y
	for panel: Control in beside_row_panels:
		if panel == null or not panel.is_visible_in_tree():
			continue
		var height: float = maxf(panel.size.y, panel.get_combined_minimum_size().y)
		var top: float = row.get_global_rect().position.y - origin + beside_row_offset
		top = clampf(top, beside_row_limits.x, maxf(beside_row_limits.x, beside_row_limits.y - height))
		panel.global_position.y = origin + top


func _show_selected() -> void:
	var row: TBagItemRow = selected_row()
	var item: TItem = row.item if row != null else null
	if item_icon != null:
		item_icon.texture = item.get_icon() if item != null else null
	if item_name_label != null:
		item_name_label.text = item.display_name() if item != null else ""
	if description_label != null:
		description_label.text = item.display_description() if item != null else ""


func _show_money() -> void:
	if money_label != null and bag != null:
		money_label.text = tr(money_key).format({"money": bag.money})


func _show_prompt() -> void:
	if prompt_label == null:
		return
	var key: String = ""
	if mode == MODE_GIVE:
		key = prompt_give_key
	elif mode == MODE_CHOOSE:
		key = str(args.get("prompt", prompt_choose_key))
	prompt_label.text = key
	prompt_label.visible = not key.is_empty()


func _show_quantity() -> void:
	if quantity_label != null:
		quantity_label.text = tr(quantity_key).format({"count": quantity})


func _show_panels() -> void:
	if action_panel != null:
		action_panel.visible = state == State.ACTIONS
	if quantity_panel != null:
		quantity_panel.visible = state == State.QUANTITY


func _set_state(value: State) -> void:
	state = value
	_show_panels()


func _connect_buttons() -> void:
	var pairs: Array[Array] = [[close_button, _on_close_pressed], [previous_pocket_button, _on_pocket_button.bind(-1)],
			[next_pocket_button, _on_pocket_button.bind(1)], [quantity_less, _on_quantity_button.bind(-1)],
			[quantity_more, _on_quantity_button.bind(1)], [quantity_ok, _on_quantity_button.bind(0)]]
	for pair: Array in pairs:
		var button: BaseButton = pair[0] as BaseButton
		if button != null:
			button.pressed.connect(pair[1] as Callable)


func _action_key(action_id: StringName, item_id: StringName) -> String:
	match action_id:
		ACTION_USE:
			return "BAG_ACTION_USE"
		ACTION_GIVE:
			return "BAG_ACTION_GIVE"
		ACTION_TOSS:
			return "BAG_ACTION_TOSS"
		ACTION_REGISTER:
			return "BAG_ACTION_DESELECT" if bag.is_registered(item_id) else "BAG_ACTION_REGISTER"
	return "BAG_ACTION_CANCEL"


func _item_text(item: TItem, amount: int = 1) -> String:
	return item.display_name(amount) if item != null else ""


func _say(key: String, item: TItem) -> void:
	_set_state(State.BUSY)
	await TMessage.show(get_tree(), tr(key).format({"item": _item_text(item)}))
	if not is_closing and state == State.BUSY:
		_set_state(State.ITEMS)


func _on_row_chosen(row: TBagItemRow) -> void:
	if state != State.ITEMS or not is_top():
		return
	select_item(row, false)
	TAudio.play_ui(choose_sound)
	choose_item(row.item_id)


func _on_tab_chosen(tab: TBagPocketTab) -> void:
	var index: int = tabs.find(tab)
	if state == State.ITEMS and index >= 0 and index != pocket_index:
		show_pocket(index)
		TAudio.play_ui(move_sound)


func _on_pocket_button(direction: int) -> void:
	if state == State.ITEMS:
		change_pocket(direction)


func _on_action_chosen(entry: TBagActionButton) -> void:
	if state != State.ACTIONS or not is_top():
		return
	select_item(entry, false)
	TAudio.play_ui(choose_sound)
	run_action(entry.action_id)


func _on_quantity_button(direction: int) -> void:
	if state != State.QUANTITY:
		return
	if direction == 0:
		TAudio.play_ui(choose_sound)
		confirm_toss(quantity)
	else:
		_step_quantity(direction)


## Changes the toss count by `step`, kept between 1 and what the bag holds; sounds when it changed.
func _step_quantity(step: int) -> void:
	var before: int = quantity
	set_quantity(quantity + step)
	if quantity != before:
		TAudio.play_ui(move_sound)


func _on_close_pressed() -> void:
	if state == State.ITEMS:
		close()
	elif state != State.BUSY:
		TAudio.play_ui(cancel_sound)
		back_to_items()
