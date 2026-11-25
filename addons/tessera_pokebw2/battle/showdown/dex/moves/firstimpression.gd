extends BattleMove

func on_try(battle: Variant, source: Variant = null) -> Variant:
	if (JS.to_num(source.activeMoveActions) > 1):
		battle.hint("First Impression only works on your first turn out.")
		return false
	return null
