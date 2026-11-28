extends BattleItem
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_take_item(battle: Variant, item: Variant = null, source: Variant = null) -> Variant:
	return ((not (JS.truthy(JS.getp(item, "megaStone")))) or (((not (JS.getp(JS.getp(item, "megaStone"), JS.getp(source.baseSpecies, "name")))) and (not (JS.includes(JS.values(JS.getp(item, "megaStone")), JS.getp(source.baseSpecies, "name")))))))
