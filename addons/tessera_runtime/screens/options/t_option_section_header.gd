class_name TOptionSectionHeader
extends Control
## The header of a section on the options screen.

## Shows the section's name.
@export var title_label: Label


func setup(section: TSettings.OptionSection) -> void:
	if title_label != null:
		title_label.text = section.title_key
