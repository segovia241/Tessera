extends BattleMove

func on_try_hit(battle: Variant, target: Variant = null) -> Variant:
	if ((((JS.truthy(JS.getp(JS.getp(target.getAbility(), "flags"), "cantsuppress"))) or (JS.seq(target.ability, "simple")))) or (JS.seq(target.ability, "truant"))):
		return false
	return null

func on_hit(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	var oldAbility: Variant = target.setAbility("simple")
	if not (JS.truthy(oldAbility)):
		return oldAbility
	return null
