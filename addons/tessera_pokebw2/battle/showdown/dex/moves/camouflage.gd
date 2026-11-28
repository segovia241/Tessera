extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit(battle: Variant, target: Variant = null) -> Variant:
	var newType: Variant = "Normal"
	if battle.field.isTerrain("electricterrain"):
		newType = "Electric"
	elif battle.field.isTerrain("grassyterrain"):
		newType = "Grass"
	elif battle.field.isTerrain("mistyterrain"):
		newType = "Fairy"
	elif battle.field.isTerrain("psychicterrain"):
		newType = "Psychic"
	if ((JS.seq(JS.join(target.getTypes()), newType)) or (not (target.setType(newType)))):
		return false
	battle.add("-start", target, "typechange", newType)
	return null
