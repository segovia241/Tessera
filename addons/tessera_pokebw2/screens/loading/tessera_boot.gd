extends RefCounted

const SCENE: String = "res://addons/tessera_pokebw2/screens/loading/bw2_loading_screen.tscn"


static func boot() -> void:
	TGameScreens.register(TGameLoading.SCREEN_ID, SCENE)
