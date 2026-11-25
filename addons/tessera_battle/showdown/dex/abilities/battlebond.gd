extends BattleAbility

func on_source_after_faint(battle: Variant, length: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if source.bondTriggered:
		return null
	if (not ((null if JS.nullish(effect) else JS.getp(effect, "effectType")) == "Move")):
		return null
	if ((((((JS.seq(JS.getp(source.species, "id"), "greninjabond")) and (JS.truthy(source.hp)))) and (not (source.transformed)))) and (JS.truthy(source.side.foePokemonLeft()))):
		battle.boost({"atk": 1, "spa": 1, "spe": 1}, source, source, battle.effect)
		battle.add("-activate", source, "ability: Battle Bond")
		source.bondTriggered = true
	return null

func on_modify_move(battle: Variant, move: Variant = null, attacker: Variant = null) -> Variant:
	if ((((JS.seq(JS.getp(move, "id"), "watershuriken")) and ((JS.getp(attacker.species, "name") == "Greninja-Ash")))) and (not (attacker.transformed))):
		JS.setp(move, "multihit", 3)
	return null
