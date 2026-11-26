extends RefCounted

const SCENE: String = "res://addons/tessera_pokebw2/screens/gender_select/bw2_gender_select_screen.tscn"


static func boot() -> void:
	TGameScreens.register(TGenderSelectScreen.SCREEN_ID, SCENE)
