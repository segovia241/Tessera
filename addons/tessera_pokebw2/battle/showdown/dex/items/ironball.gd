extends BattleItem
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_effectiveness(battle: Variant, typeMod: Variant = null, target: Variant = null, type: Variant = null, move: Variant = null) -> Variant:
	if not (target):
		return null
	if ((((JS.truthy(JS.getp(target.volatiles, "ingrain"))) or (JS.truthy(JS.getp(target.volatiles, "smackdown"))))) or (battle.field.getPseudoWeather("gravity"))):
		return null
	if (((JS.getp(move, "type") == "Ground")) and (target.hasType("Flying"))):
		return 0
	return null

func on_modify_spe(battle: Variant, spe: Variant = null) -> Variant:
	return battle.chainModify(0.5)
