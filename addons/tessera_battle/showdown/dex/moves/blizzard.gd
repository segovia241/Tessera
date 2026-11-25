extends BattleMove

func on_modify_move(battle: Variant, move: Variant = null) -> Variant:
	if battle.field.isWeather(["hail", "snowscape"]):
		JS.setp(move, "accuracy", true)
	return null
