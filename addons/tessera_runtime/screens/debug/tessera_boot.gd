extends RefCounted

const SCENE: String = "res://addons/tessera_runtime/screens/debug/debug_screen.tscn"
const MENU_ORDER: int = 100


static func boot() -> void:
	TGameScreens.register(TDebugMenu.SCREEN_ID, SCENE)
	TDebugBuiltin.register()
	var entry: TStartMenu.Entry = TStartMenu.register(TDebugMenu.SCREEN_ID, "DEBUG_TITLE", TDebugMenu.SCREEN_ID, MENU_ORDER)
	entry.visible_when = TDebugMenu.available
	if TDebugMenu.available():
		TDebugMenu.install()
