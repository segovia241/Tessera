extends BattleItem
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.addVolatile("metronome")
	return null

func condition__on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	JS.setp(battle.effectState, "lastMove", "")
	JS.setp(battle.effectState, "numConsecutive", 0)
	return null

func condition__on_try_move(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if not (pokemon.hasItem("metronome")):
		pokemon.removeVolatile("metronome")
		return null
	if JS.getp(move, "callsMove"):
		return null
	if ((JS.seq(JS.getp(battle.effectState, "lastMove"), JS.getp(move, "id"))) and (pokemon.moveLastTurnResult)):
		JS.setp(battle.effectState, "numConsecutive", JS.to_num(JS.getp(battle.effectState, "numConsecutive")) + 1)
	elif JS.truthy(JS.getp(pokemon.volatiles, "twoturnmove")):
		if (not JS.seq(JS.getp(battle.effectState, "lastMove"), JS.getp(move, "id"))):
			JS.setp(battle.effectState, "numConsecutive", 1)
		else:
			JS.setp(battle.effectState, "numConsecutive", JS.to_num(JS.getp(battle.effectState, "numConsecutive")) + 1)
	else:
		JS.setp(battle.effectState, "numConsecutive", 0)
	JS.setp(battle.effectState, "lastMove", JS.getp(move, "id"))
	return null

func condition__on_modify_damage(battle: Variant, damage: Variant = null, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	var dmgMod: Variant = [4096, 4915, 5734, 6553, 7372, 8192]
	var numConsecutive: Variant = (5 if (JS.to_num(JS.getp(battle.effectState, "numConsecutive")) > 5) else JS.getp(battle.effectState, "numConsecutive"))
	battle.debug(("Current Metronome boost: " + JS.string(JS.getp(dmgMod, numConsecutive)) + "/4096"))
	return battle.chainModify([JS.getp(dmgMod, numConsecutive), 4096])
