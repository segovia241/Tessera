extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try(battle: Variant, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if ((JS.truthy(JS.getp(target.volatiles, "smackdown"))) or (JS.truthy(JS.getp(target.volatiles, "ingrain")))):
		return false
	if battle.field.getPseudoWeather("Gravity"):
		battle.add("cant", source, "move: Gravity", move)
		return JS.NULL
	return null

func condition__on_start(battle: Variant, target: Variant = null) -> Variant:
	battle.add("-start", target, "Magnet Rise")
	return null

func condition__on_immunity(battle: Variant, type: Variant = null) -> Variant:
	if (type == "Ground"):
		return false
	return null

func condition__on_end(battle: Variant, target: Variant = null) -> Variant:
	battle.add("-end", target, "Magnet Rise")
	return null
