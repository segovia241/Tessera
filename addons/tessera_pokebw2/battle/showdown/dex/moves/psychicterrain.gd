extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func condition__duration_callback(battle: Variant, source: Variant = null, effect: Variant = null) -> Variant:
	if (null if JS.nullish(source) else source.hasItem("terrainextender")):
		return 8
	return 5

func condition__on_try_hit(battle: Variant, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((JS.truthy(effect)) and ((((JS.to_num(JS.getp(effect, "priority")) <= 0.1)) or ((JS.getp(effect, "target") == "self"))))):
		return null
	if ((JS.truthy(target.isSemiInvulnerable())) or (target.isAlly(source))):
		return null
	if not (target.isGrounded()):
		var baseMove: Variant = battle.dex.moves.get_(JS.getp(effect, "id"))
		if (JS.to_num(JS.getp(baseMove, "priority")) > 0):
			battle.hint("Psychic Terrain doesn't affect airborne Pokémon.")
		return null
	battle.add("-activate", target, "move: Psychic Terrain")
	return JS.NULL

func condition__on_base_power(battle: Variant, basePower: Variant = null, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if (((((JS.getp(move, "type") == "Psychic")) and (attacker.isGrounded()))) and (not (JS.truthy(attacker.isSemiInvulnerable())))):
		battle.debug("psychic terrain boost")
		return battle.chainModify([5325, 4096])
	return null

func condition__on_field_start(battle: Variant, field: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((null if JS.nullish(effect) else JS.getp(effect, "effectType")) == "Ability"):
		battle.add("-fieldstart", "move: Psychic Terrain", ("[from] ability: " + JS.getp(effect, "name")), ("[of] " + JS.string(source)))
	else:
		battle.add("-fieldstart", "move: Psychic Terrain")
	return null

func condition__on_field_end(battle: Variant) -> Variant:
	battle.add("-fieldend", "move: Psychic Terrain")
	return null
