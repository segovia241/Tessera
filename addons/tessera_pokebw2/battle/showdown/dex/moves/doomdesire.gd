extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try(battle: Variant, source: Variant = null, target: Variant = null) -> Variant:
	if not (JS.truthy(target.side.addSlotCondition(target, "futuremove"))):
		return false
	JS.assign(JS.getp(JS.getp(target.side.slotConditions, target.position), "futuremove"), {"move": "doomdesire", "source": source, "moveData": {"id": "doomdesire", "name": "Doom Desire", "accuracy": 100, "basePower": 140, "category": "Special", "priority": 0, "flags": {"metronome": 1, "futuremove": 1}, "effectType": "Move", "type": "Steel"}})
	battle.add("-start", source, "Doom Desire")
	return battle.NOT_FAIL
