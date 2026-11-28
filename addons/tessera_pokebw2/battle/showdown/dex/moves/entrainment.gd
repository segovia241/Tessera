extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try_hit(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	if ((JS.seq(target, source)) or (JS.truthy(JS.getp(target.volatiles, "dynamax")))):
		return false
	if ((((((JS.seq(target.ability, source.ability)) or (JS.truthy(JS.getp(JS.getp(target.getAbility(), "flags"), "cantsuppress"))))) or (JS.seq(target.ability, "truant")))) or (JS.truthy(JS.getp(JS.getp(source.getAbility(), "flags"), "noentrain")))):
		return false
	return null

func on_hit(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	var oldAbility: Variant = target.setAbility(source.ability, source)
	if not (JS.truthy(oldAbility)):
		return oldAbility
	if not (target.isAlly(source)):
		target.volatileStaleness = "external"
	return null
