class_name TBattleBagMenu
extends Control
## The bag inside a battle: first its four pockets (medicine, Poké Balls, berries, other items), then
## the chosen pocket's items a page at a time. The item in focus says what it does in the band;
## choosing one asks whether to use it (`confirm`, with Yes / No). `finished` gives the item's id,
## or "" when the player backs out. `open` can go straight to one pocket (backing out of it leaves
## the bag) and take a `validate` that gives why an item cannot be used ("" when it can): the reason
## shows in the band and the bag stays open. A pocket button says its name in its child Label
## `Name`; an item button shows the item in its children `Icon` (TextureRect), `Name` and `Count`.

signal finished(item_id: String)

const MEDICINE: StringName = &"medicine"
const BALLS: StringName = &"balls"
const BERRIES: StringName = &"berries"
const ITEMS: StringName = &"items"
## The pockets in the order of `pocket_buttons`.
const POCKETS: Array[StringName] = [MEDICINE, BALLS, BERRIES, ITEMS]
const BALL_TAG: String = "ball"

@export var pocket_buttons: Array[Button] = []
@export var item_buttons: Array[Button] = []
@export var pockets_view: Control
@export var items_view: Control
@export var prompt_label: Label
@export var page_label: Label
@export var back_button: Button
@export var previous_button: Button
@export var next_button: Button
## The page arrows' picture (their child TextureRect `Icon`) with more pages and with only one.
@export var arrow_texture: Texture2D
@export var arrow_off_texture: Texture2D
## The question after choosing an item: `confirm_label` asks, `yes_button` uses it, `no_button`
## goes back to the items.
@export var confirm: Control
@export var confirm_label: Label
@export var yes_button: Button
@export var no_button: Button

var _bag: TBag = null
var _items: Array[StringName] = []
var _page: int = 0
var _pocket: int = -1
var _only_pocket: bool = false
var _validate: Callable = Callable()
var _asking: int = -1


func _ready() -> void:
	for i: int in pocket_buttons.size():
		pocket_buttons[i].pressed.connect(_open_pocket.bind(i))
		pocket_buttons[i].focus_entered.connect(_describe_pocket.bind(i))
		var label: Label = pocket_buttons[i].get_node_or_null(^"Name") as Label
		if label != null and i < POCKETS.size():
			label.text = tr(StringName("BATTLE_BAG_" + String(POCKETS[i]).to_upper()))
			label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	for i: int in item_buttons.size():
		item_buttons[i].pressed.connect(_choose.bind(i))
		item_buttons[i].focus_entered.connect(_describe_item.bind(i))
		item_buttons[i].mouse_entered.connect(_describe_item.bind(i))
	if yes_button != null:
		yes_button.pressed.connect(_on_yes)
	if no_button != null:
		no_button.pressed.connect(_on_no)
	if confirm != null:
		confirm.visible = false
	for label: Label in [prompt_label, page_label]:
		if label != null:
			label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	if back_button != null:
		back_button.pressed.connect(back)
	if previous_button != null:
		previous_button.pressed.connect(_turn_page.bind(-1))
	if next_button != null:
		next_button.pressed.connect(_turn_page.bind(1))


## Opens on the pockets, or on `pocket` (an index of `POCKETS`) alone.
func open(bag: TBag, pocket: int = -1, validate: Callable = Callable()) -> void:
	_bag = bag
	_validate = validate
	_only_pocket = pocket >= 0
	_end_question()
	visible = true
	if _only_pocket:
		_open_pocket(pocket)
	else:
		_show_pockets(0)


## The item being asked about (Yes / No), or "".
func asking() -> String:
	var at: int = _page * item_buttons.size() + _asking
	return String(_items[at]) if _asking >= 0 and at < _items.size() else ""


func close() -> void:
	visible = false


## Goes from the items back to the pockets, or leaves the bag.
func back() -> void:
	if _asking >= 0:
		_on_no()
		return
	if _pocket >= 0 and not _only_pocket:
		_show_pockets(_pocket)
		return
	finished.emit("")


## The ids of the bag's items of one of `POCKETS`.
func items_of(pocket: StringName) -> Array[StringName]:
	var result: Array[StringName] = []
	if _bag == null:
		return result
	if pocket == MEDICINE or pocket == BERRIES:
		result.append_array(_bag.items_in(pocket))
		return result
	for id: StringName in _bag.items_in(ITEMS):
		var item: TItem = TItems.item(id)
		if item != null and item.has_tag(BALL_TAG) == (pocket == BALLS):
			result.append(id)
	return result


func page_count() -> int:
	return maxi(1, ceili(float(_items.size()) / float(maxi(item_buttons.size(), 1))))


func _show_pockets(focus: int) -> void:
	_pocket = -1
	if pockets_view != null:
		pockets_view.visible = true
	if items_view != null:
		items_view.visible = false
	if page_label != null:
		page_label.text = ""
	for arrow: Button in [previous_button, next_button]:
		if arrow != null:
			arrow.visible = false
	if focus < pocket_buttons.size():
		pocket_buttons[focus].grab_focus()
		_describe_pocket(focus)


func _describe_pocket(index: int) -> void:
	if prompt_label != null and _pocket < 0 and index < POCKETS.size():
		prompt_label.text = tr(StringName("BATTLE_BAG_%s_INFO" % String(POCKETS[index]).to_upper()))


func _open_pocket(index: int) -> void:
	_pocket = index
	_items = items_of(POCKETS[index])
	_page = 0
	if pockets_view != null:
		pockets_view.visible = false
	if items_view != null:
		items_view.visible = true
	_show_page()


## Goes `step` pages forward (or back) while the items show.
func turn_page(step: int) -> void:
	if _pocket >= 0:
		_turn_page(step)


func _turn_page(step: int) -> void:
	_page = posmod(_page + step, page_count())
	_show_page()


func _show_page() -> void:
	var first: Button = null
	var per_page: int = item_buttons.size()
	for i: int in per_page:
		var button: Button = item_buttons[i]
		var at: int = _page * per_page + i
		button.visible = at < _items.size()
		if not button.visible:
			continue
		var item: TItem = TItems.item(_items[at])
		var icon: TextureRect = button.get_node_or_null(^"Icon") as TextureRect
		if icon != null:
			icon.texture = item.get_icon() if item != null else null
		var name_label: Label = button.get_node_or_null(^"Name") as Label
		if name_label != null:
			name_label.text = item.display_name() if item != null else String(_items[at])
		var count_label: Label = button.get_node_or_null(^"Count") as Label
		if count_label != null:
			count_label.text = tr(&"BATTLE_BAG_COUNT").format({"count": _bag.count(_items[at])})
		if first == null:
			first = button
	_end_question()
	var pages: int = page_count()
	for arrow: Button in [previous_button, next_button]:
		if arrow != null:
			arrow.visible = true
			arrow.disabled = pages <= 1
			var icon: TextureRect = arrow.get_node_or_null(^"Icon") as TextureRect
			if icon != null and arrow_texture != null and arrow_off_texture != null:
				icon.texture = arrow_off_texture if pages <= 1 else arrow_texture
	if page_label != null:
		page_label.text = tr(&"BATTLE_BAG_PAGE").format({"page": _page + 1, "pages": pages})
	if prompt_label != null:
		prompt_label.text = tr(&"BATTLE_BAG_CHOOSE") if not _items.is_empty() else tr(&"BATTLE_BAG_EMPTY")
	if first != null:
		first.grab_focus()
		_describe_item(item_buttons.find(first))
	elif back_button != null:
		back_button.grab_focus()


func _item_at(index: int) -> TItem:
	var at: int = _page * item_buttons.size() + index
	return TItems.item(_items[at]) if index >= 0 and at < _items.size() else null


## What the item in focus does, in the band.
func _describe_item(index: int) -> void:
	if _asking >= 0 or prompt_label == null:
		return
	var item: TItem = _item_at(index)
	if item != null:
		prompt_label.text = item.display_description()


## Asks whether to use the chosen item.
func _choose(index: int) -> void:
	var item: TItem = _item_at(index)
	if item == null:
		return
	if confirm == null:
		_use(index)
		return
	_asking = index
	_describe_item_text(item)
	confirm_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	confirm_label.text = tr(&"BATTLE_BAG_USE_ASK")
	confirm.visible = true
	_show_paging(false)
	for button: Button in item_buttons:
		button.focus_mode = Control.FOCUS_NONE
	TBattleFocus.hold(item_buttons[index], true)
	yes_button.grab_focus()


func _describe_item_text(item: TItem) -> void:
	if prompt_label != null:
		prompt_label.text = item.display_description()


func _on_yes() -> void:
	var index: int = _asking
	_end_question()
	_use(index)


func _on_no() -> void:
	var index: int = _asking
	_end_question()
	if index >= 0 and index < item_buttons.size():
		item_buttons[index].grab_focus()
		_describe_item(index)


## Back and the page arrows give way to Yes / No while it asks.
func _show_paging(on: bool) -> void:
	if back_button != null:
		back_button.visible = on
	for arrow: Button in [previous_button, next_button]:
		if arrow != null:
			arrow.visible = on and _pocket >= 0


func _end_question() -> void:
	var was_asking: bool = _asking >= 0
	_asking = -1
	if confirm != null:
		confirm.visible = false
	if was_asking:
		_show_paging(true)
	for button: Button in item_buttons:
		button.focus_mode = Control.FOCUS_ALL
		TBattleFocus.hold(button, false)



## Uses the item, unless `validate` gives a reason: then the reason shows and the bag stays.
func _use(index: int) -> void:
	var at: int = _page * item_buttons.size() + index
	if at >= _items.size():
		return
	var id: String = String(_items[at])
	if _validate.is_valid():
		var reason: String = _validate.call(id)
		if not reason.is_empty():
			if index < item_buttons.size():
				item_buttons[index].grab_focus()
			if prompt_label != null:
				prompt_label.text = tr(reason)
			return
	finished.emit(id)
