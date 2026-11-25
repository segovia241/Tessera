extends BattleMove

func on_try_hit(battle: Variant, target: Variant = null) -> Variant:
	if JS.seq(battle.activePerHalf, 1):
		return false
	return null

func condition__on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-singleturn", pokemon, "move: Spotlight")
	return null

func condition__on_foe_redirect_target(battle: Variant, target: Variant = null, source: Variant = null, source2: Variant = null, move: Variant = null) -> Variant:
	if battle.validTarget(JS.getp(battle.effectState, "target"), source, JS.getp(move, "target")):
		battle.debug("Spotlight redirected target of move")
		return JS.getp(battle.effectState, "target")
	return null
