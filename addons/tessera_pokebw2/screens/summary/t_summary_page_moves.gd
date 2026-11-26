class_name TSummaryPageMoves
extends TSummaryPage
## A page with the list of moves and, when `detail` is set, the details of the selected one. A
## click on a move selects it. With the pad, Interact enters the list: up and down pick a move,
## Menu (X) marks it to change places (Menu or Interact on another one swaps them), Cancel unmarks
## or leaves. A page without `detail` asks the screen to show the details elsewhere
## (`move_selected`, `move_chosen`).

## One move of the list (a `TSummaryMoveSlot`), added `TPokemon.MAX_MOVES` times to `list`.
@export var slot_scene: PackedScene
@export var list: Container
@export var detail: TSummaryMoveDetail

var slots: Array[TSummaryMoveSlot] = []
var cursor: int = 0
var marked: int = -1


func _ready() -> void:
	if slot_scene == null or list == null:
		return
	for i: int in TPokemon.MAX_MOVES:
		var slot: TSummaryMoveSlot = slot_scene.instantiate() as TSummaryMoveSlot
		if slot == null:
			break
		list.add_child(slot)
		slot.pressed.connect(select.bind(i))
		slots.append(slot)


func _shown() -> void:
	marked = -1
	cursor = clampi(cursor, 0, maxi(0, _count() - 1))
	_paint()


func can_enter() -> bool:
	return _count() > 0


func has_detail() -> bool:
	return detail != null


func enter() -> void:
	super()
	_paint()


func leave() -> void:
	super()
	marked = -1
	_paint()


## Shows the details of move `index` and puts the cursor on it.
func select(index: int) -> void:
	if index < 0 or index >= _count():
		return
	if marked >= 0 and marked != index:
		swap(marked, index)
		return
	cursor = index
	_paint()
	action_done.emit(&"move_selected", index)


func swap(a: int, b: int) -> void:
	marked = -1
	if pokemon != null and pokemon.swap_moves(a, b):
		cursor = b
		action_done.emit(&"moves_swapped", [a, b])
	_paint()


func page_action(action: StringName) -> bool:
	var count: int = _count()
	match action:
		&"move_up":
			cursor = posmod(cursor - 1, count)
			_paint()
		&"move_down":
			cursor = posmod(cursor + 1, count)
			_paint()
		&"menu":
			if marked < 0:
				marked = cursor
				_paint()
			elif marked == cursor:
				marked = -1
				_paint()
			else:
				swap(marked, cursor)
		&"interact":
			if marked >= 0 and marked != cursor:
				swap(marked, cursor)
			else:
				action_done.emit(&"move_chosen", cursor)
		&"cancel":
			if marked >= 0:
				marked = -1
				_paint()
			else:
				return false
	return true


func _count() -> int:
	return pokemon.moves.size() if pokemon != null else 0


func _paint() -> void:
	for i: int in slots.size():
		slots[i].show_move(pokemon, i)
		slots[i].set_selected(i == cursor and i < _count() and (entered or detail != null))
		slots[i].set_marked(i == marked)
	if detail != null:
		detail.show_move(pokemon, cursor)
