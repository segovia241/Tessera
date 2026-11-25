extends BattleMove

func on_try_move(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if pokemon.hasType("Electric"):
		return null
	battle.add("-fail", pokemon, "move: Double Shock")
	battle.attrLastMove("[still]")
	return JS.NULL

func self__on_hit(battle: Variant, pokemon: Variant = null) -> Variant:
	var _f1: Variant = func(type: Variant = null) -> Variant:
		return ("???" if (type == "Electric") else type)
	pokemon.setType(JS.map(pokemon.getTypes(true), _f1))
	battle.add("-start", pokemon, "typechange", JS.join(pokemon.getTypes(), "/"), "[from] move: Double Shock")
	return null
