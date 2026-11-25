extends BattleAbility

func on_source_modify_accuracy(battle: Variant, accuracy: Variant = null) -> Variant:
	if (not (JS.type_of(accuracy) == "number")):
		return null
	battle.debug("compoundeyes - enhancing accuracy")
	return battle.chainModify([5325, 4096])
