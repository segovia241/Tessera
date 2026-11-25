extends BattleItem

func on_try_heal(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	var heals: Variant = ["drain", "leechseed", "ingrain", "aquaring", "strengthsap"]
	if JS.includes(heals, JS.getp(effect, "id")):
		return battle.chainModify([5324, 4096])
	return null
