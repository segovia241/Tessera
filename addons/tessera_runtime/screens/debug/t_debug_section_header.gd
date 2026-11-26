class_name TDebugSectionHeader
extends Control
## The header of a section of the debug menu.

## Shows the section's name.
@export var title_label: Label


func setup(title_key: String) -> void:
	if title_label != null:
		title_label.text = title_key
