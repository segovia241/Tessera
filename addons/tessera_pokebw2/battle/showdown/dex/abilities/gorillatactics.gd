extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	JS.setp(pokemon.abilityState, "choiceLock", "")
	return null

func on_before_move(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if ((JS.getp(move, "isZOrMaxPowered")) or (JS.seq(JS.getp(move, "id"), "struggle"))):
		return null
	if ((JS.truthy(JS.getp(pokemon.abilityState, "choiceLock"))) and ((not JS.seq(JS.getp(pokemon.abilityState, "choiceLock"), JS.getp(move, "id"))))):
		battle.addMove("move", pokemon, JS.getp(move, "name"))
		battle.attrLastMove("[still]")
		battle.debug("Disabled by Gorilla Tactics")
		battle.add("-fail", pokemon)
		return false
	return null

func on_modify_move(battle: Variant, move: Variant = null, pokemon: Variant = null) -> Variant:
	if ((((JS.truthy(JS.getp(pokemon.abilityState, "choiceLock"))) or (JS.getp(move, "isZOrMaxPowered")))) or (JS.seq(JS.getp(move, "id"), "struggle"))):
		return null
	JS.setp(pokemon.abilityState, "choiceLock", JS.getp(move, "id"))
	return null

func on_modify_atk(battle: Variant, atk: Variant = null, pokemon: Variant = null) -> Variant:
	if JS.truthy(JS.getp(pokemon.volatiles, "dynamax")):
		return null
	battle.debug("Gorilla Tactics Atk Boost")
	return battle.chainModify(1.5)

func on_disable_move(battle: Variant, pokemon: Variant = null) -> Variant:
	if not (JS.truthy(JS.getp(pokemon.abilityState, "choiceLock"))):
		return null
	if JS.truthy(JS.getp(pokemon.volatiles, "dynamax")):
		return null
	var _it1: Variant = pokemon.moveSlots
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var moveSlot: Variant = _it1[_i2]
		_i2 += 1
		if (not JS.seq(JS.getp(moveSlot, "id"), JS.getp(pokemon.abilityState, "choiceLock"))):
			pokemon.disableMove(JS.getp(moveSlot, "id"), false, JS.getp(battle.effectState, "sourceEffect"))
	return null

func on_end(battle: Variant, pokemon: Variant = null) -> Variant:
	JS.setp(JS.getp(pokemon, "abilityState"), "choiceLock", "")
	return null
