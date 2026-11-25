extends BattleAbility

func on_source_after_faint(battle: Variant, length: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((null if JS.nullish(effect) else JS.getp(effect, "effectType")) == "Move"):
		battle.boost({"spa": length}, source)
	return null
