extends BattleCondition
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, attacker: Variant = null, defender: Variant = null, effect: Variant = null) -> Variant:
	JS.setp(battle.effectState, "move", JS.getp(effect, "id"))
	attacker.addVolatile(JS.getp(effect, "id"))
	var moveTargetLoc: Variant = attacker.lastMoveTargetLoc
	if ((JS.getp(effect, "sourceEffect")) and ((not (JS.getp(battle.dex.moves.get_(JS.getp(effect, "id")), "target") == "self")))):
		if defender.fainted:
			defender = battle.sample(attacker.foes(true))
		moveTargetLoc = attacker.getLocOf(defender)
	JS.setp(JS.getp(attacker.volatiles, JS.getp(effect, "id")), "targetLoc", moveTargetLoc)
	battle.attrLastMove("[still]")
	battle.runEvent("PrepareHit", attacker, defender, effect)
	return null

func on_end(battle: Variant, target: Variant = null) -> Variant:
	target.removeVolatile(JS.getp(battle.effectState, "move"))
	return null

func on_lock_move(battle: Variant) -> Variant:
	return JS.getp(battle.effectState, "move")

func on_move_aborted(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.removeVolatile("twoturnmove")
	return null
