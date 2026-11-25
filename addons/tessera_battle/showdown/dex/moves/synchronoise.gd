extends BattleMove

func on_try_immunity(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	var _f1: Variant = func(type: Variant = null) -> Variant:
		return (not (type == "???"))
	return target.hasType(JS.filter(source.getTypes(), _f1))
