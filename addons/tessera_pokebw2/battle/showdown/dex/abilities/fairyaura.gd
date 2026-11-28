extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	if battle.suppressingAbility(pokemon):
		return null
	battle.add("-ability", pokemon, "Fairy Aura")
	return null

func on_any_base_power(battle: Variant, basePower: Variant = null, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if ((((JS.seq(target, source)) or ((JS.getp(move, "category") == "Status")))) or ((not (JS.getp(move, "type") == "Fairy")))):
		return null
	if not ((null if JS.nullish(JS.getp(move, "auraBooster")) else JS.getp(move, "auraBooster").hasAbility("Fairy Aura"))):
		JS.setp(move, "auraBooster", JS.getp(battle.effectState, "target"))
	if (not JS.seq(JS.getp(move, "auraBooster"), JS.getp(battle.effectState, "target"))):
		return null
	return battle.chainModify([(3072 if JS.getp(move, "hasAuraBreak") else 5448), 4096])
