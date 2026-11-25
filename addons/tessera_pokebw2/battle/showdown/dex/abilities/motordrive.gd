extends BattleAbility

func on_try_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if (((not JS.seq(target, source))) and ((JS.getp(move, "type") == "Electric"))):
		if not (JS.truthy(battle.boost({"spe": 1}))):
			battle.add("-immune", target, "[from] ability: Motor Drive")
		return JS.NULL
	return null
