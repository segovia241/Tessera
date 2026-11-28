extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try_hit(battle: Variant, target: Variant = null) -> Variant:
	if ((((JS.truthy(JS.getp(JS.getp(target.getAbility(), "flags"), "cantsuppress"))) or (JS.seq(target.ability, "simple")))) or (JS.seq(target.ability, "truant"))):
		return false
	return null

func on_hit(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	var oldAbility: Variant = target.setAbility("simple")
	if not (JS.truthy(oldAbility)):
		return oldAbility
	return null
