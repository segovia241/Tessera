extends BattleItem

func on_effectiveness(battle: Variant, typeMod: Variant = null, target: Variant = null, type: Variant = null, move: Variant = null) -> Variant:
	if not (target):
		return null
	if ((((JS.truthy(JS.getp(target.volatiles, "ingrain"))) or (JS.truthy(JS.getp(target.volatiles, "smackdown"))))) or (battle.field.getPseudoWeather("gravity"))):
		return null
	if (((JS.getp(move, "type") == "Ground")) and (target.hasType("Flying"))):
		return 0
	return null

func on_modify_spe(battle: Variant, spe: Variant = null) -> Variant:
	return battle.chainModify(0.5)
