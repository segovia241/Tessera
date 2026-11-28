extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_modify_type(battle: Variant, move: Variant = null, pokemon: Variant = null) -> Variant:
	var noModifyType: Variant = ["judgment", "multiattack", "naturalgift", "revelationdance", "technoblast", "terrainpulse", "weatherball"]
	if (((((((JS.getp(move, "type") == "Normal")) and (((not (JS.includes(noModifyType, JS.getp(move, "id")))) or ((null if JS.nullish(battle.activeMove) else JS.getp(battle.activeMove, "isMax"))))))) and (not (((JS.getp(move, "isZ")) and ((not (JS.getp(move, "category") == "Status")))))))) and (not ((((JS.getp(move, "name") == "Tera Blast")) and (pokemon.terastallized))))):
		JS.setp(move, "type", "Electric")
		JS.setp(move, "typeChangerBoosted", battle.effect)
	return null

func on_base_power(battle: Variant, basePower: Variant = null, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if JS.seq(JS.getp(move, "typeChangerBoosted"), battle.effect):
		return battle.chainModify([4915, 4096])
	return null
