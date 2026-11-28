extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func damage_callback(battle: Variant, pokemon: Variant = null) -> Variant:
	if not (JS.truthy(JS.getp(pokemon.volatiles, "counter"))):
		return 0
	return (JS.getp(JS.getp(pokemon.volatiles, "counter"), "damage") if JS.truthy(JS.getp(JS.getp(pokemon.volatiles, "counter"), "damage")) else 1)

func before_turn_callback(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.addVolatile("counter")
	return null

func on_try(battle: Variant, source: Variant = null) -> Variant:
	if not (JS.truthy(JS.getp(source.volatiles, "counter"))):
		return false
	if JS.is_null(JS.getp(JS.getp(source.volatiles, "counter"), "slot")):
		return false
	return null

func condition__on_start(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	JS.setp(battle.effectState, "slot", JS.NULL)
	JS.setp(battle.effectState, "damage", 0)
	return null

func condition__on_redirect_target(battle: Variant, target: Variant = null, source: Variant = null, source2: Variant = null, move: Variant = null) -> Variant:
	if (not JS.seq(JS.getp(move, "id"), "counter")):
		return null
	if (((not JS.seq(source, JS.getp(battle.effectState, "target")))) or (not (JS.truthy(JS.getp(battle.effectState, "slot"))))):
		return null
	return battle.getAtSlot(JS.getp(battle.effectState, "slot"))

func condition__on_damaging_hit(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if ((not (source.isAlly(target))) and ((battle.getCategory(move) == "Physical"))):
		JS.setp(battle.effectState, "slot", source.getSlot())
		JS.setp(battle.effectState, "damage", (2 * damage))
	return null
