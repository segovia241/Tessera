extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func base_power_callback(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if JS.includes(["grasspledge", "waterpledge"], JS.getp(move, "sourceEffect")):
		battle.add("-combine")
		return 150
	return JS.getp(move, "basePower")

func on_prepare_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	var _it1: Variant = battle.queue.list
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var action: Variant = _it1[_i2]
		_i2 += 1
		if ((((((((not (JS.truthy(JS.getp(action, "move")))) or (not ((null if JS.nullish(JS.getp(action, "pokemon")) else JS.getp(action, "pokemon").isActive))))) or (JS.getp(action, "pokemon").fainted))) or (JS.getp(action, "maxMove")))) or (JS.getp(action, "zmove"))):
			continue
		if ((JS.getp(action, "pokemon").isAlly(source)) and (JS.includes(["grasspledge", "waterpledge"], JS.getp(JS.getp(action, "move"), "id")))):
			battle.queue.prioritizeAction(action, move)
			battle.add("-waiting", source, JS.getp(action, "pokemon"))
			return JS.NULL
	return null

func on_modify_move(battle: Variant, move: Variant = null) -> Variant:
	if (JS.getp(move, "sourceEffect") == "waterpledge"):
		JS.setp(move, "type", "Water")
		JS.setp(move, "forceSTAB", true)
		JS.setp(move, "self", {"sideCondition": "waterpledge"})
	if (JS.getp(move, "sourceEffect") == "grasspledge"):
		JS.setp(move, "type", "Fire")
		JS.setp(move, "forceSTAB", true)
		JS.setp(move, "sideCondition", "firepledge")
	return null

func condition__on_side_start(battle: Variant, targetSide: Variant = null) -> Variant:
	battle.add("-sidestart", targetSide, "Fire Pledge")
	return null

func condition__on_residual(battle: Variant, pokemon: Variant = null) -> Variant:
	if not (pokemon.hasType("Fire")):
		battle.damage(JS.div(pokemon.baseMaxhp, 8), pokemon)
	return null

func condition__on_side_end(battle: Variant, targetSide: Variant = null) -> Variant:
	battle.add("-sideend", targetSide, "Fire Pledge")
	return null
