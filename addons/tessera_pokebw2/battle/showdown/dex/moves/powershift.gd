extends BattleMove

func condition__on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-start", pokemon, "Power Shift")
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
	battle.add("-end", pokemon, "Power Shift")
	var newatk: Variant = JS.getp(pokemon.storedStats, "def")
	var newdef: Variant = JS.getp(pokemon.storedStats, "atk")
	JS.setp(pokemon.storedStats, "atk", newatk)
	JS.setp(pokemon.storedStats, "def", newdef)
	return null

func condition__on_restart(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.removeVolatile("Power Shift")
	return null
