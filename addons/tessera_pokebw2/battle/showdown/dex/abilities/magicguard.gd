extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_damage(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if (not (JS.getp(effect, "effectType") == "Move")):
		if (JS.getp(effect, "effectType") == "Ability"):
			battle.add("-activate", source, ("ability: " + JS.getp(effect, "name")))
		return false
	return null
