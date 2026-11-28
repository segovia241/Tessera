extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	if JS.truthy(JS.getp(pokemon.side.sideConditions, "tailwind")):
		battle.boost({"atk": 1}, pokemon, pokemon)
	return null

func on_try_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if (((not JS.seq(target, source))) and (JS.truthy(JS.getp(JS.getp(move, "flags"), "wind")))):
		if not (JS.truthy(battle.boost({"atk": 1}, target, target))):
			battle.add("-immune", target, "[from] ability: Wind Rider")
		return JS.NULL
	return null

func on_side_condition_start(battle: Variant, side: Variant = null, source: Variant = null, sideCondition: Variant = null) -> Variant:
	var pokemon: Variant = JS.getp(battle.effectState, "target")
	if JS.seq(JS.getp(sideCondition, "id"), "tailwind"):
		battle.boost({"atk": 1}, pokemon, pokemon)
	return null
