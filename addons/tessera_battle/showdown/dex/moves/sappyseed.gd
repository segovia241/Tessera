extends BattleMove

func on_hit(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	if target.hasType("Grass"):
		return JS.NULL
	target.addVolatile("leechseed", source)
	return null
