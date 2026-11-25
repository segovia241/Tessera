extends BattleMove

func on_damage(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if (damage >= JS.to_num(target.hp)):
		return (target.hp - 1)
	return null
