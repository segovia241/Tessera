extends BattleItem

func on_source_modify_accuracy(battle: Variant, accuracy: Variant = null) -> Variant:
	if (JS.type_of(accuracy) == "number"):
		return battle.chainModify([4505, 4096])
	return null
