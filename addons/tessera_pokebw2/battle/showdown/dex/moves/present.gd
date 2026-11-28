extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_modify_move(battle: Variant, move: Variant = null, pokemon: Variant = null, target: Variant = null) -> Variant:
	var rand: Variant = battle.random(10)
	if (rand < 2):
		JS.setp(move, "heal", [1, 4])
		JS.setp(move, "infiltrates", true)
	elif (rand < 6):
		JS.setp(move, "basePower", 40)
	elif (rand < 9):
		JS.setp(move, "basePower", 80)
	else:
		JS.setp(move, "basePower", 120)
	return null
