extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func priority_charge_callback(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.addVolatile("focuspunch")
	return null

func before_move_callback(battle: Variant, pokemon: Variant = null) -> Variant:
	if JS.truthy((null if JS.nullish(JS.getp(pokemon.volatiles, "focuspunch")) else JS.getp(JS.getp(pokemon.volatiles, "focuspunch"), "lostFocus"))):
		battle.add("cant", pokemon, "Focus Punch", "Focus Punch")
		return true
	return null

func condition__on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-singleturn", pokemon, "move: Focus Punch")
	return null

func condition__on_hit(battle: Variant, pokemon: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if (not (JS.getp(move, "category") == "Status")):
		JS.setp(battle.effectState, "lostFocus", true)
	return null

func condition__on_try_add_volatile(battle: Variant, status: Variant = null, pokemon: Variant = null) -> Variant:
	if JS.seq(JS.getp(status, "id"), "flinch"):
		return JS.NULL
	return null
