extends BattleAbility

func on_modify_weight(battle: Variant, weighthg: Variant = null) -> Variant:
	return JS.call_fn(battle.trunc, battle, [JS.div(weighthg, 2)])
