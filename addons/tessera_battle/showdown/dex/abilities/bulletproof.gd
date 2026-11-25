extends BattleAbility

func on_try_hit(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if JS.truthy(JS.getp(JS.getp(move, "flags"), "bullet")):
		battle.add("-immune", pokemon, "[from] ability: Bulletproof")
		return JS.NULL
	return null
