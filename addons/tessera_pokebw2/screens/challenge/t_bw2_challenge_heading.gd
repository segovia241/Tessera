class_name TBw2ChallengeHeading
extends Control
## The heading of one section of rules when the New Game rules screen shows them all in one list
## (`TBw2ChallengeScreen.heading_scene`). The design is the heading's scene.

@export var title_label: Label


func show_section(text: String) -> void:
	if title_label != null:
		title_label.text = text
