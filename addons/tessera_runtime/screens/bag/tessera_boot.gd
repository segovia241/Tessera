extends RefCounted

const SCENE: String = "res://addons/tessera_runtime/screens/bag/bag_screen.tscn"
const MENU_ORDER: int = 30


static func boot() -> void:
	TGameScreens.register(TBagScreen.SCREEN_ID, SCENE)
	TStartMenu.register(TBagScreen.SCREEN_ID, "BAG_TITLE", TBagScreen.SCREEN_ID, MENU_ORDER)
