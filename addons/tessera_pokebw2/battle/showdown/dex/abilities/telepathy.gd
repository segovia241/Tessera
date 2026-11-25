extends BattleAbility

func on_try_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if (((((not JS.seq(target, source))) and (target.isAlly(source)))) and ((not (JS.getp(move, "category") == "Status")))):
		battle.add("-activate", target, "ability: Telepathy")
		return JS.NULL
	return null
