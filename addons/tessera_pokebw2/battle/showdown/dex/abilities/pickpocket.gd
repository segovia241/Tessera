extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_after_move_secondary(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if ((((source) and ((not JS.seq(source, target))))) and (JS.truthy((null if JS.nullish(move) else JS.getp(JS.getp(move, "flags"), "contact"))))):
		if ((((((JS.truthy(target.item)) or (JS.truthy(target.switchFlag)))) or (target.forceSwitchFlag))) or (JS.seq(source.switchFlag, true))):
			return null
		var yourItem: Variant = source.takeItem(target)
		if not (yourItem):
			return null
		if not (target.setItem(yourItem)):
			source.item = JS.getp(yourItem, "id")
			return null
		battle.add("-enditem", source, yourItem, "[silent]", "[from] ability: Pickpocket", ("[of] " + JS.string(source)))
		battle.add("-item", target, yourItem, "[from] ability: Pickpocket", ("[of] " + JS.string(source)))
	return null
