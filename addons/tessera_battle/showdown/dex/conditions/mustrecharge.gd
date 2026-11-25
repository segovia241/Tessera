extends BattleCondition

func on_before_move(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("cant", pokemon, "recharge")
	pokemon.removeVolatile("mustrecharge")
	pokemon.removeVolatile("truant")
	return JS.NULL

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-mustrecharge", pokemon)
	return null
