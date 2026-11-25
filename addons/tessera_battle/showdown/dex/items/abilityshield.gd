extends BattleItem

func on_set_ability(battle: Variant, ability: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((((null if JS.nullish(effect) else JS.getp(effect, "effectType")) == "Ability")) and ((not (JS.getp(effect, "name") == "Trace")))):
		battle.add("-ability", source, effect)
	battle.add("-block", target, "item: Ability Shield")
	return JS.NULL
