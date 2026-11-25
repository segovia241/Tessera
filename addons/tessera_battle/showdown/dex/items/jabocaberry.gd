extends BattleItem

func on_damaging_hit(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if (((((((JS.getp(move, "category") == "Physical")) and (JS.truthy(source.hp)))) and (source.isActive))) and (not (source.hasAbility("magicguard")))):
		if target.eatItem():
			battle.damage(JS.div(source.baseMaxhp, ((4 if target.hasAbility("ripen") else 8))), source, target)
	return null

func on_eat(battle: Variant) -> Variant:
	pass
	return null
