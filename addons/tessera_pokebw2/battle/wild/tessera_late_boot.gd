extends RefCounted

const SCREEN_ID: StringName = &"battle"
const SCREEN_SCENE: String = "res://addons/tessera_pokebw2/screens/battle/bw2_battle_screen.tscn"


static func boot() -> void:
	TShowdownEngine.release_on_quit()
	TGameScreens.register(SCREEN_ID, SCREEN_SCENE)
	TBw2HealPoint.register_script()
	TGameLoading.register_task(TBw2WildBattle.warm_simulator)
