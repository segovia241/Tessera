extends BattleAbility

func on_damage(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if (not (JS.getp(effect, "effectType") == "Move")):
		if (JS.getp(effect, "effectType") == "Ability"):
			battle.add("-activate", source, ("ability: " + JS.getp(effect, "name")))
		return false
	return null
