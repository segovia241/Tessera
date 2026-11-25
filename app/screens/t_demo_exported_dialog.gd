class_name TDemoExportedDialog
extends TDialog
## Shown where Tessera cannot start another Godot process (Android, iOS, an exported app): the demo was
## copied as a project of its own, with the chosen map as its main scene, and the steps to play it from
## the Godot project manager.

var path_label: Label
var copy_button: Button


func _init(project_path: String = "") -> void:
	super()
	title = "APP_DEMOS_EXPORTED_TITLE"
	content.add_child(TUi.wrapped_label("APP_DEMOS_EXPORTED_MESSAGE", TTokens.SECONDARY_TEXT))
	path_label = TUi.wrapped_label(project_path, TTokens.BODY_STRONG)
	path_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	content.add_child(path_label)
	content.add_child(TUi.wrapped_label("APP_DEMOS_EXPORTED_STEPS", TTokens.SECONDARY_TEXT))
	copy_button = add_action("APP_DEMOS_COPY_PATH", TTokens.FLAT_BUTTON)
	copy_button.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(project_path)
		TToast.show_message(self, tr("APP_DEMOS_PATH_COPIED")))
	add_action("UI_CLOSE", TTokens.PRIMARY_BUTTON, true)
