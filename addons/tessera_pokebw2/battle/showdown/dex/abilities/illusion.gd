extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_before_switch_in(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.illusion = JS.NULL
	var i: Variant = (pokemon.side.pokemon.size() - 1)
	while (i > JS.to_num(pokemon.position)):
		var possibleTarget: Variant = JS.getp(pokemon.side.pokemon, i)
		if not (possibleTarget.fainted):
			if ((not (pokemon.terastallized)) or (not (JS.includes(["Ogerpon", "Terapagos"], JS.getp(possibleTarget.species, "baseSpecies"))))):
				pokemon.illusion = possibleTarget
			break
		i = i - 1
	return null

func on_damaging_hit(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if target.illusion:
		battle.singleEvent("End", battle.dex.abilities.get_("Illusion"), target.abilityState, target, source, move)
	return null

func on_end(battle: Variant, pokemon: Variant = null) -> Variant:
	if ((JS.getp(pokemon, "illusion")) and (not (JS.getp(pokemon, "beingCalledBack")))):
		battle.debug("illusion cleared")
		JS.setp(pokemon, "illusion", JS.NULL)
		var details: Variant = JS.call_method(pokemon, "getUpdatedDetails", [])
		battle.add("replace", pokemon, details)
		battle.add("-end", pokemon, "Illusion")
		if JS.call_method(battle.ruleTable, "has", ["illusionlevelmod"]):
			battle.hint("Illusion Level Mod is active, so this Pokémon's true level was hidden.", true)
	return null

func on_faint(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.illusion = JS.NULL
	return null
