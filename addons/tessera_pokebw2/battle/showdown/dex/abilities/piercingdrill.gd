extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit_protect(battle: Variant, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if JS.truthy(JS.getp(JS.getp(move, "flags"), "contact")):
		JS.setp(target.getMoveHitData(move), "bypassProtect", battle.effect)
		return false
	return null
