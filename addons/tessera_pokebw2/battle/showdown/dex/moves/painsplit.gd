extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit(battle: Variant, target: Variant = null, pokemon: Variant = null) -> Variant:
	var targetHP: Variant = target.getUndynamaxedHP()
	var _t1: Variant = JS.floor_(JS.div(((targetHP + pokemon.hp)), 2))
	var averagehp: Variant = (_t1 if JS.truthy(_t1) else 1)
	var targetChange: Variant = (targetHP - averagehp)
	target.sethp((target.hp - targetChange))
	battle.add("-sethp", target, target.getHealth, "[from] move: Pain Split", "[silent]")
	pokemon.sethp(averagehp)
	battle.add("-sethp", pokemon, pokemon.getHealth, "[from] move: Pain Split")
	return null
