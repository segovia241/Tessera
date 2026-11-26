extends RefCounted

const SCENE: String = "res://addons/tessera_pokebw2/screens/debug/bw2_debug_screen.tscn"


static func boot() -> void:
	TGameScreens.register(TDebugMenu.SCREEN_ID, SCENE)
