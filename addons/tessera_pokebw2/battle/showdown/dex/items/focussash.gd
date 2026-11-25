extends BattleItem

func on_damage(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((((JS.seq(target.hp, target.maxhp)) and ((damage >= JS.to_num(target.hp))))) and (((null if JS.nullish(effect) else JS.getp(effect, "effectType")) == "Move"))):
		if target.useItem():
			return (target.hp - 1)
	return null
