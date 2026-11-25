extends BattleAbility

func on_weather_modify_damage(battle: Variant, damage: Variant = null, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	JS.call_fn(JS.getp((battle.dex.conditions.getByID("sunnyday")), "onWeatherModifyDamage"), battle, [damage, attacker, defender, move])
	return damage
