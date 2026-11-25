class_name TDemoDialog
extends TDialog
## Lists the demos the modules offer. Each scene has a button that plays it inside Tessera when the
## module ships a playable copy (`play`), and each demo can also be opened as a project of its own.

signal play_requested(demo: Dictionary, scene: Dictionary)
signal project_requested(demo: Dictionary, scene: Dictionary)

var scene_buttons: Array[Button] = []
var project_buttons: Array[Button] = []


func _init(demos: Array[Dictionary] = []) -> void:
	super()
	title = "APP_DEMOS_TITLE"
	content.add_child(TUi.wrapped_label("APP_DEMOS_HINT", TTokens.CAPTION))
	for demo: Dictionary in demos:
		var box: VBoxContainer = TUi.vbox(6)
		box.add_child(TUi.label(String(demo.get("name", "")), TTokens.FIELD_LABEL))
		box.add_child(TUi.wrapped_label(String(demo.get("description", "")), TTokens.CAPTION))
		var row: HFlowContainer = HFlowContainer.new()
		row.add_theme_constant_override(&"h_separation", TTokens.SPACE_S)
		row.add_theme_constant_override(&"v_separation", TTokens.SPACE_S)
		var scenes: Array = demo.get("scenes", [])
		for entry: Dictionary in scenes:
			var b: Button = TUi.button(String(entry.get("name", "")), TTokens.PRIMARY_BUTTON, &"play")
			b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			if entry.has("play"):
				b.pressed.connect(func() -> void: play_requested.emit(demo, entry))
			else:
				b.pressed.connect(func() -> void: project_requested.emit(demo, entry))
			row.add_child(b)
			scene_buttons.append(b)
		box.add_child(row)
		if not scenes.is_empty():
			var project: Button = TUi.button("APP_DEMOS_OPEN_PROJECT", TTokens.FLAT_BUTTON, &"folder")
			project.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			project.pressed.connect(func() -> void: project_requested.emit(demo, scenes[0]))
			box.add_child(project)
			project_buttons.append(project)
		content.add_child(box)
	add_action("UI_CLOSE", TTokens.FLAT_BUTTON, true)
