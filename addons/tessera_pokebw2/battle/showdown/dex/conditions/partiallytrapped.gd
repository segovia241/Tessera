extends BattleCondition
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func duration_callback(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	if (null if JS.nullish(source) else source.hasItem("gripclaw")):
		return 8
	return battle.random(5, 7)

func on_start(battle: Variant, pokemon: Variant = null, source: Variant = null) -> Variant:
	battle.add("-activate", pokemon, ("move: " + JS.string(JS.getp(battle.effectState, "sourceEffect"))), ("[of] " + JS.string(source)))
	JS.setp(battle.effectState, "boundDivisor", (6 if source.hasItem("bindingband") else 8))
	return null

func on_residual(battle: Variant, pokemon: Variant = null) -> Variant:
	var source: Variant = JS.getp(battle.effectState, "source")
	var gmaxEffect: Variant = JS.includes(["gmaxcentiferno", "gmaxsandblast"], JS.getp(JS.getp(battle.effectState, "sourceEffect"), "id"))
	if ((((JS.truthy(source)) and (((((not (JS.truthy(JS.getp(source, "isActive")))) or ((JS.to_num(JS.getp(source, "hp")) <= 0)))) or (not (JS.truthy(JS.getp(source, "activeTurns")))))))) and (not (gmaxEffect))):
		JS.del(pokemon.volatiles, "partiallytrapped")
		battle.add("-end", pokemon, JS.getp(battle.effectState, "sourceEffect"), "[partiallytrapped]", "[silent]")
		return null
	battle.damage(JS.div(pokemon.baseMaxhp, JS.getp(battle.effectState, "boundDivisor")))
	return null

func on_end(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-end", pokemon, JS.getp(battle.effectState, "sourceEffect"), "[partiallytrapped]")
	return null

func on_trap_pokemon(battle: Variant, pokemon: Variant = null) -> Variant:
	var gmaxEffect: Variant = JS.includes(["gmaxcentiferno", "gmaxsandblast"], JS.getp(JS.getp(battle.effectState, "sourceEffect"), "id"))
	if ((JS.truthy((null if JS.nullish(JS.getp(battle.effectState, "source")) else JS.getp(JS.getp(battle.effectState, "source"), "isActive")))) or (gmaxEffect)):
		pokemon.tryTrap()
	return null
