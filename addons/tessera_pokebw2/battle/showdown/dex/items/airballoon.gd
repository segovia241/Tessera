extends BattleItem
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, target: Variant = null) -> Variant:
	if ((not (target.ignoringItem())) and (not (battle.field.getPseudoWeather("gravity")))):
		battle.add("-item", target, "Air Balloon")
	return null

func on_damaging_hit(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	battle.add("-enditem", target, "Air Balloon")
	target.item = ""
	battle.clearEffectState(target.itemState)
	battle.runEvent("AfterUseItem", target, JS.NULL, JS.NULL, battle.dex.items.get_("airballoon"))
	return null

func on_after_sub_damage(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	battle.debug(("effect: " + JS.string(JS.getp(effect, "id"))))
	if (JS.getp(effect, "effectType") == "Move"):
		battle.add("-enditem", target, "Air Balloon")
		target.item = ""
		battle.clearEffectState(target.itemState)
		battle.runEvent("AfterUseItem", target, JS.NULL, JS.NULL, battle.dex.items.get_("airballoon"))
	return null
