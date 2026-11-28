extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try_hit(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	if JS.truthy(JS.getp(source.volatiles, "lockon")):
		return false
	return null

func on_hit(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	source.addVolatile("lockon", target)
	battle.add("-activate", source, "move: Mind Reader", ("[of] " + JS.string(target)))
	return null
