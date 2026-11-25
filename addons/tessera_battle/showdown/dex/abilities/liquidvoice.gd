extends BattleAbility

func on_modify_type(battle: Variant, move: Variant = null, pokemon: Variant = null) -> Variant:
	if ((JS.truthy(JS.getp(JS.getp(move, "flags"), "sound"))) and (not (JS.truthy(JS.getp(pokemon.volatiles, "dynamax"))))):
		JS.setp(move, "type", "Water")
	return null
