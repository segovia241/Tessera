extends BattleMove

func condition__on_start(battle: Variant, target: Variant = null) -> Variant:
	if target.terastallized:
		if target.hasType("Flying"):
			battle.add("-hint", "If a Terastallized Pokemon uses Roost, it remains Flying-type.")
		return false
	battle.add("-singleturn", target, "move: Roost")
	return null

func condition__on_type(battle: Variant, types: Variant = null, pokemon: Variant = null) -> Variant:
	JS.setp(battle.effectState, "typeWas", types)
	var _f1: Variant = func(type: Variant = null) -> Variant:
		return (not (type == "Flying"))
	return JS.filter(types, _f1)
