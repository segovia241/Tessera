class_name TSummaryPageMoves
extends TSummaryPage
## A page with the list of moves and, when `detail` is set, the details of the selected one. A
## click on a move selects it. With the pad, Interact enters the list: up and down pick a move,
## Menu (X) marks it to change places (Menu or Interact on another one swaps them), Cancel unmarks
## or leaves. A page without `detail` asks the screen to show the details elsewhere
## (`move_selected`, `move_chosen`).
##
## Forgetting (`forget_move` set, the summary screen's forget mode): a fifth row shows the move to
## learn; Interact picks the move to forget (`move_forget`, its index; the fifth gives up) and
## swapping is off.

## One move of the list (a `TSummaryMoveSlot`), added `TPokemon.MAX_MOVES` times to `list`.
@export var slot_scene: PackedScene
@export var list: Container
@export var detail: TSummaryMoveDetail

var slots: Array[TSummaryMoveSlot] = []
var cursor: int = 0
var marked: int = -1
## The move a Pokémon with four moves wants to learn, shown as a fifth row while forgetting.
var forget_move: String = ""
var _preview: TPokemon = null


func _ready() -> void:
	if slot_scene == null or list == null:
		return
	for i: int in TPokemon.MAX_MOVES + 1:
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
			if not forget_move.is_empty():
				return true
			if marked < 0:
				marked = cursor
				_paint()
			elif marked == cursor:
				marked = -1
				_paint()
			else:
				swap(marked, cursor)
		&"interact":
			if not forget_move.is_empty():
				action_done.emit(&"move_forget", cursor)
			elif marked >= 0 and marked != cursor:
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
	return _listed().moves.size() if pokemon != null else 0


## The Pokémon as listed: with the move to learn as a fifth while forgetting.
func _listed() -> TPokemon:
	if forget_move.is_empty() or pokemon == null:
		return pokemon
	if _preview == null or _preview.moves.size() != pokemon.moves.size() + 1:
		_preview = pokemon.duplicate_pokemon()
		_preview.moves.append(forget_move)
		var entry: BattleMove = BattleDex.get_move(forget_move)
		_preview.move_pp.append(entry.pp if entry != null else 0)
		_preview.pp_ups.append(0)
	return _preview


func _paint() -> void:
	var shown: TPokemon = _listed()
	for i: int in slots.size():
		slots[i].visible = i < TPokemon.MAX_MOVES or not forget_move.is_empty()
		slots[i].show_move(shown, i)
		slots[i].set_selected(i == cursor and i < _count() and (entered or detail != null))
		slots[i].set_marked(i == marked)
	if detail != null:
		detail.show_move(shown, cursor)
