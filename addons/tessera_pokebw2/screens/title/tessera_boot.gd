extends RefCounted

const SCENE: String = "res://addons/tessera_pokebw2/screens/title/emerald_title_screen.tscn"


static func boot() -> void:
	TGameScreens.register(TTitleScreen.SCREEN_ID, SCENE)
