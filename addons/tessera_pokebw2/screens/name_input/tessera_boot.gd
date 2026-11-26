extends RefCounted

const SCENE: String = "res://addons/tessera_pokebw2/screens/name_input/bw2_name_input_screen.tscn"


static func boot() -> void:
	TGameScreens.register(TNameInputScreen.SCREEN_ID, SCENE)
	TBw2NameInput.register()
