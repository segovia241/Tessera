extends BattleMove

func on_try(battle: Variant, source: Variant = null) -> Variant:
	return (not not (JS.truthy(battle.canSwitch(source.side))))
