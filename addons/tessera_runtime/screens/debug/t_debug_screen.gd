class_name TDebugScreen
extends TCursorScreen
## The debug menu (screen id `debug`): the entries of `TDebugMenu` by section, or the entries of a
## submenu when opened with `args.menu`. Choosing an entry runs it and shows the text it returns.

## Shows the title; a submenu shows the name of its entry.
@export var title_label: Label
## Where the section headers and the entries are added.
@export var rows: Container
## Shows what the last entry returned.
@export var status_label: Label
## Closes the screen.
@export var back_button: BaseButton
## The header of a section; its root is a `TDebugSectionHeader`.
@export var section_scene: PackedScene
## One entry; its root is a `TDebugEntryRow`.
@export var entry_scene: PackedScene
## Shown while the back button is selected; with it the screen draws no cursor over the button.
@export var back_selected_frame: CanvasItem

var menu: TDebugMenu.Entry = null
var entry_rows: Array[TDebugEntryRow] = []


func _opened() -> void:
	TGameBoot.ensure()
	if not TDebugMenu.available():
		close.call_deferred()
		return
	menu = args.get(TDebugMenu.ARG_MENU) as TDebugMenu.Entry
	if back_button != null:
		back_button.pressed.connect(close)
	if status_label != null:
		status_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		status_label.text = ""
	rebuild()


func _resumed(_child: TGameScreen, _child_result: Variant) -> void:
	if menu == null:
		refresh()
		return
	var keep: int = selected
	rebuild()
	if not items.is_empty():
		select(clampi(keep, 0, items.size() - 1))


## Builds the headers and entries again.
func rebuild() -> void:
	if title_label != null and menu != null:
		title_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		title_label.text = menu.text()
	entry_rows.clear()
	var list: Array[Control] = []
	if rows != null:
		for child: Node in rows.get_children():
			rows.remove_child(child)
			child.queue_free()
		var shown: Array[TDebugMenu.Entry] = menu.children() if menu != null else TDebugMenu.entries()
		for section: String in TDebugMenu.sections_of(shown):
			_add_header(section)
			for entry: TDebugMenu.Entry in shown:
				if entry.section != section or not entry.is_visible():
					continue
				var row: TDebugEntryRow = _add_row(entry)
				if row != null:
					entry_rows.append(row)
					list.append(row)
	if back_button != null:
		list.append(back_button)
	set_items(list, 0)


func refresh() -> void:
	for row: TDebugEntryRow in entry_rows:
		row.refresh()


func row_of(id: StringName) -> TDebugEntryRow:
	for row: TDebugEntryRow in entry_rows:
		if row.entry != null and row.entry.id == id:
			return row
	return null


## Runs an entry: opens its submenu, or calls its action and shows what it returns.
func run(entry: TDebugMenu.Entry) -> void:
	if entry.is_menu():
		open(TDebugMenu.SCREEN_ID, {TDebugMenu.ARG_MENU: entry})
		return
	if not entry.action.is_valid():
		return
	var out: Variant = entry.action.call()
	if is_closing or not is_inside_tree():
		return
	if status_label != null:
		status_label.text = out if out is String else ""
	refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and menu != null and title_label != null and is_node_ready():
		title_label.text = menu.text()


func _item_selected(item: Control, on: bool) -> void:
	var row: TDebugEntryRow = item as TDebugEntryRow
	if row != null:
		row.set_selected(on)
	elif item == back_button and back_selected_frame != null:
		back_selected_frame.visible = on


func _shows_cursor(item: Control) -> bool:
	var row: TDebugEntryRow = item as TDebugEntryRow
	if row != null:
		return row.selected_frame == null
	return not (item == back_button and back_selected_frame != null)


func _item_activate(item: Control) -> void:
	var row: TDebugEntryRow = item as TDebugEntryRow
	if row != null:
		row.choose()
		return
	super._item_activate(item)


func _add_header(section: String) -> void:
	if section.is_empty() or section_scene == null:
		return
	var header: TDebugSectionHeader = section_scene.instantiate() as TDebugSectionHeader
	if header == null:
		return
	rows.add_child(header)
	header.setup(section)


func _add_row(entry: TDebugMenu.Entry) -> TDebugEntryRow:
	var row: TDebugEntryRow = entry_scene.instantiate() as TDebugEntryRow if entry_scene != null else null
	if row == null:
		return null
	rows.add_child(row)
	row.setup(entry)
	row.chosen.connect(run)
	return row
