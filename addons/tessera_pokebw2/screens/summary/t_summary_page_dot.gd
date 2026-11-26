class_name TSummaryPageDot
extends BaseButton
## One mark of the summary's page indicator; `current_mark` shows on the page being viewed.

@export var current_mark: Control


func set_current(value: bool) -> void:
	if current_mark != null:
		current_mark.visible = value
