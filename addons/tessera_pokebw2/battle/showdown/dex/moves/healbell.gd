extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	battle.add("-activate", source, "move: Heal Bell")
	var success: Variant = false
	var allies: Variant = ([] + JS.iter(target.side.pokemon) + JS.iter(((null if JS.nullish(target.side.allySide) else target.side.allySide.pokemon) if JS.truthy((null if JS.nullish(target.side.allySide) else target.side.allySide.pokemon)) else [])))
	var _it1: Variant = allies
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var ally: Variant = _it1[_i2]
		_i2 += 1
		if (((not JS.seq(ally, source))) and (not (battle.suppressingAbility(ally)))):
			if ally.hasAbility("soundproof"):
				battle.add("-immune", ally, "[from] ability: Soundproof")
				continue
			if ally.hasAbility("goodasgold"):
				battle.add("-immune", ally, "[from] ability: Good as Gold")
				continue
		if ally.cureStatus():
			success = true
	return success
