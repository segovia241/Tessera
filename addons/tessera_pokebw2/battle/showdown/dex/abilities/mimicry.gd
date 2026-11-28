extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.singleEvent("TerrainChange", battle.effect, battle.effectState, pokemon)
	return null

func on_terrain_change(battle: Variant, pokemon: Variant = null) -> Variant:
	var types: Variant = null
	var _sw1: Variant = battle.field.terrain
	if JS.seq(_sw1, "electricterrain"):
		types = ["Electric"]
	elif JS.seq(_sw1, "grassyterrain"):
		types = ["Grass"]
	elif JS.seq(_sw1, "mistyterrain"):
		types = ["Fairy"]
	elif JS.seq(_sw1, "psychicterrain"):
		types = ["Psychic"]
	else:
		types = JS.getp(pokemon.baseSpecies, "types")
	var oldTypes: Variant = pokemon.getTypes()
	if ((JS.seq(JS.join(oldTypes), JS.join(types))) or (not (pokemon.setType(types)))):
		return null
	if ((JS.truthy(battle.field.terrain)) or (pokemon.transformed)):
		battle.add("-start", pokemon, "typechange", JS.join(types, "/"), "[from] ability: Mimicry")
		if not (JS.truthy(battle.field.terrain)):
			battle.hint("Transform Mimicry changes you to your original un-transformed types.")
	else:
		battle.add("-activate", pokemon, "ability: Mimicry")
		battle.add("-end", pokemon, "typechange", "[silent]")
	return null
