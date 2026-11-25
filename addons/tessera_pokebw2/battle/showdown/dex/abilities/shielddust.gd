extends BattleAbility

func on_modify_secondaries(battle: Variant, secondaries: Variant = null) -> Variant:
	battle.debug("Shield Dust prevent secondary")
	var _f1: Variant = func(effect: Variant = null) -> Variant:
		return (not not (JS.truthy(JS.getp(effect, "self"))))
	return JS.filter(secondaries, _f1)
