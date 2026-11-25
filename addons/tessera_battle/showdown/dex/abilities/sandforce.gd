extends BattleAbility

func on_base_power(battle: Variant, basePower: Variant = null, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if battle.field.isWeather("sandstorm"):
		if (((((JS.getp(move, "type") == "Rock")) or ((JS.getp(move, "type") == "Ground")))) or ((JS.getp(move, "type") == "Steel"))):
			battle.debug("Sand Force boost")
			return battle.chainModify([5325, 4096])
	return null

func on_immunity(battle: Variant, type: Variant = null, pokemon: Variant = null) -> Variant:
	if (type == "sandstorm"):
		return false
	return null
