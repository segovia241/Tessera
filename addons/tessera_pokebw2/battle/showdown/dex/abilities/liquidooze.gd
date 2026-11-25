extends BattleAbility

func on_source_try_heal(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	battle.debug(("Heal is occurring: " + JS.string(target) + " <- " + JS.string(source) + " :: " + JS.string(JS.getp(effect, "id"))))
	var canOoze: Variant = ["drain", "leechseed", "strengthsap"]
	if JS.includes(canOoze, JS.getp(effect, "id")):
		battle.damage(damage)
		return 0
	return null
