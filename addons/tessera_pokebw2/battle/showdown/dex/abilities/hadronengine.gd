extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	if ((not (battle.field.setTerrain("electricterrain"))) and (battle.field.isTerrain("electricterrain"))):
		battle.add("-activate", pokemon, "ability: Hadron Engine")
	return null

func on_modify_sp_a(battle: Variant, atk: Variant = null, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if battle.field.isTerrain("electricterrain"):
		battle.debug("Hadron Engine boost")
		return battle.chainModify([5461, 4096])
	return null
