extends BattleMove

func condition__on_side_start(battle: Variant, side: Variant = null) -> Variant:
	battle.add("-sidestart", side, "move: Stealth Rock")
	return null

func condition__on_switch_in(battle: Variant, pokemon: Variant = null) -> Variant:
	if pokemon.hasItem("heavydutyboots"):
		return null
	var typeMod: Variant = JS.call_fn(battle.clampIntRange, battle, [pokemon.runEffectiveness(battle.dex.getActiveMove("stealthrock")), -6, 6])
	battle.damage(JS.div((pokemon.maxhp * (JS.num(pow(2, typeMod)))), 8))
	return null
