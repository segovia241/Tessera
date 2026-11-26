extends RefCounted

const SCENE: String = "res://addons/tessera_runtime/screens/title_menu/title_menu_screen.tscn"
const PREVIEW_SCENE: String = "res://addons/tessera_runtime/screens/title_menu/state_save_preview.tscn"
const PREVIEW_ORDER: int = 0


static func boot() -> void:
	TGameScreens.register(TTitleMenu.SCREEN_ID, SCENE)
	TTitleMenu.register_builtin()
	TSavePreviews.register(TStateSavePreview.PREVIEW_ID, PREVIEW_SCENE, PREVIEW_ORDER)
