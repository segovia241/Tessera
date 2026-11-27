class_name TMapHistory
extends RefCounted
## The map editor's undo and redo. An edit is the cells one action changed on one layer, with what
## they held before and after (null: empty), or the map's events before and after an action on them.
## A stroke of the pencil is one edit.

## The cells one action changed.
class Edit:
	extends RefCounted
	var layer: TEditorMap.Layer = null
	var before: Dictionary[Vector2i, TTileCells.Tile] = {}
	var after: Dictionary[Vector2i, TTileCells.Tile] = {}
	var cells: Array[Vector2i] = []
	var events_before: Array[TMapEvent] = []
	var events_after: Array[TMapEvent] = []
	var is_events: bool = false
	## Edits with the same group number above 0 are undone and redone together.
	var group: int = 0

	func is_empty() -> bool:
		return cells.is_empty() and not is_events

const LIMIT: int = 200

## The map the event edits restore (weak: the map owns the history).
var map_ref: WeakRef = null
var done: Array[Edit] = []
var undone: Array[Edit] = []
## How many edits were done when the map was last saved (-1: never matches again).
var saved_at: int = 0
var _open: Edit = null
var _group: int = 0
var _groups_made: int = 0


## Starts a group: the actions until `end_group` are one undo step.
func begin_group() -> void:
	_groups_made += 1
	_group = _groups_made


func end_group() -> void:
	_group = 0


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


## Keeps an action on the events: what they were before and after it.
func record_events(before: Array[TMapEvent], after: Array[TMapEvent]) -> void:
	var edit: Edit = Edit.new()
	edit.is_events = true
	edit.events_before = before
	edit.events_after = after
	_push(edit)


## Ends the open action; keeps it when it changed something.
func finish() -> bool:
	var edit: Edit = _open
	_open = null
	if edit == null or edit.is_empty():
		return false
	_push(edit)
	return true


func _push(edit: Edit) -> void:
	edit.group = _group
	done.append(edit)
	undone.clear()
	if done.size() > LIMIT:
		done.pop_front()
		saved_at -= 1


func can_undo() -> bool:
	return not done.is_empty()


func can_redo() -> bool:
	return not undone.is_empty()


## Undoes the last action; returns it (null when there was none).
func undo() -> Edit:
	if done.is_empty():
		return null
	var edit: Edit = done.pop_back()
	if edit.is_events:
		_restore(edit.events_before)
	for cell: Vector2i in edit.cells:
		_put(edit.layer.cells, cell, edit.before.get(cell))
	undone.append(edit)
	if edit.group > 0 and not done.is_empty() and done[done.size() - 1].group == edit.group:
		undo()
	return edit


func redo() -> Edit:
	if undone.is_empty():
		return null
	var edit: Edit = undone.pop_back()
	if edit.is_events:
		_restore(edit.events_after)
	for cell: Vector2i in edit.cells:
		_put(edit.layer.cells, cell, edit.after.get(cell))
	done.append(edit)
	if edit.group > 0 and not undone.is_empty() and undone[undone.size() - 1].group == edit.group:
		redo()
	return edit


## Whether an action on the events was done or undone since the last save.
func events_changed() -> bool:
	for edit: Edit in done + undone:
		if edit.is_events:
			return true
	return false


func _restore(events: Array[TMapEvent]) -> void:
	var map: TEditorMap = map_ref.get_ref() as TEditorMap if map_ref != null else null
	if map == null:
		return
	map.events.clear()
	for event: TMapEvent in events:
		map.events.append(event.copy())


## Whether the map differs from its last save.
func is_dirty() -> bool:
	return done.size() != saved_at


func mark_saved() -> void:
	saved_at = done.size()


## The layers changed since the last save (what a save rewrites).
func changed_layers() -> Array[TEditorMap.Layer]:
	var out: Array[TEditorMap.Layer] = []
	for edit: Edit in done + undone:
		if edit.layer != null and not out.has(edit.layer):
			out.append(edit.layer)
	return out


static func _put(cells: TTileCells, cell: Vector2i, tile: TTileCells.Tile) -> void:
	if tile == null:
		cells.cells.erase(cell)
	else:
		cells.cells[cell] = tile
