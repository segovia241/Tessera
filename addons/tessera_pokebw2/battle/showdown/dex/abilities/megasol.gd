extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_weather_modify_damage(battle: Variant, damage: Variant = null, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	JS.call_fn(JS.getp((battle.dex.conditions.getByID("sunnyday")), "onWeatherModifyDamage"), battle, [damage, attacker, defender, move])
	return damage
