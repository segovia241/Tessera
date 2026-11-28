extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_damaging_hit(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if ((not (battle.checkMoveMakesContact(move, source, target))) or (JS.truthy(JS.getp(source.volatiles, "perishsong")))):
		return null
	battle.add("-ability", target, "Perish Body")
	source.addVolatile("perishsong")
	target.addVolatile("perishsong")
	return null
