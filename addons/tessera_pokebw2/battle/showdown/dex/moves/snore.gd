extends BattleMove

func on_try(battle: Variant, source: Variant = null) -> Variant:
	return ((JS.seq(source.status, "slp")) or (source.hasAbility("comatose")))
