extends BattleAbility

func on_try_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if (((JS.getp(move, "category") == "Status")) and ((not JS.seq(target, source)))):
		battle.add("-immune", target, "[from] ability: Good as Gold")
		return JS.NULL
	return null
