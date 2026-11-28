extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_damaging_hit(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	var sourceAbility: Variant = source.getAbility()
	if ((JS.truthy(JS.getp(JS.getp(sourceAbility, "flags"), "cantsuppress"))) or (JS.seq(JS.getp(sourceAbility, "id"), "lingeringaroma"))):
		return null
	if battle.checkMoveMakesContact(move, source, target, (not source.isAlly(target))):
		source.setAbility("lingeringaroma", target)
	return null
