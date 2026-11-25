extends BattleItem

func on_damage(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((((battle.randomChance(1, 10)) and ((damage >= JS.to_num(target.hp))))) and (((null if JS.nullish(effect) else JS.getp(effect, "effectType")) == "Move"))):
		battle.add("-activate", target, "item: Focus Band")
		return (target.hp - 1)
	return null
