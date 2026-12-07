extends RefCounted

const SCENE: String = "res://addons/tessera_pokebw2/screens/link/bw2_link_screen.tscn"
const MENU_ORDER: int = 85


static func boot() -> void:
	TGameScreens.register(TBw2LinkScreen.SCREEN_ID, SCENE)
	var entry: TStartMenu.Entry = TStartMenu.register(TBw2LinkScreen.SCREEN_ID, "LINK_MENU_TITLE", TBw2LinkScreen.SCREEN_ID, MENU_ORDER)
	entry.visible_when = TBw2LinkScreen.available
	if TGameInput.default_buttons(TBw2LinkShortcut.ACTION).is_empty():
		TGameInput.register(TBw2LinkShortcut.ACTION, PackedInt32Array([TPad.L]))
	TBw2LinkShortcut.install()
