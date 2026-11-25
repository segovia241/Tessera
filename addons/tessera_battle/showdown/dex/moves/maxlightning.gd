extends BattleMove

func self__on_hit(battle: Variant, source: Variant = null) -> Variant:
	if not (JS.truthy(JS.getp(source.volatiles, "dynamax"))):
		return null
	battle.field.setTerrain("electricterrain")
	return null
