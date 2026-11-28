extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try_hit(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	if JS.truthy(JS.getp(source.volatiles, "lockon")):
		return false
	return null

func on_hit(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	source.addVolatile("lockon", target)
	battle.add("-activate", source, "move: Lock-On", ("[of] " + JS.string(target)))
	return null

func condition__on_source_invulnerability(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if ((((JS.truthy(move)) and (JS.seq(source, JS.getp(battle.effectState, "target"))))) and (JS.seq(target, JS.getp(battle.effectState, "source")))):
		return 0
	return null

func condition__on_source_accuracy(battle: Variant, accuracy: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if ((((JS.truthy(move)) and (JS.seq(source, JS.getp(battle.effectState, "target"))))) and (JS.seq(target, JS.getp(battle.effectState, "source")))):
		return true
	return null
