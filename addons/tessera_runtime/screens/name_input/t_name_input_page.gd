class_name TNameInputPage
extends Resource
## One page of the text entry keyboard: the characters of its keys, row by row. A game adds or
## changes pages by saving resources of this class and listing them on the screen's `pages`.

## The name the page is asked for by (`args.pages`, `args.page`).
@export var id: StringName = &""
## The text on the page's tab: a translation key or the text itself ("ABC").
@export var tab_label: String = ""
## The characters of each row of keys, one string per row. A space is a blank key.
@export var rows: PackedStringArray = PackedStringArray()
## The same rows while shift is on. Empty when the page has no shift key.
@export var shift_rows: PackedStringArray = PackedStringArray()
## Which of the screen's `boards` shows this page (`grid`, `qwerty`).
@export var layout: StringName = &"grid"


func has_shift() -> bool:
	return not shift_rows.is_empty()


func row(index: int, shifted: bool = false) -> String:
	var source: PackedStringArray = shift_rows if shifted and has_shift() else rows
	return source[index] if index >= 0 and index < source.size() else ""


func has_character(character: String) -> bool:
	for line: String in rows:
		if line.contains(character):
			return true
	for line: String in shift_rows:
		if line.contains(character):
			return true
	return false
