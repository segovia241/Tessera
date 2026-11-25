extends BattleAbility

func on_immunity(battle: Variant, type: Variant = null, pokemon: Variant = null) -> Variant:
	if (type == "hail"):
		return false
	return null

func on_modify_accuracy(battle: Variant, accuracy: Variant = null) -> Variant:
	if (not (JS.type_of(accuracy) == "number")):
		return null
	if battle.field.isWeather(["hail", "snowscape"]):
		battle.debug("Snow Cloak - decreasing accuracy")
		return battle.chainModify([3277, 4096])
	return null
