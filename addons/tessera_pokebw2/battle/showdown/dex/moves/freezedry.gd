extends BattleMove

func on_effectiveness(battle: Variant, typeMod: Variant = null, target: Variant = null, type: Variant = null) -> Variant:
	if (type == "Water"):
		return 1
	return null
