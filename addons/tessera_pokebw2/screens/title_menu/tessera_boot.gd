extends RefCounted

const SCENE: String = "res://addons/tessera_pokebw2/screens/title_menu/bw2_title_menu_screen.tscn"
const PREVIEW_SCENE: String = "res://addons/tessera_pokebw2/screens/title_menu/bw2_state_save_preview.tscn"


static func boot() -> void:
	TGameScreens.register(TTitleMenu.SCREEN_ID, SCENE)
	TSavePreviews.register(TStateSavePreview.PREVIEW_ID, PREVIEW_SCENE, 0)
