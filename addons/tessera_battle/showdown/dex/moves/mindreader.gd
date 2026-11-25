extends BattleMove

func on_try_hit(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	if JS.truthy(JS.getp(source.volatiles, "lockon")):
		return false
	return null

func on_hit(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	source.addVolatile("lockon", target)
	battle.add("-activate", source, "move: Mind Reader", ("[of] " + JS.string(target)))
	return null
