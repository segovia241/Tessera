extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	if battle.suppressingAbility(pokemon):
		return null
	battle.add("-ability", pokemon, "Vessel of Ruin")
	return null

func on_any_modify_sp_a(battle: Variant, spa: Variant = null, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	var abilityHolder: Variant = JS.getp(battle.effectState, "target")
	if source.hasAbility("Vessel of Ruin"):
		return null
	if not (JS.getp(move, "ruinedSpA")):
		JS.setp(move, "ruinedSpA", abilityHolder)
	if (not JS.seq(JS.getp(move, "ruinedSpA"), abilityHolder)):
		return null
	battle.debug("Vessel of Ruin SpA drop")
	return battle.chainModify(0.75)
