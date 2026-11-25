extends BattleMove

func on_try(battle: Variant, source: Variant = null, target: Variant = null) -> Variant:
	if not (JS.truthy(target.side.addSlotCondition(target, "futuremove"))):
		return false
	JS.assign(JS.getp(JS.getp(target.side.slotConditions, target.position), "futuremove"), {"move": "futuresight", "source": source, "moveData": {"id": "futuresight", "name": "Future Sight", "accuracy": 100, "basePower": 120, "category": "Special", "priority": 0, "flags": {"allyanim": 1, "metronome": 1, "futuremove": 1}, "ignoreImmunity": false, "effectType": "Move", "type": "Psychic"}})
	battle.add("-start", source, "move: Future Sight")
	return battle.NOT_FAIL
