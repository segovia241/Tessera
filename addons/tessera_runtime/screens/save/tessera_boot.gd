extends RefCounted

const SCENE: String = "res://addons/tessera_runtime/screens/save/save_screen.tscn"
const MENU_ORDER: int = 80


static func boot() -> void:
	TGameScreens.register(TSaveScreen.SCREEN_ID, SCENE)
	TStartMenu.register(TSaveScreen.SCREEN_ID, "SAVE_MENU_TITLE", TSaveScreen.SCREEN_ID, MENU_ORDER)
