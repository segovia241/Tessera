class_name TMapHistory
extends RefCounted
## The map editor's undo and redo. An edit is the cells one action changed on one layer, with what
## they held before and after (null: empty). A stroke of the pencil is one edit.

## The cells one action changed.
class Edit:
	extends RefCounted
	var layer: TEditorMap.Layer = null
	var before: Dictionary[Vector2i, TTileCells.Tile] = {}
	var after: Dictionary[Vector2i, TTileCells.Tile] = {}
	var cells: Array[Vector2i] = []

	func is_empty() -> bool:
		return cells.is_empty()

const LIMIT: int = 200

var done: Array[Edit] = []
var undone: Array[Edit] = []
## How many edits were done when the map was last saved (-1: never matches again).
var saved_at: int = 0
var _open: Edit = null


## Starts an action on `layer`; `change` records its cells until `finish`.
func begin(layer: TEditorMap.Layer) -> void:
	_open = Edit.new()
	_open.layer = layer


## Sets a cell of the open action's layer, remembering what it held first. True when it changed.
func change(cell: Vector2i, tile: TTileCells.Tile) -> bool:
	if _open == null:
		return false
	var cells: TTileCells = _open.layer.cells
	var current: TTileCells.Tile = cells.get_tile(cell)
	if (current == null and tile == null) or (current != null and current.equals(tile)):
		return false
	if not _open.before.has(cell) and not _open.cells.has(cell):
		_open.before[cell] = current
		_open.cells.append(cell)
	_open.after[cell] = tile
	_put(cells, cell, tile)
	return true


## Ends the open action; keeps it when it changed something.
func finish() -> bool:
	var edit: Edit = _open
	_open = null
	if edit == null or edit.is_empty():
		return false
	done.append(edit)
	undone.clear()
	if done.size() > LIMIT:
		done.pop_front()
		saved_at -= 1
	return true


func can_undo() -> bool:
	return not done.is_empty()


func can_redo() -> bool:
	return not undone.is_empty()


## Undoes the last action; returns its layer (null when there was none).
func undo() -> TEditorMap.Layer:
	if done.is_empty():
		return null
	var edit: Edit = done.pop_back()
	for cell: Vector2i in edit.cells:
		_put(edit.layer.cells, cell, edit.before.get(cell))
	undone.append(edit)
	return edit.layer


func redo() -> TEditorMap.Layer:
	if undone.is_empty():
		return null
	var edit: Edit = undone.pop_back()
	for cell: Vector2i in edit.cells:
		_put(edit.layer.cells, cell, edit.after.get(cell))
	done.append(edit)
	return edit.layer


## Whether the map differs from its last save.
func is_dirty() -> bool:
	return done.size() != saved_at


func mark_saved() -> void:
	saved_at = done.size()


## The layers changed since the last save (what a save rewrites).
func changed_layers() -> Array[TEditorMap.Layer]:
	var out: Array[TEditorMap.Layer] = []
	for edit: Edit in done + undone:
		if not out.has(edit.layer):
			out.append(edit.layer)
	return out


static func _put(cells: TTileCells, cell: Vector2i, tile: TTileCells.Tile) -> void:
	if tile == null:
		cells.cells.erase(cell)
	else:
		cells.cells[cell] = tile
