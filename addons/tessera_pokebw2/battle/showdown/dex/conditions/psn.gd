extends BattleCondition
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, target: Variant = null, source: Variant = null, sourceEffect: Variant = null) -> Variant:
	if ((null if JS.nullish(sourceEffect) else JS.getp(sourceEffect, "effectType")) == "Ability"):
		battle.add("-status", target, "psn", ("[from] ability: " + JS.getp(sourceEffect, "name")), ("[of] " + JS.string(source)))
	else:
		battle.add("-status", target, "psn")
	return null

func on_residual(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.damage(JS.div(pokemon.baseMaxhp, 8))
	return null
