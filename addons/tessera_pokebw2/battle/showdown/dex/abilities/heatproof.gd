extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_source_modify_atk(battle: Variant, atk: Variant = null, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if (JS.getp(move, "type") == "Fire"):
		battle.debug("Heatproof Atk weaken")
		return battle.chainModify(0.5)
	return null

func on_source_modify_sp_a(battle: Variant, atk: Variant = null, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if (JS.getp(move, "type") == "Fire"):
		battle.debug("Heatproof SpA weaken")
		return battle.chainModify(0.5)
	return null

func on_damage(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if JS.seq((null if JS.nullish(effect) else JS.getp(effect, "id")), "brn"):
		return JS.div(damage, 2)
	return null
