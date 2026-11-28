extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	if battle.suppressingAbility(pokemon):
		return null
	battle.add("-ability", pokemon, "Tablets of Ruin")
	return null

func on_any_modify_atk(battle: Variant, atk: Variant = null, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	var abilityHolder: Variant = JS.getp(battle.effectState, "target")
	if source.hasAbility("Tablets of Ruin"):
		return null
	if not (JS.getp(move, "ruinedAtk")):
		JS.setp(move, "ruinedAtk", abilityHolder)
	if (not JS.seq(JS.getp(move, "ruinedAtk"), abilityHolder)):
		return null
	battle.debug("Tablets of Ruin Atk drop")
	return battle.chainModify(0.75)
