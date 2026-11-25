extends BattleMove

func condition__on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-singleturn", pokemon, "Snatch")
	return null

func condition__on_any_prepare_hit(battle: Variant, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	var snatchUser: Variant = JS.getp(battle.effectState, "source")
	if JS.truthy(JS.call_method(snatchUser, "isSkyDropped", [])):
		return null
	if ((((((((not (JS.truthy(move))) or (JS.getp(move, "isZ")))) or (JS.getp(move, "isMax")))) or (not (JS.truthy(JS.getp(JS.getp(move, "flags"), "snatch")))))) or ((JS.getp(move, "sourceEffect") == "snatch"))):
		return null
	JS.call_method(snatchUser, "removeVolatile", ["snatch"])
	battle.add("-activate", snatchUser, "move: Snatch", ("[of] " + JS.string(source)))
	battle.actions.useMove(JS.getp(move, "id"), snatchUser)
	return JS.NULL
