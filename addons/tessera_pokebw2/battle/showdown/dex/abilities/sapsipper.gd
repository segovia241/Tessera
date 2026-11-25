extends BattleAbility

func on_try_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if (((not JS.seq(target, source))) and ((JS.getp(move, "type") == "Grass"))):
		if not (JS.truthy(battle.boost({"atk": 1}))):
			battle.add("-immune", target, "[from] ability: Sap Sipper")
		return JS.NULL
	return null

func on_ally_try_hit_side(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if ((JS.seq(source, JS.getp(battle.effectState, "target"))) or (not (target.isAlly(source)))):
		return null
	if (JS.getp(move, "type") == "Grass"):
		battle.boost({"atk": 1}, JS.getp(battle.effectState, "target"))
	return null
