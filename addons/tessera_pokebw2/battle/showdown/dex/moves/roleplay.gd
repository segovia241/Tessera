extends BattleMove

func on_try_hit(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	if JS.seq(target.ability, source.ability):
		return false
	if ((JS.truthy(JS.getp(JS.getp(target.getAbility(), "flags"), "failroleplay"))) or (JS.truthy(JS.getp(JS.getp(source.getAbility(), "flags"), "cantsuppress")))):
		return false
	return null

func on_hit(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	var oldAbility: Variant = source.setAbility(target.ability, target)
	if not (JS.truthy(oldAbility)):
		return oldAbility
	return null
