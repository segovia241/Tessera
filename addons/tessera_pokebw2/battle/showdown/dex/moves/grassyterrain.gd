extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func condition__duration_callback(battle: Variant, source: Variant = null, effect: Variant = null) -> Variant:
	if (null if JS.nullish(source) else source.hasItem("terrainextender")):
		return 8
	return 5

func condition__on_base_power(battle: Variant, basePower: Variant = null, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	var weakenedMoves: Variant = ["earthquake", "bulldoze", "magnitude"]
	if ((((JS.includes(weakenedMoves, JS.getp(move, "id"))) and (defender.isGrounded()))) and (not (JS.truthy(defender.isSemiInvulnerable())))):
		battle.debug("move weakened by grassy terrain")
		return battle.chainModify(0.5)
	if (((JS.getp(move, "type") == "Grass")) and (attacker.isGrounded())):
		battle.debug("grassy terrain boost")
		return battle.chainModify([5325, 4096])
	return null

func condition__on_field_start(battle: Variant, field: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((null if JS.nullish(effect) else JS.getp(effect, "effectType")) == "Ability"):
		battle.add("-fieldstart", "move: Grassy Terrain", ("[from] ability: " + JS.getp(effect, "name")), ("[of] " + JS.string(source)))
	else:
		battle.add("-fieldstart", "move: Grassy Terrain")
	return null

func condition__on_residual(battle: Variant, pokemon: Variant = null) -> Variant:
	if ((pokemon.isGrounded()) and (not (JS.truthy(pokemon.isSemiInvulnerable())))):
		battle.heal(JS.div(pokemon.baseMaxhp, 16), pokemon, pokemon)
	else:
		battle.debug("Pokemon semi-invuln or not grounded; Grassy Terrain skipped")
	return null

func condition__on_field_end(battle: Variant) -> Variant:
	battle.add("-fieldend", "move: Grassy Terrain")
	return null
