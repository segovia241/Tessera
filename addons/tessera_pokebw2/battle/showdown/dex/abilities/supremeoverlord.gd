extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	if JS.truthy(pokemon.side.totalFainted):
		battle.add("-activate", pokemon, "ability: Supreme Overlord")
		var fallen: Variant = JS.min_(pokemon.side.totalFainted, 5)
		battle.add("-start", pokemon, ("fallen" + JS.string(fallen)), "[silent]")
		JS.setp(battle.effectState, "fallen", fallen)
	return null

func on_end(battle: Variant, pokemon: Variant = null) -> Variant:
	if ((JS.getp(pokemon, "beingCalledBack")) or (not (JS.truthy(JS.getp(battle.effectState, "fallen"))))):
		return null
	battle.add("-end", pokemon, ("fallen" + JS.string(JS.getp(battle.effectState, "fallen"))), "[silent]")
	return null

func on_base_power(battle: Variant, basePower: Variant = null, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if JS.truthy(JS.getp(battle.effectState, "fallen")):
		var powMod: Variant = [4096, 4506, 4915, 5325, 5734, 6144]
		battle.debug(("Supreme Overlord boost: " + JS.string(JS.getp(powMod, JS.getp(battle.effectState, "fallen"))) + "/4096"))
		return battle.chainModify([JS.getp(powMod, JS.getp(battle.effectState, "fallen")), 4096])
	return null
