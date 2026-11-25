extends BattleMove

func on_try_immunity(battle: Variant, target: Variant = null) -> Variant:
	return ((JS.seq(target.status, "slp")) or (target.hasAbility("comatose")))
