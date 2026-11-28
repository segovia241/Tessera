extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_any_after_set_status(battle: Variant, status: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if (not (JS.getp(source.baseSpecies, "name") == "Pecharunt")):
		return null
	if (((((not JS.seq(source, JS.getp(battle.effectState, "target")))) or (JS.seq(target, source)))) or ((not (JS.getp(effect, "effectType") == "Move")))):
		return null
	if ((JS.seq(JS.getp(status, "id"), "psn")) or (JS.seq(JS.getp(status, "id"), "tox"))):
		target.addVolatile("confusion")
	return null
