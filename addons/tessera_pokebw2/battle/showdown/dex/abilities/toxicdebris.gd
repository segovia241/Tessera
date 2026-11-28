extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_damaging_hit(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	var side: Variant = (source.side.foe if source.isAlly(target) else source.side)
	var toxicSpikes: Variant = JS.getp(side.sideConditions, "toxicspikes")
	if (((JS.getp(move, "category") == "Physical")) and (((not (JS.truthy(toxicSpikes))) or ((JS.to_num(JS.getp(toxicSpikes, "layers")) < 2))))):
		battle.add("-activate", target, "ability: Toxic Debris")
		side.addSideCondition("toxicspikes", target)
	return null
