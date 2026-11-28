extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_modify_type(battle: Variant, move: Variant = null, pokemon: Variant = null) -> Variant:
	if not (pokemon.isGrounded()):
		return null
	var _sw1: Variant = battle.field.terrain
	if JS.seq(_sw1, "electricterrain"):
		JS.setp(move, "type", "Electric")
	elif JS.seq(_sw1, "grassyterrain"):
		JS.setp(move, "type", "Grass")
	elif JS.seq(_sw1, "mistyterrain"):
		JS.setp(move, "type", "Fairy")
	elif JS.seq(_sw1, "psychicterrain"):
		JS.setp(move, "type", "Psychic")
	return null

func on_modify_move(battle: Variant, move: Variant = null, pokemon: Variant = null) -> Variant:
	if ((JS.truthy(battle.field.terrain)) and (pokemon.isGrounded())):
		JS.setp(move, "basePower", JS.getp(move, "basePower") * 2)
		battle.debug("BP doubled in Terrain")
	return null
