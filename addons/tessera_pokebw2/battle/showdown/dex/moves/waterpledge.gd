extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func base_power_callback(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if JS.includes(["firepledge", "grasspledge"], JS.getp(move, "sourceEffect")):
		battle.add("-combine")
		return 150
	return JS.getp(move, "basePower")

func on_prepare_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	var _it1: Variant = JS.iter(battle.queue)
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var action: Variant = _it1[_i2]
		_i2 += 1
		if (not (JS.getp(action, "choice") == "move")):
			continue
		var otherMove: Variant = JS.getp(action, "move")
		var otherMoveUser: Variant = JS.getp(action, "pokemon")
		if ((((((((((not (JS.truthy(otherMove))) or (not (JS.getp(action, "pokemon"))))) or (not (otherMoveUser.isActive)))) or (otherMoveUser.fainted))) or (JS.getp(action, "maxMove")))) or (JS.getp(action, "zmove"))):
			continue
		if ((otherMoveUser.isAlly(source)) and (JS.includes(["firepledge", "grasspledge"], JS.getp(otherMove, "id")))):
			battle.queue.prioritizeAction(action, move)
			battle.add("-waiting", source, otherMoveUser)
			return JS.NULL
	return null

func on_modify_move(battle: Variant, move: Variant = null) -> Variant:
	if (JS.getp(move, "sourceEffect") == "grasspledge"):
		JS.setp(move, "type", "Grass")
		JS.setp(move, "forceSTAB", true)
		JS.setp(move, "sideCondition", "grasspledge")
	if (JS.getp(move, "sourceEffect") == "firepledge"):
		JS.setp(move, "type", "Water")
		JS.setp(move, "forceSTAB", true)
		JS.setp(move, "self", {"sideCondition": "waterpledge"})
	return null

func condition__on_side_start(battle: Variant, targetSide: Variant = null) -> Variant:
	battle.add("-sidestart", targetSide, "Water Pledge")
	return null

func condition__on_side_end(battle: Variant, targetSide: Variant = null) -> Variant:
	battle.add("-sideend", targetSide, "Water Pledge")
	return null

func condition__on_modify_move(battle: Variant, move: Variant = null, pokemon: Variant = null) -> Variant:
	if ((JS.truthy(JS.getp(move, "secondaries"))) and ((not JS.seq(JS.getp(move, "id"), "secretpower")))):
		battle.debug("doubling secondary chance")
		var _it1: Variant = JS.getp(move, "secondaries")
		var _i2: Variant = 0
		while _i2 < _it1.size():
			var secondary: Variant = _it1[_i2]
			_i2 += 1
			if ((pokemon.hasAbility("serenegrace")) and (JS.seq(JS.getp(secondary, "volatileStatus"), "flinch"))):
				continue
			if JS.truthy(JS.getp(secondary, "chance")):
				JS.setp(secondary, "chance", JS.getp(secondary, "chance") * 2)
		if JS.truthy((null if JS.nullish(JS.getp(move, "self")) else JS.getp(JS.getp(move, "self"), "chance"))):
			JS.setp(JS.getp(move, "self"), "chance", JS.getp(JS.getp(move, "self"), "chance") * 2)
	return null
