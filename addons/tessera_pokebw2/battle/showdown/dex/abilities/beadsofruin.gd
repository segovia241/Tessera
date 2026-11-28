extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	if battle.suppressingAbility(pokemon):
		return null
	battle.add("-ability", pokemon, "Beads of Ruin")
	return null

func on_any_modify_sp_d(battle: Variant, spd: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	var abilityHolder: Variant = JS.getp(battle.effectState, "target")
	if target.hasAbility("Beads of Ruin"):
		return null
	if not ((null if JS.nullish(JS.getp(move, "ruinedSpD")) else JS.getp(move, "ruinedSpD").hasAbility("Beads of Ruin"))):
		JS.setp(move, "ruinedSpD", abilityHolder)
	if (not JS.seq(JS.getp(move, "ruinedSpD"), abilityHolder)):
		return null
	battle.debug("Beads of Ruin SpD drop")
	return battle.chainModify(0.75)
