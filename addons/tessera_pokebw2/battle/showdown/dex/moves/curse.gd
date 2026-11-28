extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_modify_move(battle: Variant, move: Variant = null, source: Variant = null, target: Variant = null) -> Variant:
	if not (source.hasType("Ghost")):
		JS.setp(move, "target", "self")
	elif ((not (target)) or (source.isAlly(target))):
		JS.setp(move, "target", "randomNormal")
	return null

func on_try_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if not (source.hasType("Ghost")):
		JS.del(move, "volatileStatus")
		JS.del(move, "onHit")
		JS.setp(move, "self", {"boosts": {"spe": -1, "atk": 1, "def": 1}})
	elif ((JS.getp(move, "volatileStatus")) and (JS.truthy(JS.getp(target.volatiles, "curse")))):
		return false
	return null

func on_hit(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	battle.directDamage(JS.div(source.maxhp, 2), source, source)
	return null

func condition__on_start(battle: Variant, pokemon: Variant = null, source: Variant = null) -> Variant:
	battle.add("-start", pokemon, "Curse", ("[of] " + JS.string(source)))
	return null

func condition__on_residual(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.damage(JS.div(pokemon.baseMaxhp, 4))
	return null
