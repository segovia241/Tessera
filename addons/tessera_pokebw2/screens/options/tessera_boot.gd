extends RefCounted

const SCENE: String = "res://addons/tessera_pokebw2/screens/options/bw2_options_screen.tscn"


static func boot() -> void:
	TGameScreens.register(TOptionsScreen.SCREEN_ID, SCENE)
