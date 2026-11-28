extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_damaging_hit(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if JS.truthy(JS.getp(JS.getp(move, "flags"), "wind")):
		target.addVolatile("charge")
	return null

func on_side_condition_start(battle: Variant, side: Variant = null, source: Variant = null, sideCondition: Variant = null) -> Variant:
	var pokemon: Variant = JS.getp(battle.effectState, "target")
	if JS.seq(JS.getp(sideCondition, "id"), "tailwind"):
		JS.call_method(pokemon, "addVolatile", ["charge"])
	return null
