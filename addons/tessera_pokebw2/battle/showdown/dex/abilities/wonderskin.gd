extends BattleAbility

func on_modify_accuracy(battle: Variant, accuracy: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if (((JS.getp(move, "category") == "Status")) and ((JS.type_of(accuracy) == "number"))):
		battle.debug("Wonder Skin - setting accuracy to 50")
		return 50
	return null
