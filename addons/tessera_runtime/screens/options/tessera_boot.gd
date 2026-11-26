extends RefCounted

const SCENE: String = "res://addons/tessera_runtime/screens/options/options_screen.tscn"
const MENU_ORDER: int = 90


static func boot() -> void:
	TSettings.ensure_builtin()
	TGameScreens.register(TOptionsScreen.SCREEN_ID, SCENE)
	TStartMenu.register(TOptionsScreen.SCREEN_ID, "OPTIONS_TITLE", TOptionsScreen.SCREEN_ID, MENU_ORDER)
