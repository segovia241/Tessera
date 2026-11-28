extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_modify_move(battle: Variant, move: Variant = null, pokemon: Variant = null) -> Variant:
	if battle.field.isTerrain(""):
		return null
	JS.setp(move, "secondaries", [])
	if battle.field.isTerrain("electricterrain"):
		JS.getp(move, "secondaries").append({"chance": 30, "status": "par"})
	elif battle.field.isTerrain("grassyterrain"):
		JS.getp(move, "secondaries").append({"chance": 30, "status": "slp"})
	elif battle.field.isTerrain("mistyterrain"):
		JS.getp(move, "secondaries").append({"chance": 30, "boosts": {"spa": -1}})
	elif battle.field.isTerrain("psychicterrain"):
		JS.getp(move, "secondaries").append({"chance": 30, "boosts": {"spe": -1}})
	return null
