extends BattleItem

func on_base_power(battle: Variant, basePower: Variant = null, user: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if JS.getp(user.baseSpecies, "name").begins_with("Ogerpon-Hearthflame"):
		return battle.chainModify([4915, 4096])
	return null

func on_take_item(battle: Variant, item: Variant = null, source: Variant = null) -> Variant:
	if (JS.getp(source.baseSpecies, "baseSpecies") == "Ogerpon"):
		return false
	return true
