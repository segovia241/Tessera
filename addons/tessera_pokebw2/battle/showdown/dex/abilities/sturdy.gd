extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try_hit(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if JS.getp(move, "ohko"):
		battle.add("-immune", pokemon, "[from] ability: Sturdy")
		return JS.NULL
	return null

func on_damage(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((((JS.seq(target.hp, target.maxhp)) and ((damage >= JS.to_num(target.hp))))) and (((null if JS.nullish(effect) else JS.getp(effect, "effectType")) == "Move"))):
		battle.add("-ability", target, "Sturdy")
		return (target.hp - 1)
	return null
