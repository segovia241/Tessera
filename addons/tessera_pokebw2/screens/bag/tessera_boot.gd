extends RefCounted

const SCENE: String = "res://addons/tessera_pokebw2/screens/bag/bw2_bag_screen.tscn"


static func boot() -> void:
	TGameScreens.register(TBagScreen.SCREEN_ID, SCENE)
