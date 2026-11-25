extends BattleMove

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
