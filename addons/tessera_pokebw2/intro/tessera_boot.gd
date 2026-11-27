extends RefCounted

const SCENE: String = "res://addons/tessera_pokebw2/intro/bw2_intro_screen.tscn"


static func boot() -> void:
	TGameScreens.register(TBw2IntroScreen.SCREEN_ID, SCENE)
	TBw2PlayerLook.register()
	TBw2Truck.register()
