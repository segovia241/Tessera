extends RefCounted


static func boot() -> void:
	TGameScreens.register(TStartMenu.SCREEN_ID, "res://addons/tessera_runtime/screens/start_menu/start_menu_screen.tscn")
