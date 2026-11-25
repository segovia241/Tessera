extends BattleAbility

func on_modify_move(battle: Variant, move: Variant = null, pokemon: Variant = null) -> Variant:
	if ((JS.truthy(JS.getp(move, "secondaries"))) and (not (JS.getp(move, "hasSheerForceBoost")))):
		JS.del(move, "secondaries")
		JS.del(move, "self")
		if JS.seq(JS.getp(move, "id"), "clangoroussoulblaze"):
			JS.del(move, "selfBoost")
		JS.setp(move, "hasSheerForce", true)
	return null

func on_base_power(battle: Variant, basePower: Variant = null, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if ((JS.getp(move, "hasSheerForce")) or (JS.getp(move, "hasSheerForceBoost"))):
		return battle.chainModify([5325, 4096])
	return null
