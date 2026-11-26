class_name TDebugEntryRow
extends Control
## One entry of the debug menu: its title, its current state when it has one, and a mark when it
## opens a submenu.

signal chosen(entry: TDebugMenu.Entry)

## Pressed to run the entry (usually covers the row).
@export var button: BaseButton
## Shows the entry's name.
@export var title_label: Label
## Shows the entry's state (on, off, the current language).
@export var status_label: Label
## Shown only for entries that open a submenu.
@export var submenu_mark: Control

var entry: TDebugMenu.Entry = null


func _ready() -> void:
	if button != null:
		button.pressed.connect(choose)


func setup(shown: TDebugMenu.Entry) -> void:
	entry = shown
	if submenu_mark != null:
		submenu_mark.visible = shown.is_menu()
	refresh()


func refresh() -> void:
	if entry == null:
		return
	if title_label != null:
		title_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		title_label.text = entry.text()
	if status_label != null:
		status_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		status_label.text = entry.status_text()


func choose() -> void:
	if entry != null:
		chosen.emit(entry)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and entry != null and is_node_ready():
		refresh()
