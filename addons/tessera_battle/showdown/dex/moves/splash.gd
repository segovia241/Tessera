extends BattleMove

func on_try(battle: Variant, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if battle.field.getPseudoWeather("Gravity"):
		battle.add("cant", source, "move: Gravity", move)
		return JS.NULL
	return null

func on_try_hit(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	battle.add("-nothing")
	return null
