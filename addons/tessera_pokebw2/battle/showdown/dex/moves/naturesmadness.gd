extends BattleMove

func damage_callback(battle: Variant, pokemon: Variant = null, target: Variant = null) -> Variant:
	return JS.call_fn(battle.clampIntRange, battle, [JS.floor_(JS.div(target.getUndynamaxedHP(), 2)), 1])
