extends BattleAbility

func on_prepare_hit(battle: Variant, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if (((((((((((((((JS.getp(move, "category") == "Status")) or (JS.truthy(JS.getp(move, "multihit"))))) or (JS.truthy(JS.getp(JS.getp(move, "flags"), "noparentalbond"))))) or (JS.truthy(JS.getp(JS.getp(move, "flags"), "charge"))))) or (JS.truthy(JS.getp(JS.getp(move, "flags"), "futuremove"))))) or (JS.getp(move, "spreadHit")))) or (JS.getp(move, "isZ")))) or (JS.getp(move, "isMax"))):
		return null
	JS.setp(move, "multihit", 2)
	JS.setp(move, "multihitType", "parentalbond")
	return null

func on_source_modify_secondaries(battle: Variant, secondaries: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if ((((JS.seq(JS.getp(move, "multihitType"), "parentalbond")) and (JS.seq(JS.getp(move, "id"), "secretpower")))) and ((JS.to_num(JS.getp(move, "hit")) < 2))):
		var _f1: Variant = func(effect: Variant = null) -> Variant:
			return JS.seq(JS.getp(effect, "volatileStatus"), "flinch")
		return JS.filter(secondaries, _f1)
	return null
