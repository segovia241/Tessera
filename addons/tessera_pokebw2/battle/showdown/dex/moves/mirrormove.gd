extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try_hit(battle: Variant, target: Variant = null, pokemon: Variant = null) -> Variant:
	var move: Variant = target.lastMove
	if ((((not (JS.truthy((null if JS.nullish(move) else JS.getp(JS.getp(move, "flags"), "mirror"))))) or (JS.getp(move, "isZ")))) or (JS.getp(move, "isMax"))):
		return false
	battle.actions.useMove(JS.getp(move, "id"), pokemon, {"target": target})
	return JS.NULL
