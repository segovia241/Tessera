extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func condition__on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-start", pokemon, "Power Trick")
	var newatk: Variant = JS.getp(pokemon.storedStats, "def")
	var newdef: Variant = JS.getp(pokemon.storedStats, "atk")
	JS.setp(pokemon.storedStats, "atk", newatk)
	JS.setp(pokemon.storedStats, "def", newdef)
	return null

func condition__on_copy(battle: Variant, pokemon: Variant = null) -> Variant:
	var newatk: Variant = JS.getp(pokemon.storedStats, "def")
	var newdef: Variant = JS.getp(pokemon.storedStats, "atk")
	JS.setp(pokemon.storedStats, "atk", newatk)
	JS.setp(pokemon.storedStats, "def", newdef)
	return null

func condition__on_end(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-end", pokemon, "Power Trick")
	var newatk: Variant = JS.getp(pokemon.storedStats, "def")
	var newdef: Variant = JS.getp(pokemon.storedStats, "atk")
	JS.setp(pokemon.storedStats, "atk", newatk)
	JS.setp(pokemon.storedStats, "def", newdef)
	return null

func condition__on_restart(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.removeVolatile("Power Trick")
	return null
