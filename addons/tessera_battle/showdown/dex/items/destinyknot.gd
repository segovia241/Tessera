extends BattleItem

func on_attract(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	battle.debug(("attract intercepted: " + JS.string(target) + " from " + JS.string(source)))
	if ((not (source)) or (JS.seq(source, target))):
		return null
	if not (JS.truthy(JS.getp(source.volatiles, "attract"))):
		source.addVolatile("attract", target)
	return null
