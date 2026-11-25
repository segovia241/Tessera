extends BattleMove

func condition__on_start(battle: Variant, target: Variant = null) -> Variant:
	battle.add("-singleturn", target, "Powder")
	return null

func condition__on_try_move(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if (JS.getp(move, "type") == "Fire"):
		battle.add("-activate", pokemon, "move: Powder", ("[move] " + JS.getp(move, "name")))
		battle.damage(JS.call_fn(battle.clampIntRange, battle, [JS.round_(JS.div(pokemon.maxhp, 4)), 1]))
		battle.attrLastMove("[still]")
		return false
	return null
