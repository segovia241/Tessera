extends BattleAbility

func on_damaging_hit(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	var sourceAbility: Variant = source.getAbility()
	if ((JS.truthy(JS.getp(JS.getp(sourceAbility, "flags"), "cantsuppress"))) or (JS.seq(JS.getp(sourceAbility, "id"), "lingeringaroma"))):
		return null
	if battle.checkMoveMakesContact(move, source, target, (not source.isAlly(target))):
		source.setAbility("lingeringaroma", target)
	return null
