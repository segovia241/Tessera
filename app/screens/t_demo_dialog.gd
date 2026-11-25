class_name TDemoDialog
extends TDialog
## Lists the demos the modules offer, with one button per scene to play.

signal play_requested(demo: Dictionary, scene: String)

var scene_buttons: Array[Button] = []


func _init(demos: Array[Dictionary] = []) -> void:
	super()
	title = "APP_DEMOS_TITLE"
	content.add_child(TUi.wrapped_label("APP_DEMOS_HINT", TTokens.CAPTION))
	for demo: Dictionary in demos:
		var box: VBoxContainer = TUi.vbox(6)
		box.add_child(TUi.label(String(demo.get("name", "")), TTokens.FIELD_LABEL))
		box.add_child(TUi.wrapped_label(String(demo.get("description", "")), TTokens.CAPTION))
		var row: HBoxContainer = TUi.hbox()
		for entry: Dictionary in demo.get("scenes", []):
			var b: Button = TUi.button(String(entry.get("name", "")), TTokens.PRIMARY_BUTTON, &"play")
			b.pressed.connect(func() -> void: play_requested.emit(demo, String(entry.get("scene", ""))))
			row.add_child(b)
			scene_buttons.append(b)
		box.add_child(row)
		content.add_child(box)
	add_action("UI_CLOSE", TTokens.FLAT_BUTTON, true)
