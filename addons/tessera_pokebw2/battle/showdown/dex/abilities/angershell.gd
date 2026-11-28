extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_damage(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	JS.setp(battle.effectState, "checkedAngerShell", (not (((((JS.getp(effect, "effectType") == "Move")) and (not (JS.truthy(JS.getp(effect, "multihit")))))) and (not (battle.suppressingSecondaries())))))
	return null

func on_try_eat_item(battle: Variant, item: Variant = null) -> Variant:
	var healingItems: Variant = ["aguavberry", "enigmaberry", "figyberry", "iapapaberry", "magoberry", "sitrusberry", "wikiberry", "oranberry", "berryjuice"]
	if JS.includes(healingItems, JS.getp(item, "id")):
		return JS.getp(battle.effectState, "checkedAngerShell")
	return true

func on_after_move_secondary(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	JS.setp(battle.effectState, "checkedAngerShell", true)
	if ((((((not (source)) or (JS.seq(source, target)))) or (not (JS.truthy(target.hp))))) or (not (JS.truthy(JS.getp(move, "totalDamage"))))):
		return null
	var lastAttackedBy: Variant = target.getLastAttackedBy()
	if not (JS.truthy(lastAttackedBy)):
		return null
	var damage: Variant = (JS.getp(move, "totalDamage") if JS.truthy(JS.getp(move, "multihit")) else JS.getp(lastAttackedBy, "damage"))
	if (((JS.to_num(target.hp) <= JS.div(target.maxhp, 2))) and (((target.hp + damage) > JS.div(target.maxhp, 2)))):
		battle.boost({"atk": 1, "spa": 1, "spe": 1, "def": -1, "spd": -1}, target, target)
	return null
