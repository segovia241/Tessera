extends RefCounted

const SCENE: String = "res://addons/tessera_runtime/screens/name_input/name_input_screen.tscn"


static func boot() -> void:
	TGameScreens.register(TNameInputScreen.SCREEN_ID, SCENE)
