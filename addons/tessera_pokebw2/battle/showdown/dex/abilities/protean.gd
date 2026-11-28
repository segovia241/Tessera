extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_prepare_hit(battle: Variant, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if JS.truthy(JS.getp(battle.effectState, "protean")):
		return null
	if ((((((JS.getp(move, "hasBounced")) or (JS.truthy(JS.getp(JS.getp(move, "flags"), "futuremove"))))) or ((JS.getp(move, "sourceEffect") == "snatch")))) or (JS.getp(move, "callsMove"))):
		return null
	var type: Variant = JS.getp(move, "type")
	if ((((type) and ((not (type == "???"))))) and ((not JS.seq(JS.join(source.getTypes()), type)))):
		if not (source.setType(type)):
			return null
		JS.setp(battle.effectState, "protean", true)
		battle.add("-start", source, "typechange", type, "[from] ability: Protean")
	return null
