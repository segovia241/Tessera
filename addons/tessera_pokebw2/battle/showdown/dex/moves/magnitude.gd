extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_modify_move(battle: Variant, move: Variant = null, pokemon: Variant = null) -> Variant:
	var i: Variant = battle.random(100)
	if (i < 5):
		JS.setp(move, "magnitude", 4)
		JS.setp(move, "basePower", 10)
	elif (i < 15):
		JS.setp(move, "magnitude", 5)
		JS.setp(move, "basePower", 30)
	elif (i < 35):
		JS.setp(move, "magnitude", 6)
		JS.setp(move, "basePower", 50)
	elif (i < 65):
		JS.setp(move, "magnitude", 7)
		JS.setp(move, "basePower", 70)
	elif (i < 85):
		JS.setp(move, "magnitude", 8)
		JS.setp(move, "basePower", 90)
	elif (i < 95):
		JS.setp(move, "magnitude", 9)
		JS.setp(move, "basePower", 110)
	else:
		JS.setp(move, "magnitude", 10)
		JS.setp(move, "basePower", 150)
	return null

func on_use_move_message(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	battle.add("-activate", pokemon, "move: Magnitude", JS.getp(move, "magnitude"))
	return null
