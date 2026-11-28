extends BattleItem
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_source_try_primary_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if ((((JS.seq(target, source)) or ((JS.getp(move, "category") == "Status")))) or (JS.truthy(JS.getp(JS.getp(move, "flags"), "pledgecombo")))):
		return null
	if (((JS.getp(move, "type") == "Electric")) and (source.useItem())):
		source.addVolatile("gem")
	return null
