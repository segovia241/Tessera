extends RefCounted

const SCENE: String = "res://addons/tessera_pokebw2/screens/start_menu/bw2_start_menu_screen.tscn"


static func boot() -> void:
	TGameScreens.register(TStartMenu.SCREEN_ID, SCENE)
