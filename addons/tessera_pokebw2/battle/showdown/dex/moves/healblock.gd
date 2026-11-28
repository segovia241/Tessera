extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func condition__duration_callback(battle: Variant, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if JS.seq((null if JS.nullish(effect) else JS.getp(effect, "name")), "Psychic Noise"):
		return 2
	if (null if JS.nullish(source) else source.hasAbility("persistent")):
		battle.add("-activate", source, "ability: Persistent", "[move] Heal Block")
		return 7
	return 5

func condition__on_start(battle: Variant, pokemon: Variant = null, source: Variant = null) -> Variant:
	battle.add("-start", pokemon, "move: Heal Block")
	source.moveThisTurnResult = true
	return null

func condition__on_disable_move(battle: Variant, pokemon: Variant = null) -> Variant:
	var _it1: Variant = pokemon.moveSlots
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var moveSlot: Variant = _it1[_i2]
		_i2 += 1
		if JS.truthy(JS.getp(JS.getp(battle.dex.moves.get_(JS.getp(moveSlot, "id")), "flags"), "heal")):
			pokemon.disableMove(JS.getp(moveSlot, "id"))
	return null

func condition__on_before_move(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if ((((JS.truthy(JS.getp(JS.getp(move, "flags"), "heal"))) and (not (JS.getp(move, "isZ"))))) and (not (JS.getp(move, "isMax")))):
		battle.add("cant", pokemon, "move: Heal Block", move)
		return false
	return null

func condition__on_modify_move(battle: Variant, move: Variant = null, pokemon: Variant = null) -> Variant:
	if ((((JS.truthy(JS.getp(JS.getp(move, "flags"), "heal"))) and (not (JS.getp(move, "isZ"))))) and (not (JS.getp(move, "isMax")))):
		battle.add("cant", pokemon, "move: Heal Block", move)
		return false
	return null

func condition__on_end(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-end", pokemon, "move: Heal Block")
	return null

func condition__on_try_heal(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((JS.truthy(effect)) and (((JS.seq(JS.getp(effect, "id"), "zpower")) or (JS.getp((effect), "isZ"))))):
		return damage
	if ((((((source) and ((not JS.seq(target, source))))) and ((not JS.seq(target.hp, target.maxhp))))) and ((JS.getp(effect, "name") == "Pollen Puff"))):
		battle.attrLastMove("[still]")
		battle.add("cant", source, "move: Heal Block", effect)
		return JS.NULL
	return false

func condition__on_restart(battle: Variant, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((null if JS.nullish(effect) else JS.getp(effect, "name")) == "Psychic Noise"):
		return null
	battle.add("-fail", target, "move: Heal Block")
	if not (source.moveThisTurnResult):
		source.moveThisTurnResult = false
	return null
