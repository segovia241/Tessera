extends RefCounted

const SCENE: String = "res://addons/tessera_runtime/screens/name_input/name_input_screen.tscn"


static func boot() -> void:
	TGameScreens.register(TNameInputScreen.SCREEN_ID, SCENE)
	TNameInput.register()
	if TGameInput.default_buttons(TNameInputScreen.CASE_ACTION).is_empty():
		TGameInput.register(TNameInputScreen.CASE_ACTION, PackedInt32Array([TPad.R]))
