extends BattleAbility

func on_try_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if (((not JS.seq(target, source))) and ((JS.getp(move, "type") == "Fire"))):
		if not (JS.truthy(battle.boost({"def": 2}))):
			battle.add("-immune", target, "[from] ability: Well-Baked Body")
		return JS.NULL
	return null
