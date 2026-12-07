extends TTest
## Wild battles (`addons/tessera_pokebw2/battle/wild/`): Black 2 / White 2's formulas against
## numbers worked out from pokebw2's C (capture, shakes, critical capture, escape, experience,
## lost money, day period), the setup made from the party's current state, the engine on the real
## simulator (state at the start, Ball, Run, medicine, experience and levels, a loss, exact replay)
## and the whole battle from the field through `TBw2WildBattle` and the battle screen (caught into
## the party and into a box, won with the results written back, ran, blacked out and healed at the
## heal point), with the session's thread closed every time.

const SEED: String = "sodium,00112233445566778899aabbccddeeff"
const WAIT_SECONDS: float = 60.0


class Script_Rng:
	extends RefCounted
	var values: Array[int] = []
	var asked: Array[int] = []

	func _init(list: Array[int]) -> void:
		values = list

	func next(n: int) -> int:
		asked.append(n)
		return values.pop_front() if not values.is_empty() else 0


func run() -> void:
	time_limit = 280.0
	TGameBoot.ensure()
	_test_fixed_point()
	_test_battlebacks()
	_test_capture()
	_test_escape()
	_test_experience()
	_test_money_and_night()
	_test_setup()
	await _test_engine_start_and_ball()
	await _test_engine_run_and_medicine()
	await _test_engine_battle_items()
	await _test_engine_experience()
	await _test_engine_loss_and_replay()
	await _test_engine_raid_and_weather()
	await _test_engine_raid_shield()
	_test_spanish_contractions()
	await _test_field_caught()
	await _test_field_caught_to_box()
	await _test_field_raid_caught()
	await _test_field_won()
	await _test_trainer_won()
	await _test_field_ran()
	await _test_field_heal()
	await _test_field_battle_item()
	await _test_field_blackout()
	await _test_field_can_lose()
	for i: int in 10:
		await process_frame
	check_eq(TShowdownEngine.open_battles(), 0, "no simulator battle is left open")
	check(not TBw2WildBattle.is_running(), "no wild battle is left active")


func _until(condition: Callable, seconds: float = WAIT_SECONDS) -> bool:
	var start: int = Time.get_ticks_msec()
	while not condition.call() and Time.get_ticks_msec() - start < int(seconds * 1000.0):
		await process_frame
	return condition.call()


func _test_fixed_point() -> void:
	check_eq(TBw2Fx.of(1.5), 6144, "fx: FX32_CONST(1.5)")
	check_eq(TBw2Fx.of(0.3), 1229, "fx: FX32_CONST(0.3) rounds to the nearest")
	check_eq(TBw2Fx.sqrt_fx(4 << 12), 2 << 12, "fx: FX_Sqrt(4) is 2")
	check_eq(TBw2Fx.div(TBw2Fx.of(255.0), TBw2Fx.of(85.0)), TBw2Fx.of(3.0), "fx: FX_Div(255, 85) is 3")
	check_eq(TBw2Fx.fixed_round(55, 0x1800), 82, "fx: fixed_round(55, 1.5) as btl_calc.c")
	check_eq(TBw2Fx.fixed_round(51, 0x1b33), 87, "fx: fixed_round(51, 1.7)")


func _test_capture() -> void:
	var patrat: Dictionary = {"ball": "pokeball", "catch_rate": 255, "max_hp": 16, "hp": 16}
	check_eq(TBw2Capture.capture_value(patrat), 348160, "capture: Patrat at full HP is worth 85.0 (fx32)")
	check_eq(TBw2Capture.shake_threshold(348160), 49802, "capture: its shake threshold out of 65536")
	check_eq(TBw2Capture.capture_value({"catch_rate": 255, "max_hp": 16, "hp": 1}), 1000960, "capture: at 1 HP")
	check_eq(TBw2Capture.shake_threshold(1000960), 64839, "capture: threshold at 1 HP")
	var paralyzed: Dictionary = {"ball": "greatball", "catch_rate": 45, "max_hp": 40, "hp": 20, "status": "par"}
	check_eq(TBw2Capture.capture_value(paralyzed), 276480, "capture: Great Ball, half HP, paralysis")
	check_eq(TBw2Capture.shake_threshold(276480), 47011, "capture: its threshold")
	check_eq(TBw2Capture.capture_value({"ball": "ultraball", "catch_rate": 3, "max_hp": 120, "hp": 30, "status": "slp"}), 51200, "capture: Ultra Ball, catch rate 3, asleep")
	check_eq(TBw2Capture.capture_value({"catch_rate": 45, "max_hp": 40, "hp": 40, "dark_grass": true, "dex_caught": 0}), 18435, "capture: dark grass with nothing caught (x0.3)")
	check_eq(TBw2Capture.shake_threshold(18435), 23886, "capture: its threshold")
	check_eq(TBw2Capture.capture_value({"ball": "timerball", "catch_rate": 45, "max_hp": 40, "hp": 40, "turn": 30}), 245760, "capture: Timer Ball caps at x4")
	check_eq(TBw2Capture.ball_modifier({"ball": "quickball", "turn": 0}), TBw2Fx.of(5.0), "capture: Quick Ball on the first turn")
	check_eq(TBw2Capture.ball_modifier({"ball": "quickball", "turn": 1}), TBw2Fx.ONE, "capture: Quick Ball later")
	check_eq(TBw2Capture.ball_modifier({"ball": "nestball", "level": 5}), TBw2Fx.of(36.0) / 10, "capture: Nest Ball at level 5")
	check_eq(TBw2Capture.ball_modifier({"ball": "netball", "types": PackedStringArray(["Bug"])}), TBw2Fx.of(3.0), "capture: Net Ball on a Bug type")
	check_eq(TBw2Capture.ball_modifier({"ball": "duskball", "dark_place": true}), TBw2Fx.of(3.5), "capture: Dusk Ball in a cave")
	check_eq(TBw2Capture.ball_modifier({"ball": "repeatball", "already_caught": true}), TBw2Fx.of(3.0), "capture: Repeat Ball on a caught species")
	check_eq(TBw2Capture.ball_modifier({"ball": "diveball", "fishing": true}), TBw2Fx.of(3.5), "capture: Dive Ball when fishing")
	var rng: Script_Rng = Script_Rng.new([49801, 49801, 49801])
	var caught: Dictionary = TBw2Capture.attempt(patrat, rng.next)
	check(bool(caught["caught"]) and int(caught["shakes"]) == 3 and not bool(caught["critical"]), "capture: three draws under the threshold catch it")
	check_eq(rng.asked, [65536, 65536, 65536] as Array[int], "capture: with 30 or fewer species caught there is no critical draw")
	rng = Script_Rng.new([49801, 49802])
	var broke: Dictionary = TBw2Capture.attempt(patrat, rng.next)
	check(not bool(broke["caught"]) and int(broke["shakes"]) == 1, "capture: the second draw at the threshold breaks free after one shake")
	rng = Script_Rng.new([6, 100])
	var critical: Dictionary = TBw2Capture.attempt(patrat.merged({"dex_caught": 31}), rng.next)
	check(bool(critical["critical"]) and bool(critical["caught"]) and int(critical["shakes"]) == 1, "capture: a critical capture needs one shake (draw 6 < 7 out of 256)")
	check_eq(rng.asked, [256, 65536] as Array[int], "capture: the critical draw comes first")
	rng = Script_Rng.new([7, 100, 100, 100])
	check(not bool(TBw2Capture.attempt(patrat.merged({"dex_caught": 31}), rng.next)["critical"]), "capture: 7 is not under 7")
	var master: Dictionary = TBw2Capture.attempt({"ball": "masterball", "catch_rate": 3, "max_hp": 300, "hp": 300}, rng.next)
	check(bool(master["caught"]) and int(master["shakes"]) == 3, "capture: the Master Ball always catches, three shakes")
	check_eq(TBw2SpeciesData.catch_rate("Patrat"), 255, "data: Patrat's catch rate from pokebw2")
	check_eq(TBw2SpeciesData.base_exp("Patrat"), 51, "data: Patrat's base experience from pokebw2")
	check_eq(TBw2SpeciesData.catch_rate("Rotom-Wash"), TBw2SpeciesData.catch_rate("Rotom"), "data: a form uses its base species")
	check_eq(TBw2SpeciesData.ev_yield("Abomasnow"), {"hp": 0, "atk": 1, "def": 0, "spa": 1, "spd": 0, "spe": 0} as Dictionary[String, int], "data: EV yield")


func _test_escape() -> void:
	check_eq(TBw2Escape.chance(10, 20, 0), 64, "escape: half the speed gives 64 out of 256")
	check_eq(TBw2Escape.chance(10, 20, 2), 124, "escape: +30 per failed attempt")
	check_eq(TBw2Escape.chance(49, 50, 0), 125, "escape: integer steps of ServerControl_EscapeSub")
	check_eq(TBw2Escape.chance(10, 20, 40), 64 + 900, "escape: attempts count up to 30")
	check_eq(TBw2Escape.chance(21, 20, 0), 256, "escape: faster always escapes")
	var rng: Script_Rng = Script_Rng.new([63])
	check(TBw2Escape.roll(10, 20, 0, rng.next), "escape: a draw of 63 escapes")
	rng = Script_Rng.new([64])
	check(not TBw2Escape.roll(10, 20, 0, rng.next), "escape: a draw of 64 does not")
	rng = Script_Rng.new([])
	check(TBw2Escape.roll(30, 20, 0, rng.next) and rng.asked.is_empty(), "escape: faster draws nothing")
	check_eq(TBw2Escape.sure("smokeball", ""), "item", "escape: Smoke Ball")
	check_eq(TBw2Escape.sure("", "runaway"), "ability", "escape: Run Away")


func _test_experience() -> void:
	check_eq(TBw2Experience.base_gain(173, 10), 346, "exp: base experience x level / 5")
	check_eq(TBw2Experience.scale(20, 50, 2, 1000000), 1, "exp: a level 2 foe gives a level 50 Pokémon 1")
	check_eq(TBw2Experience.scale(20, 5, 2, 1000000), 13, "exp: scaled for a level 5 Pokémon")
	check_eq(TBw2Experience.scale(1038, 5, 30, 1000000), 3133, "exp: a level 30 foe and a level 5 Pokémon")
	check_eq(TBw2Experience.scale(5100, 1, 100, 1000000), 25109, "exp: level 100 foe, level 1 Pokémon")
	check_eq(TBw2Experience.scale(5100, 1, 100, 1000), 1000, "exp: capped at the experience of level 100")
	var one: Array[Dictionary] = [{"faced": true, "level": 10}]
	check_eq(TBw2Experience.award(62, 10, one), PackedInt32Array([125]), "exp: one participant gets it all")
	var two: Array[Dictionary] = [{"faced": true, "level": 10}, {"faced": true, "level": 10}, {"faced": false, "level": 10}]
	var split: PackedInt32Array = TBw2Experience.award(62, 10, two)
	check(split[0] == split[1] and split[0] == TBw2Experience.scale(62, 10, 10, 0) and split[2] == 0, "exp: split between those that faced it")
	var shared: Array[Dictionary] = [{"faced": true, "level": 10}, {"faced": false, "level": 10, "item": "expshare"}]
	var with_share: PackedInt32Array = TBw2Experience.award(62, 10, shared)
	check(with_share[0] == TBw2Experience.scale(62, 10, 10, 0) and with_share[1] == TBw2Experience.scale(62, 10, 10, 0), "exp: an Exp. Share holder takes half (124 / 2 each)")
	var fainted: Array[Dictionary] = [{"faced": true, "level": 10, "fainted": true}, {"faced": true, "level": 10}]
	check_eq(TBw2Experience.award(62, 10, fainted), PackedInt32Array([0, 125]), "exp: a fainted Pokémon gets nothing and its share is not lost")
	var egg: Array[Dictionary] = [{"faced": true, "level": 10, "item": "luckyegg"}]
	check_eq(TBw2Experience.award(62, 10, egg), PackedInt32Array([TBw2Fx.fixed_round(125, 0x1800)]), "exp: Lucky Egg x1.5")
	var traded: Array[Dictionary] = [{"faced": true, "level": 10, "traded": true}]
	check_eq(TBw2Experience.award(62, 10, traded), PackedInt32Array([TBw2Fx.fixed_round(125, 0x1800)]), "exp: another trainer's Pokémon x1.5")
	var evs: Dictionary[String, int] = {"hp": 0, "atk": 250, "def": 0, "spa": 0, "spd": 0, "spe": 0}
	var added: Dictionary[String, int] = TBw2Experience.add_evs(evs, {"hp": 0, "atk": 2, "def": 0, "spa": 0, "spd": 0, "spe": 1}, "machobrace", false, 252, 510)
	check(evs["atk"] == 252 and evs["spe"] == 2 and added["atk"] == 2, "exp: EVs doubled by the Macho Brace, capped per stat")
	var power: Dictionary[String, int] = {"hp": 0, "atk": 0, "def": 0, "spa": 0, "spd": 0, "spe": 0}
	TBw2Experience.add_evs(power, {"hp": 1, "atk": 0, "def": 0, "spa": 0, "spd": 0, "spe": 0}, "powerweight", true, 252, 510)
	check_eq(power["hp"], 10, "exp: Power Weight +4, then Pokérus x2")


func _test_money_and_night() -> void:
	check_eq(TBw2WildBattle.lost_money(0, 12, 5000), 96, "blackout: highest level x 4 x 2 with no badge")
	check_eq(TBw2WildBattle.lost_money(8, 50, 100000), 6000, "blackout: x30 with eight badges")
	check_eq(TBw2WildBattle.lost_money(3, 50, 100), 100, "blackout: never more than the money carried")
	check(TBw2WildBattle.is_night(0, 20) and TBw2WildBattle.is_night(0, 4) and not TBw2WildBattle.is_night(0, 5), "night: spring from 20 to 5")
	check(TBw2WildBattle.is_night(3, 19) and not TBw2WildBattle.is_night(1, 20), "night: winter from 19, summer from 21")
	check_eq(TBw2WildBattle.environment_of({"terrain": TBw2WildBattle.TERRAIN_WATER}), "water", "environment: from the terrain")
	check_eq(TBw2WildBattle.environment_of({"terrain": TBw2WildBattle.TERRAIN_WATER, "environment": "cave"}), "cave", "environment: given")


## The 1-based number of the first move of `pokemon` that does damage.
func _attack(pokemon: TPokemon) -> int:
	for i: int in pokemon.moves.size():
		var move: BattleMove = BattleDex.get_move(pokemon.moves[i])
		if move != null and move.category != "Status":
			return i + 1
	return 1


## A Patrat that only knows Tackle (the wild AI always attacks).
func _tackler(level: int) -> TPokemon:
	var patrat: TPokemon = _pokemon("Patrat", level)
	patrat.moves = PackedStringArray(["tackle"])
	patrat.pp_ups = PackedInt32Array([0])
	patrat.move_pp = PackedInt32Array([0])
	patrat.restore_pp()
	return patrat


func _pokemon(species: String, level: int, seed_value: int = 7) -> TPokemon:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var pokemon: TPokemon = TPokemon.create(species, level, rng)
	pokemon.ot_name = "Hilda"
	return pokemon


func _test_setup() -> void:
	var party: TParty = TParty.new()
	var fainted: TPokemon = _pokemon("Pikachu", 20)
	fainted.hp = 0
	party.add(fainted)
	var egg: TPokemon = _pokemon("Eevee", 1)
	egg.egg = true
	party.add(egg)
	var snivy: TPokemon = _pokemon("Snivy", 12)
	snivy.nickname = "Leafy"
	snivy.hp = 20
	snivy.status = "par"
	snivy.item = "oranberry"
	snivy.nature = "Timid"
	snivy.evs["spe"] = 40
	snivy.move_pp[0] = 3
	snivy.pp_ups[0] = 2
	party.add(snivy)
	var wild: Array[TPokemon] = [_pokemon("Patrat", 3)]
	var made: TBw2WildSetup = TBw2WildSetup.build(party, wild, {"can_run": false}, null, "Hilda")
	check(made != null, "setup: built from a party with one able Pokémon")
	check_eq(made.indices, PackedInt32Array([2, 0]), "setup: the able member leads, the fainted follows, the egg stays out")
	var team: PackedStringArray = TBattleSetup.team_members(made.setup.teams["p1"])
	check(team.size() == 2 and team[0].to_lower().begins_with("leafy|snivy|oranberry|"), "setup: nickname, species and held item in the team (%s)" % team[0].left(40))
	check(team[0].contains("|Timid|") and team[0].contains(",,,,,40|"), "setup: nature and EVs in the team")
	var data: Dictionary = (made.setup.options["wild"]["party"] as Array)[0]
	check(int(data["hp"]) == 20 and String(data["status"]) == "par", "setup: current HP and status go to the engine")
	check(int((data["pp"] as Array)[0]) == 3 and int((data["max_pp"] as Array)[0]) == snivy.move_max_pp(0), "setup: current PP and the PP Ups' maximum")
	check_eq(int((made.setup.options["wild"]["party"] as Array)[1]["hp"]), 0, "setup: the fainted member enters fainted")
	check_eq((data["exp_table"] as Array).size(), 101, "setup: the experience curve for every level")
	check(not bool(made.setup.options["wild"]["context"]["can_run"]), "setup: can_run reaches the engine")
	check_eq(made.setup.seat_of("p2"), TBattleSetup.Seat.AI, "setup: the wild side is the computer")
	var nobody: TParty = TParty.new()
	nobody.add(fainted)
	check(TBw2WildSetup.build(nobody, wild) == null, "setup: none when nobody can fight")


class Battle:
	extends RefCounted
	var made: TBw2WildSetup
	var engine: TBw2WildEngine
	var session: TBattleSession
	var client: TBattleLocalClient
	var lines: PackedStringArray = PackedStringArray()
	var rejected: PackedStringArray = PackedStringArray()
	var ended: bool = false

	func on_events(events: Array[TBattleEvent]) -> void:
		for event: TBattleEvent in events:
			lines.append(event.line)

	func on_ended(_winner: String) -> void:
		ended = true

	func on_rejected(message: String) -> void:
		rejected.append(message)

	func has_line(prefix: String) -> bool:
		for line: String in lines:
			if line.begins_with(prefix):
				return true
		return false

	func count_lines(prefix: String) -> int:
		var count: int = 0
		for line: String in lines:
			if line.begins_with(prefix):
				count += 1
		return count


func _battle(party: TParty, wild: Array[TPokemon], context: Dictionary = {}) -> Battle:
	var battle: Battle = Battle.new()
	battle.made = TBw2WildSetup.build(party, wild, context, TBag.current(), "Hilda")
	battle.made.setup.battle_seed = SEED
	battle.engine = battle.made.make_engine()
	battle.session = TBattleSession.new(battle.made.setup, battle.engine)
	battle.session.set_ai("p2", TBw2WildAI.new(SEED + "wild"))
	battle.client = battle.session.client("p1")
	battle.client.events_received.connect(battle.on_events)
	battle.client.ended.connect(battle.on_ended)
	battle.client.choice_rejected.connect(battle.on_rejected)
	battle.session.start()
	await _until(func() -> bool: return battle.client.last_request != null or battle.ended)
	return battle


func _play(battle: Battle, choice: String) -> void:
	var asked: int = battle.client.last_request.rqid if battle.client.last_request != null else -1
	var rejections: int = battle.rejected.size()
	battle.client.choose(choice)
	await _until(func() -> bool:
		return battle.ended or battle.rejected.size() > rejections or (battle.client.last_request != null
			and battle.client.last_request.rqid != asked and battle.session.is_waiting_for("p1")))


func _close_battle(battle: Battle, label: String) -> void:
	await _until(func() -> bool: return not battle.session.has_thread(), 10.0)
	check(not battle.session.has_thread(), "%s: the session's thread is closed" % label)
	battle.session.close()


func _test_engine_start_and_ball() -> void:
	var party: TParty = TParty.new()
	var snivy: TPokemon = _pokemon("Snivy", 12)
	snivy.hp = 20
	snivy.status = "par"
	snivy.move_pp[0] = 7
	party.add(snivy)
	var battle: Battle = await _battle(party, [_pokemon("Patrat", 3)] as Array[TPokemon])
	check(battle.has_line("|switch|p1a: Snivy|Snivy, L12") and battle.lines[battle.lines.find("|start") + 1].ends_with("|20/%d par" % snivy.max_hp()), "engine: the player's Pokémon enters with its HP and status")
	check(not battle.has_line("|teampreview"), "engine: no team preview")
	var request: TBattleRequest = battle.client.last_request
	check(request.active[0].moves[0].pp == 7 and request.active[0].moves[0].max_pp == snivy.move_max_pp(0), "engine: with its PP and its own maximum")
	check_eq(TBw2WildEngine.custom_part("move 1, ball pokeball"), 1, "engine: the wild action of a double battle's choice")
	await _play(battle, "ball masterball")
	check(battle.has_line("|-bw2ball|p2a: Patrat|masterball|3|1|0"), "engine: the Master Ball's line")
	check(battle.ended and battle.engine.outcome == TBw2WildEngine.OUTCOME_CAUGHT, "engine: caught ends the battle")
	check(int(battle.engine.caught.get("index", -1)) == 0 and String(battle.engine.caught.get("ball", "")) == "masterball", "engine: what was caught and with which Ball")
	check(battle.session.record.inputs.has(">p1 ball masterball"), "engine: the throw is in the record")
	await _close_battle(battle, "ball")


func _test_engine_run_and_medicine() -> void:
	var party: TParty = TParty.new()
	var fast: TPokemon = _pokemon("Snivy", 60)
	fast.hp = 10
	party.add(fast)
	var bag: TBag = TBag.current()
	bag.clear()
	bag.add(&"potion", 3)
	var battle: Battle = await _battle(party, [_pokemon("Patrat", 2)] as Array[TPokemon])
	await _play(battle, "item potion 1")
	check(battle.has_line("|-bw2item|Hilda|potion") and battle.has_line("|-bw2healed|p1a: Snivy|30/"), "engine: a Potion heals 20 HP, with its lines")
	check(battle.has_line("|move|p2a: Patrat"), "engine: the medicine spends the turn and the wild Pokémon acts")
	check(battle.session.record.inputs.has(">p1 item potion 1"), "engine: the medicine is in the record")
	await _play(battle, "item potion 9")
	check(battle.rejected.has(TBw2WildEngine.REJECT_INVALID), "engine: a member that does not exist is refused")
	await _play(battle, "run")
	check(battle.has_line("|-bw2run|p1a: Snivy|escaped") and battle.engine.outcome == TBw2WildEngine.OUTCOME_RAN, "engine: faster, it gets away")
	await _close_battle(battle, "run")
	var stuck: Battle = await _battle(party, [_pokemon("Patrat", 2)] as Array[TPokemon], {"can_run": false})
	await _play(stuck, "run")
	check(stuck.rejected.has(TBw2WildEngine.REJECT_NO_RUN) and not stuck.ended, "engine: no running when can_run is false")
	stuck.session.forfeit("p1")
	await _until(func() -> bool: return stuck.ended)
	await _close_battle(stuck, "no run")


## X items, Dire Hit and Guard Spec. as B2W2's `BagItemRaiseStat`, `BagItemDireHit` and
## `BagItemGuardSpec`: used on the Pokémon choosing, refused when they would do nothing.
func _test_engine_battle_items() -> void:
	var party: TParty = TParty.new()
	party.add(_pokemon("Snivy", 40))
	var bag: TBag = TBag.current()
	bag.clear()
	bag.add(&"xattack", 1)
	bag.add(&"direhit", 2)
	bag.add(&"guardspec", 2)
	var battle: Battle = await _battle(party, [_pokemon("Patrat", 2)] as Array[TPokemon])
	await _play(battle, "item xattack 1")
	check(battle.has_line("|-bw2item|Hilda|xattack") and battle.has_line("|-boost|p1a: Snivy|atk|1"), "engine: X Attack raises Attack one stage")
	await _play(battle, "item direhit 1")
	check(battle.has_line("|-start|p1a: Snivy|move: Focus Energy"), "engine: Dire Hit sets the critical-hit flag (Focus Energy's)")
	await _play(battle, "item direhit 1")
	check(battle.rejected.has(TBw2WildEngine.REJECT_NO_EFFECT), "engine: a second Dire Hit is refused")
	check_eq(battle.engine.battle_item_refusal(0, "direhit"), TBw2WildEngine.REJECT_NO_EFFECT, "engine: and the bag can say so first")
	check_eq(battle.engine.battle_item_refusal(0, "xattack"), "", "engine: X Attack can still be used")
	await _play(battle, "item guardspec 1")
	check(battle.has_line("|-sidestart|p1: Hilda|Mist"), "engine: Guard Spec. sets up Mist on the side")
	battle.session.forfeit("p1")
	await _until(func() -> bool: return battle.ended)
	await _close_battle(battle, "battle items")


func _test_engine_experience() -> void:
	var party: TParty = TParty.new()
	var snivy: TPokemon = _pokemon("Snivy", 5)
	party.add(snivy)
	var foe: TPokemon = _pokemon("Patrat", 30)
	foe.hp = 1
	foe.status = "slp"
	var battle: Battle = await _battle(party, [foe] as Array[TPokemon])
	var turns: int = 0
	while not battle.ended and turns < 6:
		await _play(battle, "move %d" % _attack(snivy))
		turns += 1
	var expected: int = TBw2Experience.scale(TBw2Experience.base_gain(51, 30), 5, 30, snivy.experience_at(100))
	check(battle.has_line("|-bw2exp|p1a: Snivy|%d|0" % expected), "engine: the experience of a level 30 Patrat (%d) right after it faints" % expected)
	var faint: int = -1
	var exp_line: int = -1
	for i: int in battle.lines.size():
		if battle.lines[i].begins_with("|faint|p2a"):
			faint = i
		elif battle.lines[i].begins_with("|-bw2exp|"):
			exp_line = i
	check(faint >= 0 and exp_line == faint + 1, "engine: the experience follows the faint")
	var record: Dictionary = battle.engine.results[0]
	var level: int = int(record.get("level", 0))
	check(level > 5 and battle.count_lines("|-bw2level|") == level - 5, "engine: one level line per level gained (now %d)" % level)
	check_eq(int(record.get("experience", 0)), snivy.experience + expected, "engine: the experience is added")
	var learned: Array = record.get("learned", [])
	check(battle.count_lines("|-bw2learn|") == learned.size() and (record.get("moves", []) as Array).size() <= 4, "engine: new moves learned in free slots (%s)" % str(learned))
	var stats: TPokemon = snivy.duplicate_pokemon()
	stats.level = level
	check(battle.has_line("|-bw2level|p1a: Snivy|%d|" % level) and battle.lines[battle.lines.size() - 1].begins_with("|win|"), "engine: the levels come before the win")
	check(int(record.get("hp", 0)) <= stats.max_hp() and int(record.get("hp", 0)) > snivy.hp, "engine: HP grew with the level")
	check(battle.engine.outcome == TBw2WildEngine.OUTCOME_WON, "engine: won")
	await _close_battle(battle, "experience")


func _test_engine_loss_and_replay() -> void:
	var party: TParty = TParty.new()
	var weak: TPokemon = _pokemon("Snivy", 2)
	weak.hp = 1
	party.add(weak)
	var battle: Battle = await _battle(party, [_tackler(100)] as Array[TPokemon])
	var turns: int = 0
	while not battle.ended and turns < 6:
		await _play(battle, "move 1")
		turns += 1
	if not battle.ended:
		battle.session.forfeit("p1")
		await _until(func() -> bool: return battle.ended)
	check(battle.engine.outcome == TBw2WildEngine.OUTCOME_LOST, "engine: the party fainted, the battle is lost")
	check(bool(battle.engine.results[0].get("fainted", false)) and int(battle.engine.results[0].get("hp", -1)) == 0, "engine: the fainted state comes back")
	await _close_battle(battle, "loss")
	var party_b: TParty = TParty.new()
	party_b.add(_pokemon("Snivy", 8))
	var first: Battle = await _battle(party_b, [_pokemon("Patrat", 6)] as Array[TPokemon])
	for choice: String in ["ball pokeball", "move 1", "ball pokeball", "move 1", "ball pokeball"]:
		if first.ended:
			break
		await _play(first, choice)
	if not first.ended:
		first.session.forfeit("p1")
		await _until(func() -> bool: return first.ended)
	await _close_battle(first, "replay")
	var replayed: PackedStringArray = first.session.record.replay(first.made.make_engine())
	check_eq(_untimed(replayed), _untimed(first.session.record.raw_log), "engine: the record replays to the same log (Balls included)")


## A raid's foe is Dynamaxed before the first turn and stays so; the map's weather starts as the
## battle does, as La Base de Sky's `pbPrepareBattle`, and no move replaces it.
func _test_engine_raid_and_weather() -> void:
	check_eq(TBw2WildBattle.field_of(TMapProperties.Weather.THUNDERSTORM), {"battle_weather": "raindance", "battle_terrain": "electricterrain"}, "map weather: a storm is rain and Electric Terrain")
	check_eq(TBw2WildBattle.field_of(TMapProperties.Weather.BLIZZARD), {"battle_weather": "snowscape"}, "map weather: a blizzard is snow")
	check_eq(TBw2WildBattle.field_of(TMapProperties.Weather.FOG), {"battle_terrain": "mistyterrain"}, "map weather: fog is Misty Terrain")
	check(TBw2WildBattle.field_of(TMapProperties.Weather.CLOUDY).is_empty(), "map weather: clouds are nothing")
	var party: TParty = TParty.new()
	var snivy: TPokemon = _pokemon("Snivy", 60)
	snivy.moves = PackedStringArray(["sunnyday", "leafblade"])
	snivy.move_pp = PackedInt32Array([5, 15])
	party.add(snivy)
	var battle: Battle = await _battle(party, [_pokemon("Patrat", 8)] as Array[TPokemon], {"raid": true, "battle_weather": "raindance"})
	check(battle.has_line("|-start|p2a: Patrat|Dynamax"), "raid: the foe is Dynamaxed before the first turn")
	check(battle.has_line("|-weather|RainDance"), "map weather: the rain starts with the battle")
	await _play(battle, "move 1")
	check(not battle.has_line("|-weather|SunnyDay"), "map weather: Sunny Day does not replace it")
	var refused: int = battle.rejected.size()
	await _play(battle, "ball pokeball")
	check(battle.rejected.size() > refused and not battle.has_line("|-bw2ball"), "raid: no Ball is thrown during the battle")
	for turn: int in 3:
		if battle.ended:
			break
		await _play(battle, "move 2")
	check(not battle.has_line("|-end|p2a: Patrat|Dynamax"), "raid: its Dynamax never ends")
	for turn: int in 12:
		if battle.ended:
			break
		await _play(battle, "move 2")
	check(battle.ended and battle.engine.outcome == TBw2WildEngine.OUTCOME_WON, "raid: won by beating the foe")
	check(not battle.has_line("|-bw2raidagain|"), "raid: fought alone the foe acts once a turn")
	check(TBw2WildEngine.raid_actions_for(1) == 1 and TBw2WildEngine.raid_actions_for(2) == 2 and TBw2WildEngine.raid_actions_for(4) == 2, "raid: against a team (2 or more players) the foe acts twice a turn")
	await _close_battle(battle, "raid")


## A raid's barrier (Sword / Shield): it goes up when the foe's HP reaches the fraction, the hit
## that gets there stops at it, the hits while it is up do little damage and break a segment each,
## and when the last breaks the foe's defences fall; with `raid_actions` 2 the foe acts twice a turn
## (once by default, checked in `_test_engine_raid_and_weather`).
func _test_engine_raid_shield() -> void:
	var party: TParty = TParty.new()
	var snivy: TPokemon = _pokemon("Snivy", 30)
	snivy.moves = PackedStringArray(["tackle"])
	snivy.move_pp = PackedInt32Array([35])
	party.add(snivy)
	var patrat: TPokemon = _pokemon("Patrat", 12)
	patrat.moves = PackedStringArray(["tackle", "leer"])
	patrat.move_pp = PackedInt32Array([35, 30])
	var battle: Battle = await _battle(party, [patrat] as Array[TPokemon], {"raid": true, "raid_shields": 2, "raid_shield_at": [0.5], "raid_actions": 2})
	var drops: Array[int] = []
	var shield_drop: int = -1
	for turn: int in 12:
		if battle.ended or battle.count_lines("|-bw2raidbreak|p2a: Patrat|0") > 0:
			break
		await _play(battle, "move 1")
	var hp: int = 100
	var shielded: bool = false
	for line: String in battle.lines:
		if line.begins_with("|-bw2raidshield|"):
			shielded = true
		elif line.begins_with("|-damage|p2a: Patrat|") and not line.contains("[from]"):
			var now: int = int(line.split("|")[3].split("/")[0])
			if shielded and shield_drop < 0:
				shield_drop = hp - now
			elif not shielded:
				drops.append(hp - now)
			hp = now
	check(battle.has_line("|-bw2raidshield|p2a: Patrat|2"), "raid shield: the barrier goes up with its segments (%s)" % " / ".join(battle.lines.slice(-30)))
	var at_shield: int = -1
	for i: int in battle.lines.size():
		if battle.lines[i].begins_with("|-bw2raidshield|"):
			for j: int in range(i - 1, -1, -1):
				if battle.lines[j].begins_with("|-damage|p2a: Patrat|"):
					at_shield = int(battle.lines[j].split("|")[3].split("/")[0])
					break
			break
	check(at_shield >= 49 and at_shield <= 51, "raid shield: the hit that reaches the barrier stops at half its HP (%d)" % at_shield)
	check(not drops.is_empty() and shield_drop >= 0 and shield_drop * 2 <= drops[0], "raid shield: a hit through the barrier does little damage (%d against %s)" % [shield_drop, str(drops)])
	check(battle.has_line("|-bw2raidbreak|p2a: Patrat|1") and battle.has_line("|-bw2raidbreak|p2a: Patrat|0"), "raid shield: each hit breaks a segment")
	var broken_at: int = battle.lines.find("|-bw2raidbreak|p2a: Patrat|0")
	var fainted_at: int = -1
	for i: int in battle.lines.size():
		if battle.lines[i].begins_with("|faint|p2a"):
			fainted_at = i
			break
	check(fainted_at < 0 or fainted_at > broken_at, "raid shield: the foe does not faint while its barrier stands")
	check(battle.has_line("|-unboost|p2a: Patrat|def|2") and battle.has_line("|-unboost|p2a: Patrat|spd|2"), "raid shield: the broken barrier lowers its Defense and Special Defense")
	check(battle.has_line("|-bw2raidagain|p2a: Patrat") and battle.count_lines("|move|p2a: Patrat|") >= 2 * battle.count_lines("|turn|") - 2 and not battle.has_line("|move|p2a: Patrat|Max Guard||[still]"), "raid: the foe acts twice a turn (%d moves, %d turns)" % [battle.count_lines("|move|p2a: Patrat|"), battle.count_lines("|turn|")])
	if not battle.ended:
		battle.session.forfeit("p1")
		await _until(func() -> bool: return battle.ended)
	await _close_battle(battle, "raid shield")


## A wild foe's name ("el Kyogre salvaje") after "de" or "a" is contracted in Spanish lines.
func _test_spanish_contractions() -> void:
	var before: String = TranslationServer.get_locale()
	TranslationServer.set_locale("es")
	check_eq(TBattlePresenter.contract("¡Ataque de el Kyogre salvaje subió!"), "¡Ataque del Kyogre salvaje subió!", "es: \"de el\" is \"del\"")
	check_eq(TBattlePresenter.contract("¡Golpeó a el Kyogre salvaje! De el rival. Dos de ellos, a ella."), "¡Golpeó al Kyogre salvaje! Del rival. Dos de ellos, a ella.", "es: \"a el\" is \"al\", capitals too, other words untouched")
	TranslationServer.set_locale("en")
	check_eq(TBattlePresenter.contract("Attack of de el"), "Attack of de el", "en: no contraction")
	TranslationServer.set_locale(before)


func _untimed(lines: PackedStringArray) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for line: String in lines:
		if not line.begins_with("|t:|"):
			out.append(line)
	return out


func _new_party(members: Array[TPokemon]) -> TParty:
	var party: TParty = TParty.current()
	party.clear()
	for pokemon: TPokemon in members:
		party.add(pokemon)
	return party


func _field_battle(wild: Array[TPokemon], driver: Callable, context: Dictionary = {}) -> TBw2WildBattle:
	var full: Dictionary = {"speed": 0.0, "seed": SEED}
	full.merge(context, true)
	var battle: TBw2WildBattle = TBw2WildBattle.start(null, null, wild, full)
	battle.interactive = false
	battle.on_ready = driver
	return battle


func _await_outcome(battle: TBw2WildBattle) -> StringName:
	await _until(func() -> bool: return not battle.outcome.is_empty())
	return battle.outcome


func _commit_when_asked(battle: TBw2WildBattle, choice: String) -> bool:
	var asked: bool = await _until(func() -> bool:
		return battle.scene == null or (battle.scene.request != null and battle.scene.command_menu.visible))
	if not asked or battle.scene == null:
		return false
	if choice.begins_with("ball ") or choice.begins_with("item "):
		battle.scene.commit_action(await battle.use_item(choice.get_slice(" ", 1)))
	elif choice == "run":
		battle.scene.command_menu.run_button.pressed.emit()
	else:
		battle.scene.command_menu.fight_button.pressed.emit()
		battle.scene.move_menu.move_chosen.emit(int(choice.get_slice(" ", 1)) - 1, "")
	return true


func _drive_ball(battle: TBw2WildBattle) -> void:
	await _commit_when_asked(battle, "ball masterball")


func _drive_fight(battle: TBw2WildBattle) -> void:
	var turns: int = 0
	var choice: String = "move %d" % _attack(TParty.current().at(0))
	while battle.outcome.is_empty() and turns < 12:
		if not await _commit_when_asked(battle, choice):
			return
		turns += 1
		await _until(func() -> bool: return battle.scene == null or not battle.scene.command_menu.visible or not battle.outcome.is_empty(), 5.0)
		await _until(func() -> bool: return battle.scene == null or battle.scene.ended or battle.scene.command_menu.visible, 20.0)
		if battle.scene == null or battle.scene.ended:
			return


func _drive_run(battle: TBw2WildBattle) -> void:
	await _commit_when_asked(battle, "run")


## Opens the party, a Pokémon's options and its summary (B2W2's SUMMARY) before running away.
func _drive_summary_then_run(battle: TBw2WildBattle) -> void:
	var asked: bool = await _until(func() -> bool:
		return battle.scene == null or (battle.scene.request != null and battle.scene.command_menu.visible))
	if not asked or battle.scene == null:
		return
	var menu: TBattlePartyMenu = battle.scene.party_menu
	battle.scene.command_menu.party_button.pressed.emit()
	menu.buttons[0].pressed.emit()
	check(menu.is_showing_actions() and menu.shift_button.disabled and menu.summary_button.visible, "party: touching the active Pokémon shows its options, SHIFT says it is in battle")
	check(menu.grid.visible and menu.heal_button.visible, "party: the team stays in view beside the options, HEAL offered")
	menu.heal_button.pressed.emit()
	var bag: TBattleBagMenu = battle.scene.bag_menu
	check(bag.visible and bag.items_of(TBattleBagMenu.MEDICINE).has(&"potion"), "heal: the medicine opens")
	bag.item_buttons[0].pressed.emit()
	check(bag.confirm.visible and bag.asking() == "potion", "heal: asks whether to use the Potion")
	check_eq(bag.prompt_label.text, TItems.item(&"potion").display_description(), "heal: the band describes the item")
	bag.yes_button.pressed.emit()
	check(bag.visible and not bag.confirm.visible, "heal: an item that would do nothing leaves the bag open")
	check_eq(bag.prompt_label.text, tr(TBw2WildEngine.REJECT_NO_EFFECT), "heal: and says why")
	bag.back_button.pressed.emit()
	check(menu.visible and menu.is_showing_actions() and menu.selected() == 0, "heal: backing out returns to that Pokémon's options")
	menu.moves_button.pressed.emit()
	var opened: bool = await _until(func() -> bool: return TGameScreens.is_open(&"summary"), 5.0)
	check(opened, "party: CHECK MOVES opens the summary screen")
	if opened:
		var summary: TSummaryScreen = TGameScreens.top() as TSummaryScreen
		check(summary != null and summary.page_index == TBw2WildBattle.SUMMARY_MOVES_PAGE, "party: the summary opens on the moves page")
		if summary != null and summary.close_button != null:
			summary.close_button.pressed.emit()
		else:
			TGameScreens.top().close()
		await _until(func() -> bool: return not TGameScreens.is_open(&"summary"), 5.0)
	check(TGameScreens.is_open(TBw2WildBattle.SCREEN_ID) and battle.outcome.is_empty(), "party: the summary's close-all button goes back to the battle, not the map")
	check(menu.visible and menu.is_showing_actions(), "party: back from the summary to the options")
	menu.back_button.pressed.emit()
	menu.back_button.pressed.emit()
	battle.scene.command_menu.run_button.pressed.emit()


func _test_field_caught() -> void:
	var snivy: TPokemon = _pokemon("Snivy", 10)
	var party: TParty = _new_party([snivy])
	var bag: TBag = TBag.current()
	bag.clear()
	bag.add(&"masterball", 2)
	var wild: TPokemon = _pokemon("Patrat", 3, 21)
	var battle: TBw2WildBattle = _field_battle([wild], _drive_ball)
	check(TBw2WildBattle.is_running() and TBw2WildBattle.start(null, null, [wild] as Array[TPokemon]) == null, "field: one battle at a time")
	await _until(func() -> bool: return TGameScreens.is_open(TBw2WildBattle.SCREEN_ID))
	check(TGameScreens.top() is TBw2BattleScreen, "field: the battle screen opens over the field")
	check(battle.scene.presenter.foe_name_key == &"BW2_BATTLE_WILD_NAME" and battle.scene.external_actions, "field: the scene is set up for a wild battle")
	var outcome: StringName = await _await_outcome(battle)
	check_eq(outcome, TBw2WildBattle.CAUGHT, "field: caught")
	check_eq(bag.count(&"masterball"), 1, "field: the Ball left the bag")
	check(party.size() == 2 and party.at(1).ball == "masterball" and party.at(1).species == "Patrat", "field: the caught Pokémon joins the party with its Ball")
	check(party.at(1).ot_name == battle.player_name() and party.at(1).personality == wild.personality and party.at(1) != wild, "field: a copy of the wild one, the player as trainer")
	var messages: PackedStringArray = battle.messages
	check(_has_text(messages, "A wild Patrat appeared!") and _has_text(messages, "Gotcha! Patrat was caught!"), "field: B2W2's texts (%s)" % " / ".join(messages))
	check(_has_text(messages, "Give a nickname to the caught Patrat?"), "field: the nickname is offered")
	check(not battle.session.has_thread() and not TBw2WildBattle.is_running(), "field: thread closed, active cleared")
	await _until(func() -> bool: return not TGameScreens.any_open(), 5.0)
	check(not TGameScreens.any_open(), "field: the screen closed")


## A beaten raid's foe is offered for a catch after the battle (`TBw2WildBattle._raid_catch`).
func _test_field_raid_caught() -> void:
	var party: TParty = _new_party([_pokemon("Snivy", 60)])
	var bag: TBag = TBag.current()
	bag.clear()
	bag.add(&"masterball", 1)
	var driver: Callable = func(running: TBw2WildBattle) -> void:
		running.raid_ball_answer = "masterball"
		await _drive_fight(running)
	var battle: TBw2WildBattle = _field_battle([_pokemon("Patrat", 5, 22)], driver, {"raid": true})
	var outcome: StringName = await _await_outcome(battle)
	check_eq(outcome, TBw2WildBattle.CAUGHT, "raid: the beaten foe is caught after the battle")
	check(_has_text(battle.messages, "Will you try to catch Patrat?"), "raid: the catch is offered (%s)" % " / ".join(battle.messages))
	check(bag.count(&"masterball") == 0 and party.size() == 2 and party.at(1).ball == "masterball", "raid: the Ball left the bag and the Pokémon joined the party")
	await _until(func() -> bool: return not TGameScreens.any_open(), 5.0)
	check(battle.raid_sure_catch("Azelf") and battle.raid_sure_catch("Zekrom") and battle.raid_sure_catch("Mew") and not battle.raid_sure_catch("Patrat"), "raid: legendary and mythical Pokémon are caught for sure, the others are not")
	var legend_party: TParty = _new_party([_pokemon("Snivy", 70)])
	bag.clear()
	bag.add(&"pokeball", 1)
	var legend_driver: Callable = func(running: TBw2WildBattle) -> void:
		running.raid_ball_answer = "pokeball"
		await _drive_fight(running)
	var legend: TBw2WildBattle = _field_battle([_pokemon("Azelf", 2, 23)], legend_driver, {"raid": true})
	check_eq(await _await_outcome(legend), TBw2WildBattle.CAUGHT, "raid: a beaten legendary is caught for sure with a Poké Ball")
	check(legend_party.size() == 2 and legend_party.at(1).species == "Azelf", "raid: the legendary joined the party")
	await _until(func() -> bool: return not TGameScreens.any_open(), 5.0)


func _has_text(messages: PackedStringArray, text: String) -> bool:
	for message: String in messages:
		if message.replace("\n", " ") == text:
			return true
	return false


func _test_field_caught_to_box() -> void:
	var members: Array[TPokemon] = []
	for i: int in TParty.MAX_SIZE:
		members.append(_pokemon("Snivy", 10, 30 + i))
	var party: TParty = _new_party(members)
	var boxes: TPokemonBoxes = TPokemonBoxes.shared()
	boxes.reset()
	TBag.current().clear()
	TBag.current().add(&"masterball", 1)
	var battle: TBw2WildBattle = _field_battle([_pokemon("Lillipup", 4)], _drive_ball)
	battle.nickname_answer = "Pup"
	var outcome: StringName = await _await_outcome(battle)
	check(outcome == TBw2WildBattle.CAUGHT and party.size() == TParty.MAX_SIZE, "box: the party stays full")
	check(boxes.count() == 1 and boxes.at(0, 0) != null and boxes.at(0, 0).nickname == "Pup", "box: the caught Pokémon goes to box 1 with its nickname")
	check(battle.caught_box == 0 and _has_text(battle.messages, "Pup was transferred to BOX 1 in someone's PC!"), "box: told where it went")
	var saved: Dictionary = boxes.write()
	var copy: TPokemonBoxes = TPokemonBoxes.new()
	copy.read(saved)
	check(copy.count() == 1 and copy.at(0, 0).species == "Lillipup", "box: saved and read back")
	boxes.reset()


func _test_field_won() -> void:
	var snivy: TPokemon = _pokemon("Snivy", 10)
	snivy.hp = 25
	var attack: int = _attack(snivy) - 1
	snivy.move_pp[attack] = snivy.move_max_pp(attack) - 3
	var pp_before: int = snivy.move_pp[attack]
	var before_experience: int = snivy.experience
	_new_party([snivy])
	var battle: TBw2WildBattle = _field_battle([_pokemon("Patrat", 2, 5)], _drive_fight)
	_exp_seen = [-1.0, -1.0]
	_watch_exp(battle)
	var outcome: StringName = await _await_outcome(battle)
	check_eq(outcome, TBw2WildBattle.WON, "won: the wild Pokémon fainted")
	check(_exp_seen[0] >= 0.0 and _exp_seen[1] > _exp_seen[0], "won: the player's HP box shows its experience bar, which fills (B2W2's single battle gauge; %.2f to %.2f)" % [_exp_seen[0], _exp_seen[1]])
	check(TMapMusic.current() != battle.victory_music, "won: the victory music does not stay after the battle")
	var record: Dictionary = battle.engine.results[0]
	check(snivy.hp == int(record["hp"]) and snivy.hp <= 25, "won: HP written back (%d)" % snivy.hp)
	var used: int = 0
	for line: String in battle.session.record.raw_log:
		if line.begins_with("|move|p1a: Snivy|"):
			used += 1
	check(used > 0 and snivy.move_pp[attack] == pp_before - used, "won: PP written back (%d used)" % used)
	var gained: int = TBw2Experience.scale(TBw2Experience.base_gain(51, 2), 10, 2, snivy.experience_at(100))
	check_eq(snivy.experience, before_experience + gained, "won: experience written back")
	check(_has_text(battle.messages, "Snivy gained %d Exp. Points!" % gained), "won: the experience message")
	check(snivy.evs["atk"] == 1, "won: Patrat's Attack EV")
	check(not _has_text(battle.messages, "Hilda won the battle!"), "won: no trainer win message in a wild battle")


func _test_trainer_won() -> void:
	var snivy: TPokemon = TPokemon.create("Snivy", 40)
	_new_party([snivy])
	var money: int = TBag.current().money
	var battle: TBw2WildBattle = _field_battle([_pokemon("Patrat", 2, 5), _pokemon("Lillipup", 3, 5)], _drive_fight,
		{"trainer": true, "trainer_name": "Joey", "trainer_class": "youngster", "defeat_text": "You're strong!", "money_base": 4, "can_run": false})
	check(battle.ball_refusal() == &"BW2_BATTLE_BALL_TRAINER", "trainer: no Balls")
	_trainer_back_seen = false
	_watch_trainer_back(battle)
	var outcome: StringName = await _await_outcome(battle)
	check_eq(outcome, TBw2WildBattle.WON, "trainer: both of its Pokémon beaten")
	check(_has_text(battle.messages, "You defeated Joey!") and _has_text(battle.messages, "You're strong!"), "trainer: defeat texts")
	check_eq(TBag.current().money - money, 4 * 3 * 4, "trainer: prize money")
	check(_trainer_back_seen, "trainer: the beaten trainer is back on the field for its defeat line (0x270)")


var _trainer_back_seen: bool = false


## Whether the foe trainer's sprite stands on the field while its defeat line shows.
func _watch_trainer_back(battle: TBw2WildBattle) -> void:
	while not battle._ended:
		if battle.scene != null and is_instance_valid(battle.scene) and battle.scene.layout != null:
			var trainer: TBattleTrainerSprite = battle.scene.layout.foe_trainer
			if _has_text(battle.messages, "You're strong!") and trainer != null and trainer.visible and trainer.modulate.a > 0.99:
				_trainer_back_seen = true
		await process_frame


var _exp_seen: Array[float] = [-1.0, -1.0]


## Records the player's experience bar during a battle: the first value seen and the highest.
func _watch_exp(battle: TBw2WildBattle) -> void:
	while not battle._ended:
		if battle.scene != null and is_instance_valid(battle.scene):
			var box: TBattleHpBox = battle._hp_box("p1a: x")
			if box != null and box.exp_bar != null and box.visible:
				if _exp_seen[0] < 0.0:
					_exp_seen[0] = box.exp_bar.value
				_exp_seen[1] = maxf(_exp_seen[1], box.exp_bar.value)
		await process_frame


func _test_field_ran() -> void:
	var snivy: TPokemon = _pokemon("Snivy", 60)
	_new_party([snivy])
	TBag.current().add(&"potion", 1)
	var battle: TBw2WildBattle = _field_battle([_pokemon("Patrat", 2)], _drive_summary_then_run, {"terrain": TBw2WildBattle.TERRAIN_WATER})
	var outcome: StringName = await _await_outcome(battle)
	check_eq(outcome, TBw2WildBattle.RAN, "ran: got away")
	check(TMapMusic.current() != battle.victory_music and TMapMusic.current() != TBw2WildBattle.default_music, "ran: neither the victory nor the battle music stays")
	check(_has_text(battle.messages, "Got away safely!"), "ran: the message")
	check(battle.environment == "water", "ran: the water environment")
	check(not battle.session.has_thread(), "ran: thread closed")


## HEAL from the party menu: Yes uses the Potion on the Pokémon chosen first.
func _test_field_heal() -> void:
	var snivy: TPokemon = _pokemon("Snivy", 60)
	snivy.hp = 10
	_new_party([snivy])
	TBag.current().clear()
	TBag.current().add(&"potion", 1)
	var battle: TBw2WildBattle = _field_battle([_pokemon("Patrat", 2)], _drive_heal_then_run)
	await _await_outcome(battle)
	check(battle.session.record.inputs.has(">p1 item potion 1"), "heal: the Potion is used on the chosen Pokémon")
	check_eq(TBag.current().count(&"potion"), 0, "heal: the Potion leaves the bag")


## Dire Hit from the battle's bag, then again: the second is refused in the bag, which stays open.
func _test_field_battle_item() -> void:
	_new_party([_pokemon("Snivy", 60)])
	TBag.current().clear()
	TBag.current().add(&"direhit", 2)
	var battle: TBw2WildBattle = _field_battle([_pokemon("Patrat", 2)], _drive_dire_hit_twice)
	await _await_outcome(battle)
	check(battle.session.record.inputs.has(">p1 item direhit 1"), "battle item: Dire Hit is used from the bag")
	check(battle.messages.has(tr(&"BATTLE_MSG_FOCUS_ENERGY").format({"pokemon": "Snivy"})), "battle item: Dire Hit's message (%s)" % ", ".join(battle.messages))
	check_eq(TBag.current().count(&"direhit"), 1, "battle item: one Dire Hit is spent, the refused one stays")


func _drive_dire_hit_twice(battle: TBw2WildBattle) -> void:
	for attempt: int in 2:
		if not await _until(func() -> bool: return battle.scene == null or (battle.scene.request != null and battle.scene.command_menu.visible)):
			return
		var bag: TBattleBagMenu = battle.scene.bag_menu
		battle.scene.command_menu.bag_button.pressed.emit()
		bag.pocket_buttons[TBattleBagMenu.POCKETS.find(TBattleBagMenu.ITEMS)].pressed.emit()
		bag.item_buttons[0].pressed.emit()
		bag.yes_button.pressed.emit()
		if attempt == 1:
			check(bag.visible and bag.prompt_label.text == tr(TBw2WildEngine.REJECT_NO_EFFECT), "battle item: a second Dire Hit is refused and the bag stays open (%s)" % bag.prompt_label.text)
			bag.back()
			bag.back()
	await _commit_when_asked(battle, "run")


func _drive_heal_then_run(battle: TBw2WildBattle) -> void:
	if not await _until(func() -> bool: return battle.scene == null or (battle.scene.request != null and battle.scene.command_menu.visible)):
		return
	battle.scene.command_menu.party_button.pressed.emit()
	battle.scene.party_menu.buttons[0].pressed.emit()
	battle.scene.party_menu.heal_button.pressed.emit()
	battle.scene.bag_menu.item_buttons[0].pressed.emit()
	battle.scene.bag_menu.yes_button.pressed.emit()
	await _commit_when_asked(battle, "run")


func _test_field_can_lose() -> void:
	var weak: TPokemon = _pokemon("Snivy", 2)
	weak.hp = 1
	_new_party([weak])
	var bag: TBag = TBag.current()
	bag.set_money(1000)
	TBw2WildBattle.next_can_lose = true
	TMapTravel.change_scenes = false
	var battle: TBw2WildBattle = _field_battle([_tackler(100)], _drive_fight)
	check(not TBw2WildBattle.next_can_lose and bool(battle.context.get("can_lose", false)), "can lose: battlecanlose applies to the next battle only")
	var outcome: StringName = await _await_outcome(battle)
	TMapTravel.change_scenes = true
	check_eq(outcome, TBw2WildBattle.LOST, "can lose: lost, not blacked out")
	check(bag.money == 1000 and weak.hp == weak.max_hp(), "can lose: no money lost, the party healed")
	check(_has_text(battle.messages, "%s lost the battle..." % battle.player_name()), "can lose: the message")


func _test_field_blackout() -> void:
	var weak: TPokemon = _pokemon("Snivy", 2)
	weak.hp = 1
	_new_party([weak])
	var bag: TBag = TBag.current()
	bag.set_money(1000)
	TBw2HealPoint.set_point("res://tests/fixtures/pokebw2_maps/maps/test_map.tscn", Vector2i(10, 12), TDir.UP)
	TMapTravel.change_scenes = false
	var battle: TBw2WildBattle = _field_battle([_tackler(100)], _drive_fight)
	var outcome: StringName = await _await_outcome(battle)
	TMapTravel.change_scenes = true
	check_eq(outcome, TBw2WildBattle.BLACKED_OUT, "blackout: all fainted")
	check(battle.money_lost == 16 and bag.money == 984, "blackout: lost 2 x 4 x 2 (money %d)" % bag.money)
	check(weak.hp == weak.max_hp() and weak.status.is_empty(), "blackout: the party is healed")
	var messages: PackedStringArray = battle.messages
	check(_has_text(messages, "Hilda is out of usable Pokémon!") or _has_text(messages, "Player is out of usable Pokémon!"), "blackout: out of usable Pokémon")
	check(_has_text(messages, "%s blacked out!" % battle.player_name()) and _has_text(messages, "%s dropped $16 in panic..." % battle.player_name()), "blackout: the money and blackout messages")
	check(TBw2HealPoint.has_point() and TBw2HealPoint.cell() == Vector2i(10, 12), "blackout: the heal point is kept")
	check(not battle.session.has_thread(), "blackout: thread closed")
	TBw2HealPoint.clear()


func _test_battlebacks() -> void:
	check_eq(TBw2BattleScreen.battleback("ground", "grass", ""), PackedStringArray(["bw2_grass", "bw2_grass"]), "battleback: a route shows B2W2's route grass (type 0)")
	check_eq(TBw2BattleScreen.battleback("ground", "dark_grass", ""), PackedStringArray(["forest", "bw2_grass"]), "battleback: dark grass shows the forest")
	check_eq(TBw2BattleScreen.battleback("ground", "water", ""), PackedStringArray(["bw2_water", "bw2_water"]), "battleback: surfing shows B2W2's sea")
	check_eq(TBw2BattleScreen.battleback("cave", "cave", ""), PackedStringArray(["bw2_cave", "bw2_cave"]), "battleback: a cave is B2W2's")
	check_eq(TBw2BattleScreen.battleback("ground", "cave", ""), PackedStringArray(["bw2_cave", "bw2_cave"]), "battleback: a cave floor on a route map is B2W2's cave")
	check_eq(TBw2BattleScreen.battleback("cave", "water", ""), PackedStringArray(["bw2_cave", "bw2_cave_water"]), "battleback: water in a cave, B2W2's")
	check_eq(TBw2BattleScreen.battleback("indoor", "grass", ""), PackedStringArray(["indoor1", "indoor1"]), "battleback: indoors")
	check_eq(TBw2BattleScreen.battleback("snow", "grass", ""), PackedStringArray(["snow", "snow"]), "battleback: a map's own set")
	check_eq(TBw2BattleScreen.battleback("ground", "grass", "night"), PackedStringArray(["bw2_grass_night", "bw2_grass_night"]), "battleback: B2W2's route grass at night, background and platforms")
	check_eq(TBw2BattleScreen.battleback("ground", "grass", "eve"), PackedStringArray(["bw2_grass_eve", "bw2_grass_eve"]), "battleback: B2W2's route grass in the evening")
	check_eq(TBw2BattleScreen.battleback("cave", "cave", "night"), PackedStringArray(["bw2_cave", "bw2_cave"]), "battleback: no night version keeps the day one")
	check(TBw2WildBattle.is_evening(0, 18) and not TBw2WildBattle.is_evening(0, 20) and not TBw2WildBattle.is_evening(0, 12), "evening: from 17 to 20 in spring")
