extends BattleMove

func on_try_immunity(battle: Variant, target: Variant = null) -> Variant:
	if ((JS.seq(target.ability, "truant")) or (JS.seq(target.ability, "insomnia"))):
		return false
	return null

func on_try_hit(battle: Variant, target: Variant = null) -> Variant:
	if JS.truthy(JS.getp(JS.getp(target.getAbility(), "flags"), "cantsuppress")):
		return false
	return null

func on_hit(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	var oldAbility: Variant = target.setAbility("insomnia")
	if not (JS.truthy(oldAbility)):
		return oldAbility
	if JS.seq(target.status, "slp"):
		target.cureStatus()
	return null
