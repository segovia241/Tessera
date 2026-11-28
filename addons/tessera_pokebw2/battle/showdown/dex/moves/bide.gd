extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func before_move_callback(battle: Variant, pokemon: Variant = null) -> Variant:
	if JS.truthy(JS.getp(pokemon.volatiles, "bide")):
		return true
	return null

func condition__on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	JS.setp(battle.effectState, "totalDamage", 0)
	battle.add("-start", pokemon, "move: Bide")
	return null

func condition__on_damage(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if (((not ((null if JS.nullish(move) else JS.getp(move, "effectType")) == "Move"))) or (not (source))):
		return null
	JS.setp(battle.effectState, "totalDamage", JS.add(JS.getp(battle.effectState, "totalDamage"), damage))
	JS.setp(battle.effectState, "lastDamageSource", source)
	return null

func condition__on_before_move(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if JS.seq(JS.getp(battle.effectState, "duration"), 1):
		battle.add("-end", pokemon, "move: Bide")
		target = JS.getp(battle.effectState, "lastDamageSource")
		if ((not (target)) or (not (JS.truthy(JS.getp(battle.effectState, "totalDamage"))))):
			battle.attrLastMove("[still]")
			battle.add("-fail", pokemon)
			return false
		if not (target.isActive):
			var possibleTarget: Variant = battle.getRandomTarget(pokemon, battle.dex.moves.get_("pound"))
			if not (possibleTarget):
				battle.add("-miss", pokemon)
				return false
			target = possibleTarget
		var moveData: Variant = {"id": "bide", "name": "Bide", "accuracy": true, "damage": (JS.to_num(JS.getp(battle.effectState, "totalDamage")) * 2), "category": "Physical", "priority": 1, "flags": {"contact": 1, "protect": 1}, "effectType": "Move", "type": "Normal"}
		battle.actions.tryMoveHit(target, pokemon, moveData)
		pokemon.removeVolatile("bide")
		return false
	battle.add("-activate", pokemon, "move: Bide")
	return null

func condition__on_move_aborted(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.removeVolatile("bide")
	return null

func condition__on_end(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-end", pokemon, "move: Bide", "[silent]")
	return null
