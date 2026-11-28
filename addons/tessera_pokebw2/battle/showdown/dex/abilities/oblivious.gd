extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_update(battle: Variant, pokemon: Variant = null) -> Variant:
	if JS.truthy(JS.getp(pokemon.volatiles, "attract")):
		battle.add("-activate", pokemon, "ability: Oblivious")
		pokemon.removeVolatile("attract")
		battle.add("-end", pokemon, "move: Attract", "[from] ability: Oblivious")
	if JS.truthy(JS.getp(pokemon.volatiles, "taunt")):
		battle.add("-activate", pokemon, "ability: Oblivious")
		pokemon.removeVolatile("taunt")
	return null

func on_immunity(battle: Variant, type: Variant = null, pokemon: Variant = null) -> Variant:
	if (type == "attract"):
		return false
	return null

func on_try_hit(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if ((((JS.seq(JS.getp(move, "id"), "attract")) or (JS.seq(JS.getp(move, "id"), "captivate")))) or (JS.seq(JS.getp(move, "id"), "taunt"))):
		battle.add("-immune", pokemon, "[from] ability: Oblivious")
		return JS.NULL
	return null

func on_try_boost(battle: Variant, boost: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if (((JS.getp(effect, "name") == "Intimidate")) and (JS.truthy(JS.getp(boost, "atk")))):
		JS.del(boost, "atk")
		battle.add("-fail", target, "unboost", "atk", "[from] ability: Oblivious", ("[of] " + JS.string(target)))
	return null
