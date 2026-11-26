extends RefCounted

const SCENE: String = "res://addons/tessera_pokebw2/screens/place_name/bw2_place_name_popup.tscn"


static func boot() -> void:
	TGameScreens.register(TPlaceName.SCREEN_ID, SCENE)
