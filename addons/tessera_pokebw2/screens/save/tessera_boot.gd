extends RefCounted

const SCENE: String = "res://addons/tessera_pokebw2/screens/save/bw2_save_screen.tscn"


static func boot() -> void:
	TGameScreens.register(TSaveScreen.SCREEN_ID, SCENE)
