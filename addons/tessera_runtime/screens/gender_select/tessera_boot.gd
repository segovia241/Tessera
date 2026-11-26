extends RefCounted

const SCENE: String = "res://addons/tessera_runtime/screens/gender_select/gender_select_screen.tscn"


static func boot() -> void:
	TGameScreens.register(TGenderSelectScreen.SCREEN_ID, SCENE)
