extends RefCounted

const SCENE: String = "res://addons/tessera_runtime/screens/title/title_screen.tscn"


static func boot() -> void:
	TGameScreens.register(TTitleScreen.SCREEN_ID, SCENE)
