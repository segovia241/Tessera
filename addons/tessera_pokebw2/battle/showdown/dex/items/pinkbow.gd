extends BattleItem

func on_base_power(battle: Variant, basePower: Variant = null, user: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if (JS.getp(move, "type") == "Normal"):
		return (basePower * 1.1)
	return null
