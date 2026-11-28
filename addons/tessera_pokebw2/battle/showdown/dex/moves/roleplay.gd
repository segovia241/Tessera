extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try_hit(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	if JS.seq(target.ability, source.ability):
		return false
	if ((JS.truthy(JS.getp(JS.getp(target.getAbility(), "flags"), "failroleplay"))) or (JS.truthy(JS.getp(JS.getp(source.getAbility(), "flags"), "cantsuppress")))):
		return false
	return null

func on_hit(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	var oldAbility: Variant = source.setAbility(target.ability, target)
	if not (JS.truthy(oldAbility)):
		return oldAbility
	return null
