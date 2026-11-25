extends BattleMove

func condition__on_restart(battle: Variant) -> Variant:
	return JS.NULL

func condition__on_source_modify_damage(battle: Variant, damage: Variant = null, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if JS.truthy(JS.getp(JS.getp(move, "flags"), "minimize")):
		return battle.chainModify(2)
	return null

func condition__on_accuracy(battle: Variant, accuracy: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if JS.truthy(JS.getp(JS.getp(move, "flags"), "minimize")):
		return true
	return accuracy
