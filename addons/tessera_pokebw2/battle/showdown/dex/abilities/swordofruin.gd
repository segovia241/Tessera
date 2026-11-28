extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	if battle.suppressingAbility(pokemon):
		return null
	battle.add("-ability", pokemon, "Sword of Ruin")
	return null

func on_any_modify_def(battle: Variant, def: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	var abilityHolder: Variant = JS.getp(battle.effectState, "target")
	if target.hasAbility("Sword of Ruin"):
		return null
	if not ((null if JS.nullish(JS.getp(move, "ruinedDef")) else JS.getp(move, "ruinedDef").hasAbility("Sword of Ruin"))):
		JS.setp(move, "ruinedDef", abilityHolder)
	if (not JS.seq(JS.getp(move, "ruinedDef"), abilityHolder)):
		return null
	battle.debug("Sword of Ruin Def drop")
	return battle.chainModify(0.75)
