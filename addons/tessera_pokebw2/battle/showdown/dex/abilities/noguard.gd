extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_any_invulnerability(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if ((JS.truthy(move)) and (((JS.seq(source, JS.getp(battle.effectState, "target"))) or (JS.seq(target, JS.getp(battle.effectState, "target")))))):
		return 0
	return null

func on_any_accuracy(battle: Variant, accuracy: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if ((JS.truthy(move)) and (((JS.seq(source, JS.getp(battle.effectState, "target"))) or (JS.seq(target, JS.getp(battle.effectState, "target")))))):
		return true
	return accuracy
