extends BattleAbility

func on_modify_atk(battle: Variant, atk: Variant = null) -> Variant:
	return battle.modify(atk, 1.5)

func on_source_modify_accuracy(battle: Variant, accuracy: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if (((JS.getp(move, "category") == "Physical")) and ((JS.type_of(accuracy) == "number"))):
		return battle.chainModify([3277, 4096])
	return null
