extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_ally_faint(battle: Variant, target: Variant = null) -> Variant:
	if not (JS.truthy(JS.getp(JS.getp(battle.effectState, "target"), "hp"))):
		return null
	var ability: Variant = target.getAbility()
	if ((JS.truthy(JS.getp(JS.getp(ability, "flags"), "noreceiver"))) or (JS.seq(JS.getp(ability, "id"), "noability"))):
		return null
	JS.call_method(JS.getp(battle.effectState, "target"), "setAbility", [ability, target])
	return null
