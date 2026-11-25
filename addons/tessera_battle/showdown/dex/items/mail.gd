extends BattleItem

func on_take_item(battle: Variant, item: Variant = null, source: Variant = null) -> Variant:
	if not (JS.truthy(battle.activeMove)):
		return false
	if (((((not JS.seq(JS.getp(battle.activeMove, "id"), "knockoff"))) and ((not JS.seq(JS.getp(battle.activeMove, "id"), "thief"))))) and ((not JS.seq(JS.getp(battle.activeMove, "id"), "covet")))):
		return false
	return null
