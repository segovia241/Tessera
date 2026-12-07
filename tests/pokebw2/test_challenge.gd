extends TTest
## The Pokédex record, the level cap, the Nuzlocke mode and the randomizer
## (`addons/tessera_pokebw2/pokedex/`, `addons/tessera_pokebw2/challenge/`): the Pokédex filled by
## battles, captures, gifts and evolutions and saved and read back through a real save file; the level
## cap in battle (experience, Exp. Share), on a Rare Candy and an Exp. Candy, and its script commands;
## each Nuzlocke clause (first encounter per area, dupes, shiny, nicknames, set style, permadeath against
## Revives and the Pokémon Center, the dead put away, game over both ways); the randomizer the same from
## the same seed, other with another, legendaries for legendaries and similar strength.

const SEED: String = "sodium,00112233445566778899aabbccddeeff"
const WAIT_SECONDS: float = 60.0
const AREA_A: String = "TEST_AREA_A"
const AREA_B: String = "TEST_AREA_B"

var _results: Array = []


func run() -> void:
	time_limit = 280.0
	TSave.directory = OS.get_environment("HOME").path_join(".cache/tessera_tests/challenge/saves")
	TGameBoot.ensure()
	TLocale.load_once()
	TranslationServer.set_locale("en")
	TSave.new_game()
	_test_definitions()
	_test_pokedex_data()
	_test_pokedex_save()
	_test_pokedex_script()
	_test_level_cap_rules()
	await _test_level_cap_items()
	await _test_level_cap_battle()
	await _test_pokedex_from_battle()
	_test_nuzlocke_rules()
	await _test_nuzlocke_capture()
	await _test_nuzlocke_permadeath()
	await _test_nuzlocke_wipe()
	_test_randomizer()
	_test_capture_zones()
	await _test_rules_screen()
	await _test_zones_screen()
	TGameScreens.close_all()
	TSave.new_game()
	for i: int in 10:
		await process_frame
	check(not TBw2WildBattle.is_running(), "no wild battle is left active")


func _until(condition: Callable, seconds: float = WAIT_SECONDS) -> bool:
	var start: int = Time.get_ticks_msec()
	while not condition.call() and Time.get_ticks_msec() - start < int(seconds * 1000.0):
		await process_frame
	return condition.call()


func _pokemon(species: String, level: int, seed_value: int = 7) -> TPokemon:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var pokemon: TPokemon = TPokemon.create(species, level, rng)
	pokemon.ot_name = "Hilda"
	return pokemon


func _new_party(members: Array[TPokemon]) -> TParty:
	var party: TParty = TParty.current()
	party.clear()
	for pokemon: TPokemon in members:
		party.add(pokemon)
	return party


func _attack(pokemon: TPokemon) -> int:
	for i: int in pokemon.moves.size():
		var move: BattleMove = BattleDex.get_move(pokemon.moves[i])
		if move != null and move.base_power > 0:
			return i + 1
	return 1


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


func _asked(battle: TBw2WildBattle) -> bool:
	return await _until(func() -> bool:
		return battle.scene == null or (battle.scene.request != null and battle.scene.command_menu.visible))


## Attacks with the first damaging move every turn; when the lead faints, sends the next one in.
func _drive_fight(battle: TBw2WildBattle) -> void:
	var turns: int = 0
	while battle.outcome.is_empty() and turns < 30:
		var ready: bool = await _until(func() -> bool:
			return battle.scene == null or battle.scene.ended or (battle.scene.request != null and (battle.scene.command_menu.visible or _forced(battle))))
		if not ready or battle.scene == null or battle.scene.ended:
			return
		turns += 1
		if _forced(battle):
			var next: int = 2
			for i: int in battle.scene.request.team.size():
				if not battle.scene.request.team[i].fainted and not battle.scene.request.team[i].active:
					next = i + 1
					break
			battle.scene.party_menu.member_chosen.emit(next)
		else:
			battle.scene.command_menu.fight_button.pressed.emit()
			battle.scene.move_menu.move_chosen.emit(_active_attack(battle), "")
		await _until(func() -> bool: return battle.scene == null or not (battle.scene.command_menu.visible or _forced(battle)) or not battle.outcome.is_empty(), 5.0)


## The first damaging move of the Pokémon in battle now (0-based).
func _active_attack(battle: TBw2WildBattle) -> int:
	var slot: TBattleRequest.ActiveSlot = battle.scene.request.active[0] if not battle.scene.request.active.is_empty() else null
	if slot == null:
		return 0
	for i: int in slot.moves.size():
		var move: BattleMove = BattleDex.get_move(slot.moves[i].id)
		if move != null and move.base_power > 0:
			return i
	return 0


func _forced(battle: TBw2WildBattle) -> bool:
	return battle.scene != null and battle.scene.request != null and battle.scene.request.kind == TBattleRequest.Kind.SWITCH \
		and battle.scene.party_menu.visible


func _drive_ball(battle: TBw2WildBattle) -> void:
	if await _asked(battle) and battle.scene != null:
		battle.scene.commit_action(await battle.use_item("masterball"))


## Tries a Ball: when the rules refuse it, says so in `_results` and runs away.
func _drive_ball_or_run(battle: TBw2WildBattle) -> void:
	if not await _asked(battle) or battle.scene == null:
		return
	var refusal: StringName = battle.ball_refusal()
	_results.append(refusal)
	if refusal != &"":
		battle.scene.command_menu.run_button.pressed.emit()
		return
	battle.scene.commit_action(await battle.use_item("masterball"))


func _has_text(messages: PackedStringArray, text: String) -> bool:
	for message: String in messages:
		if message.replace("\n", " ") == text:
			return true
	return false


func _run_source(body: String) -> TScriptContext:
	var program: TPksProgram = TPksProgram.from_source("script Main {\n%s\n}\n" % body, "res://test_challenge.pks")
	var context: TScriptContext = TScriptContext.new(null, program, "Main")
	context.run_immediate()
	return context


## Answers every message and window until nothing is open for a few frames.
func _use_answered(screen: TGameScreen, pokemon: TPokemon, item_id: StringName) -> void:
	_results.clear()
	_use_on(screen, pokemon, item_id)
	var frames: int = 0
	while _results.is_empty() and frames < 3000:
		for node: Node in root.find_children("*", "AudioStreamPlayer", true, false):
			var player: AudioStreamPlayer = node as AudioStreamPlayer
			if player.playing and player.stream != null and player.stream.resource_path == TBw2ItemEffects.FANFARE:
				player.stop()
		var box: TMessageScreen = TGameScreens.top() as TMessageScreen
		var window: TBw2LevelUpWindow = _level_window()
		if window != null:
			window.pressed.emit()
		elif box != null:
			if box.is_choosing() and box.text.is_finished():
				box._action(&"interact")
			elif box.text.is_finished() or box.text.is_prompting():
				box.press()
		await physics_frame
		frames += 1


func _level_window() -> TBw2LevelUpWindow:
	for node: Node in root.find_children("*", "TBw2LevelUpWindow", true, false):
		return node as TBw2LevelUpWindow
	return null


func _use_on(screen: TGameScreen, pokemon: TPokemon, item_id: StringName) -> void:
	var item: TItem = TItems.item(item_id)
	var used: bool = false
	if item.effect_params.has(TBw2ItemEffects.EXP_CANDY):
		used = await TBw2ItemEffects.exp_candy(screen, pokemon, int(item.effect_params[TBw2ItemEffects.EXP_CANDY]))
	else:
		used = await TBw2ItemEffects.level_up(screen, pokemon)
	_results.append(used)


func _test_definitions() -> void:
	for name: StringName in [TBw2LevelCap.CAP, TBw2LevelCap.ENABLED, TBw2Nuzlocke.MODE, TBw2Nuzlocke.FIRST_ENCOUNTER,
			TBw2Nuzlocke.PERMADEATH, TBw2Nuzlocke.NO_REVIVE, TBw2Nuzlocke.DUPES_FAMILY, TBw2Randomizer.MODE, TBw2Randomizer.SEED]:
		check(TGameFlags.is_defined(name), "flags: %s is defined" % name)
	check(not TBw2Nuzlocke.is_on() and not TBw2Randomizer.is_on() and TBw2LevelCap.cap() == 0, "flags: a new game has no mode and no cap")
	check(TGameFlags.flag(TBw2Nuzlocke.DUPES) and not TBw2Nuzlocke.clause(TBw2Nuzlocke.DUPES), "flags: a clause is on by default but applies only with the mode")
	check(TGameFlags.flag(TBw2Nuzlocke.DUPES_FAMILY) and not TGameFlags.flag(TBw2Nuzlocke.NO_REVIVE), "flags: dupes take the evolution line, the dead may be revived, by default")
	check(TGameFlags.number(TBw2Randomizer.MAX_DEX) == 0, "flags: the randomizer takes every species by default")
	check(TSave.get_section(TBw2Pokedex.ID) != null and TSave.get_section(TBw2ChallengeSection.ID) != null, "save: the Pokédex and challenge sections are registered")
	var item: TItem = TItems.item(&"expcandym")
	check(item != null and item.field_effect == TBw2Items.EFFECT_MEDICINE and int(item.effect_params.get("exp_candy", 0)) == 3000, "items: Exp. Candy M gives 3000 experience")


func _test_pokedex_data() -> void:
	TSave.new_game()
	var dex: TBw2Pokedex = TBw2Pokedex.shared()
	dex.register_seen("Raichu-Alola", "F", false)
	check(dex.is_seen("Raichu") and dex.is_seen("Raichu-Alola") and not dex.is_caught("Raichu"), "pokedex: a form counts its species seen")
	check_eq(dex.form_bits("Raichu-Alola"), TBw2Pokedex.SEEN_FEMALE, "pokedex: the form, the gender seen")
	check_eq(dex.form_bits("Raichu"), 0, "pokedex: the other form not seen")
	dex.register_seen("Charizard-Mega-X", "M", true)
	check_eq(dex.form_bits("Charizard"), TBw2Pokedex.SEEN_SHINY_MALE, "pokedex: a Mega is recorded as the form it changes from")
	dex.register_caught(_pokemon("Patrat", 3))
	dex.register_caught(_pokemon("Patrat", 4))
	dex.register_owned(_pokemon("Snivy", 5))
	check(dex.is_caught("Patrat") and dex.is_caught("Snivy") and dex.times_caught("Patrat") == 2 and dex.times_caught("Snivy") == 0, "pokedex: caught counted, a gift owned but not counted")
	check(dex.seen_count() == 4 and dex.caught_count() == 2, "pokedex: counts (%d seen, %d caught)" % [dex.seen_count(), dex.caught_count()])
	check(dex.caught_species().has("patrat"), "pokedex: caught_species for the capture's already caught")


func _test_pokedex_save() -> void:
	var dex: TBw2Pokedex = TBw2Pokedex.shared()
	dex.register_defeated("Lillipup")
	var seen_before: int = dex.seen_count()
	check_eq(TSave.save_slot(0), OK, "pokedex save: saved")
	var info: Dictionary = TSave.slot_info(0)
	var summary: Dictionary = TBw2PokedexSavePreview.summary_of(info)
	check(int(summary.get("seen", -1)) == seen_before and int(summary.get("caught", -1)) == 2, "pokedex save: the title's preview reads it (%s)" % summary)
	TSave.new_game()
	check(dex.seen_count() == 0, "pokedex save: a new game empties it")
	check_eq(TSave.load_slot(0), OK, "pokedex save: loaded")
	check(dex.seen_count() == seen_before and dex.caught_count() == 2 and dex.times_caught("Patrat") == 2 and dex.times_defeated("Lillipup") == 1, "pokedex save: read back")
	check(dex.form_bits("Raichu-Alola") == TBw2Pokedex.SEEN_FEMALE, "pokedex save: forms read back")
	var copy: TBw2Pokedex = TBw2Pokedex.new()
	copy.read({"seen": [1, "a"], "forms": {"a": "bad"}, "caught_counts": {"a": "x"}})
	check(copy.seen_count() == 1 and copy.forms.is_empty(), "pokedex save: wrong types are skipped")
	TSave.delete_slot(0)


func _test_pokedex_script() -> void:
	TSave.new_game()
	_new_party([] as Array[TPokemon])
	_run_source("setdexseen(SPECIES_TEPIG)\nsetdexcaught(\"Oshawott\")\ncheckdexcaught(SPECIES_OSHAWOTT)")
	check_eq(TScript.get_var("VAR_RESULT"), 1, "script: checkdexcaught")
	_run_source("checkdexcaught(SPECIES_TEPIG)")
	check_eq(TScript.get_var("VAR_RESULT"), 0, "script: Tepig only seen")
	_run_source("getdexseen")
	check_eq(TScript.get_var("VAR_RESULT"), 2, "script: getdexseen")
	_run_source("givemon(SPECIES_PIDOVE, 5)\ngetdexcaught")
	check_eq(TScript.get_var("VAR_RESULT"), 2, "script: a gift is owned (givemon)")
	var pidove: TPokemon = TParty.current().at(0)
	pidove.set_level(21)
	TBw2Evolution.evolve(pidove, "Tranquill")
	check(TBw2Pokedex.shared().is_caught("Tranquill"), "pokedex: an evolution is owned")


func _test_level_cap_rules() -> void:
	TSave.new_game()
	var snivy: TPokemon = _pokemon("Snivy", 10)
	check(TBw2LevelCap.limit_gain(snivy, 500) == 500 and TBw2LevelCap.experience_limit(snivy) == -1, "cap: none set, no limit")
	_run_source("setlevelcap(12)\ngetlevelcap")
	check(TBw2LevelCap.cap() == 12 and TScript.get_var("VAR_RESULT") == 12, "cap: setlevelcap, getlevelcap")
	_run_source("getlevelcap(VAR_0x8005)")
	check_eq(TScript.get_var("VAR_0x8005"), 12, "cap: getlevelcap into a variable")
	check_eq(TBw2LevelCap.limit_gain(snivy, 100000), snivy.experience_at(12) - snivy.experience, "cap: experience stops where level 12 starts")
	TGameFlags.set_value(TBw2LevelCap.EXP_MODE, TBw2LevelCap.EXP_FILL)
	check_eq(TBw2LevelCap.limit_gain(snivy, 100000), snivy.experience_at(13) - 1 - snivy.experience, "cap: EXP_FILL lets it fill to one short of 13")
	TGameFlags.set_value(TBw2LevelCap.EXP_MODE, TBw2LevelCap.EXP_NONE)
	TGameFlags.set_value(TBw2LevelCap.ENABLED, false)
	check(TBw2LevelCap.cap() == 0 and TBw2LevelCap.limit_gain(snivy, 500) == 500, "cap: caps turned off by the player")
	TGameFlags.set_value(TBw2LevelCap.ENABLED, true)
	_run_source("clearlevelcap")
	check_eq(TBw2LevelCap.cap(), 0, "cap: clearlevelcap")


func _test_level_cap_items() -> void:
	TSave.new_game()
	var snivy: TPokemon = _pokemon("Snivy", 10)
	snivy.moves.resize(1)
	snivy.move_pp.resize(1)
	snivy.pp_ups.resize(1)
	_new_party([snivy])
	TBw2LevelCap.set_cap(10)
	var screen: TGameScreen = TGameScreens.open(self, &"party", {})
	await _use_answered(screen, snivy, &"rarecandy")
	check(_results == [false] and snivy.level == 10, "cap: a Rare Candy is refused at the cap")
	await _use_answered(screen, snivy, &"expcandyxs")
	check(_results == [false] and snivy.level == 10 and snivy.experience == snivy.experience_at(10), "cap: an Exp. Candy is refused at the cap")
	TBw2LevelCap.set_cap(12)
	await _use_answered(screen, snivy, &"expcandyl")
	check(_results == [true] and snivy.level == 12 and snivy.experience == snivy.experience_at(12), "cap: an Exp. Candy L stops at the cap (%s, Lv. %d, %d exp)" % [_results, snivy.level, snivy.experience])
	TBw2LevelCap.clear()
	await _use_answered(screen, snivy, &"expcandyxs")
	check(_results == [true] and snivy.experience == snivy.experience_at(12) + 100, "cap: without a cap the candy gives its 100")
	await _use_answered(screen, snivy, &"rarecandy")
	check(_results == [true] and snivy.level == 13, "cap: a Rare Candy grows it without a cap (%s, Lv. %d)" % [_results, snivy.level])
	TGameScreens.close_all()
	await process_frame


func _test_level_cap_battle() -> void:
	TSave.new_game()
	var snivy: TPokemon = _pokemon("Snivy", 10)
	var tepig: TPokemon = _pokemon("Tepig", 10, 9)
	tepig.item = "expshare"
	_new_party([snivy, tepig])
	TBw2LevelCap.set_cap(10)
	var before_snivy: int = snivy.experience
	var before_tepig: int = tepig.experience
	var battle: TBw2WildBattle = _field_battle([_pokemon("Patrat", 2, 5)], _drive_fight)
	var outcome: StringName = await _await_outcome(battle)
	check_eq(outcome, TBw2WildBattle.WON, "cap battle: won")
	check(snivy.experience == before_snivy and snivy.level == 10, "cap battle: the one that fought gains nothing at the cap")
	check(tepig.experience == before_tepig, "cap battle: the Exp. Share holder neither")
	var gained_line: bool = false
	for message: String in battle.messages:
		gained_line = gained_line or message.contains("Exp. Points")
	check(not gained_line, "cap battle: no experience message")
	check(snivy.evs["atk"] == 1, "cap battle: the effort values are still gained")
	await _until(func() -> bool: return not TGameScreens.any_open(), 5.0)
	TBw2LevelCap.set_cap(11)
	var lead: TPokemon = _pokemon("Snivy", 10)
	lead.experience = lead.experience_at(11) - 5
	_new_party([lead])
	battle = _field_battle([_pokemon("Patrat", 8, 5)], _drive_fight)
	outcome = await _await_outcome(battle)
	check(outcome == TBw2WildBattle.WON and lead.level == 11 and lead.experience == lead.experience_at(11), "cap battle: a share is cut where the cap's level starts (Lv. %d)" % lead.level)
	check(_has_text(battle.messages, "Snivy gained 5 Exp. Points!"), "cap battle: and says only what it got")
	await _until(func() -> bool: return not TGameScreens.any_open(), 5.0)
	TBw2LevelCap.clear()


func _test_pokedex_from_battle() -> void:
	TSave.new_game()
	_new_party([_pokemon("Snivy", 30)])
	var dex: TBw2Pokedex = TBw2Pokedex.shared()
	dex.register_owned(TParty.current().at(0))
	var battle: TBw2WildBattle = _field_battle([_pokemon("Lillipup", 3, 5)], _drive_fight)
	await _await_outcome(battle)
	check(dex.is_seen("Lillipup") and not dex.is_caught("Lillipup") and dex.times_defeated("Lillipup") == 1, "pokedex battle: a foe sent out is seen, its faint counted")
	await _until(func() -> bool: return not TGameScreens.any_open(), 5.0)
	TBag.current().clear()
	TBag.current().add(&"masterball", 1)
	battle = _field_battle([_pokemon("Purrloin", 3, 6)], _drive_ball)
	var context: Dictionary = battle.engine_context()
	check(int(context["dex_caught"]) == 1 and (context["caught_species"] as Array).has("snivy"), "pokedex battle: the capture reads the Pokédex (%d)" % int(context["dex_caught"]))
	await _await_outcome(battle)
	check(dex.is_caught("Purrloin") and dex.times_caught("Purrloin") == 1, "pokedex battle: a capture is recorded")
	await _until(func() -> bool: return not TGameScreens.any_open(), 5.0)


func _test_nuzlocke_rules() -> void:
	TSave.new_game()
	TBw2Nuzlocke.start()
	check(TBw2Nuzlocke.is_on() and TBw2Nuzlocke.clause(TBw2Nuzlocke.FIRST_ENCOUNTER), "nuzlocke: started with its clauses")
	check(TBw2Options.battle_style() == TBw2Options.STYLE_SET, "nuzlocke: the set style clause forces Set")
	check_eq(TBw2Nuzlocke.family_of("Raichu-Alola"), "pichu", "nuzlocke: Raichu of Alola is Pichu's family")
	check_eq(TBw2Nuzlocke.family_of("Rotom-Wash"), "rotom", "nuzlocke: a form without a pre-evolution is its species")
	var fainted: TPokemon = _pokemon("Snivy", 10)
	fainted.hp = 0
	TBw2Nuzlocke.mark_dead(fainted, AREA_A, "Patrat")
	check(fainted.dead and fainted.hp == 0, "nuzlocke: a fainted Pokémon is marked dead")
	var revived: TPokemon = fainted.duplicate_pokemon()
	check(not TBw2ItemEffects.apply(revived, TItems.item(&"revive").effect_params).is_empty() and revived.hp > 0 and revived.dead, "nuzlocke: a Revive works on the dead, the mark stays")
	check(not TBw2Nuzlocke.mark_dead(revived), "nuzlocke: a revived dead one is not buried twice")
	TGameFlags.set_value(TBw2Nuzlocke.NO_REVIVE, true)
	check(TBw2ItemEffects.apply(fainted.duplicate_pokemon(), TItems.item(&"revive").effect_params).is_empty(), "nuzlocke strict: no Revive for the dead")
	fainted.heal()
	check(fainted.dead and fainted.hp == 0, "nuzlocke strict: a dead Pokémon is not healed")
	TGameFlags.set_value(TBw2Nuzlocke.NO_REVIVE, false)
	fainted.heal()
	check(fainted.dead and fainted.hp == fainted.max_hp(), "nuzlocke: the Pokémon Center heals the dead, still marked")
	fainted.hp = 0
	var saved: TPokemon = TPokemon.from_dict(fainted.to_dict())
	check(saved.dead and saved.hp == 0, "nuzlocke: dead is saved")
	var section: TBw2ChallengeSection = TBw2ChallengeSection.shared()
	check(section.graveyard.size() == 1 and str(section.graveyard[0]["area"]) == AREA_A, "nuzlocke: the graveyard")
	TGameFlags.set_value(TBw2Nuzlocke.MODE, false)
	var other: TPokemon = _pokemon("Tepig", 10)
	other.hp = 0
	check(not TBw2ItemEffects.apply(other, TItems.item(&"revive").effect_params).is_empty(), "nuzlocke: without the mode a Revive works")
	TGameFlags.set_value(TBw2Nuzlocke.MODE, true)
	var party: TParty = _new_party([_pokemon("Tepig", 10), fainted])
	TGameFlags.set_value(TBw2Nuzlocke.DEAD, TBw2Nuzlocke.DEAD_BOX)
	TPokemonBoxes.shared().reset()
	check(TBw2Nuzlocke.put_away_dead(party) == 1 and party.size() == 1 and TPokemonBoxes.shared().count() == 1, "nuzlocke: a dead one goes to the PC")
	TGameFlags.set_value(TBw2Nuzlocke.DEAD, TBw2Nuzlocke.DEAD_KEEP)
	TSave.new_game()


func _test_nuzlocke_capture() -> void:
	TSave.new_game()
	TBw2Nuzlocke.start()
	_new_party([_pokemon("Snivy", 30)])
	TBag.current().clear()
	TBag.current().add(&"masterball", 5)
	var section: TBw2ChallengeSection = TBw2ChallengeSection.shared()
	var recorded: Array = []
	var on_recorded: Callable = func(area: String, species: String, result: StringName) -> void: recorded.append([area, species, result])
	section.encounter_recorded.connect(on_recorded)
	_results.clear()
	var battle: TBw2WildBattle = _field_battle([_pokemon("Patrat", 3, 5)], _drive_ball_or_run, {TBw2Nuzlocke.CONTEXT_AREA: AREA_A})
	battle.nickname_answer = "Patty"
	var outcome: StringName = await _await_outcome(battle)
	check(outcome == TBw2WildBattle.CAUGHT and _results == [&""], "first encounter: caught")
	check(section.area_result(AREA_A) == TBw2ChallengeSection.RESULT_CAUGHT, "first encounter: the area is marked used, caught")
	check(recorded.size() == 2 and recorded[1][2] == TBw2ChallengeSection.RESULT_CAUGHT, "first encounter: encounter_recorded, pending then caught")
	section.encounter_recorded.disconnect(on_recorded)
	check(TBw2Nuzlocke.is_dupe("Watchog") and TBw2Nuzlocke.is_dupe("Patrat"), "dupes: the evolution line counts")
	TGameFlags.set_value(TBw2Nuzlocke.DUPES_FAMILY, false)
	check(not TBw2Nuzlocke.is_dupe("Watchog") and TBw2Nuzlocke.is_dupe("Patrat"), "dupes without the line: only the species itself")
	TGameFlags.set_value(TBw2Nuzlocke.DUPES_FAMILY, true)
	check(_has_text(battle.messages, "Give a nickname to the caught Patrat!") and TParty.current().at(1).nickname == "Patty", "nicknames: the name entry without asking")
	await _until(func() -> bool: return not TGameScreens.any_open(), 5.0)
	_results.clear()
	battle = _field_battle([_pokemon("Lillipup", 3, 6)], _drive_ball_or_run, {TBw2Nuzlocke.CONTEXT_AREA: AREA_A})
	outcome = await _await_outcome(battle)
	check(outcome == TBw2WildBattle.RAN and _results == [TBw2Nuzlocke.REFUSE_AREA_USED] and TBag.current().count(&"masterball") == 4, "first encounter: no Ball in a used area, none spent")
	await _until(func() -> bool: return not TGameScreens.any_open(), 5.0)
	_results.clear()
	battle = _field_battle([_pokemon("Watchog", 20, 6)], _drive_ball_or_run, {TBw2Nuzlocke.CONTEXT_AREA: AREA_B})
	outcome = await _await_outcome(battle)
	check(_results == [TBw2Nuzlocke.REFUSE_DUPE] and not section.is_used(AREA_B), "dupes: Patrat's family does not count, the area stays open")
	await _until(func() -> bool: return not TGameScreens.any_open(), 5.0)
	var shiny: TPokemon = _pokemon("Lillipup", 3, 8)
	shiny.shiny = true
	_results.clear()
	battle = _field_battle([shiny], _drive_ball_or_run, {TBw2Nuzlocke.CONTEXT_AREA: AREA_A})
	battle.nickname_answer = "Shine"
	outcome = await _await_outcome(battle)
	check(outcome == TBw2WildBattle.CAUGHT and _results == [&""], "shiny: a shiny may be caught in a used area")
	await _until(func() -> bool: return not TGameScreens.any_open(), 5.0)
	_results.clear()
	battle = _field_battle([_pokemon("Purrloin", 3, 6)], _drive_ball_or_run, {TBw2Nuzlocke.CONTEXT_AREA: AREA_B})
	outcome = await _await_outcome(battle)
	check(section.area_result(AREA_B) == TBw2ChallengeSection.RESULT_CAUGHT, "first encounter: another area is open")
	await _until(func() -> bool: return not TGameScreens.any_open(), 5.0)
	TGameFlags.set_value(TBw2Nuzlocke.FIRST_ENCOUNTER, false)
	_results.clear()
	battle = _field_battle([_pokemon("Pidove", 3, 6)], _drive_ball_or_run, {TBw2Nuzlocke.CONTEXT_AREA: AREA_A})
	outcome = await _await_outcome(battle)
	check(outcome == TBw2WildBattle.CAUGHT, "first encounter: off, any Pokémon may be caught")
	await _until(func() -> bool: return not TGameScreens.any_open(), 5.0)
	TSave.new_game()


func _test_nuzlocke_permadeath() -> void:
	TSave.new_game()
	TBw2Nuzlocke.start()
	var weak: TPokemon = _pokemon("Snivy", 2)
	var strong: TPokemon = _pokemon("Emboar", 60)
	_new_party([weak, strong])
	var died: Array = []
	var on_died: Callable = func(pokemon: TPokemon) -> void: died.append(pokemon)
	TBw2ChallengeSection.shared().pokemon_died.connect(on_died)
	var battle: TBw2WildBattle = _field_battle([_pokemon("Watchog", 40, 5)], _drive_fight, {TBw2Nuzlocke.CONTEXT_AREA: AREA_A})
	await _await_outcome(battle)
	check(weak.dead and weak.hp == 0 and died.has(weak), "permadeath: the fainted lead died in battle")
	check(not strong.dead, "permadeath: the other lives")
	TGameFlags.set_value(TBw2Nuzlocke.NO_REVIVE, true)
	TParty.current().heal_all()
	check(weak.hp == 0 and strong.hp == strong.max_hp(), "permadeath strict: the Pokémon Center heals the living only")
	TGameFlags.set_value(TBw2Nuzlocke.NO_REVIVE, false)
	TParty.current().heal_all()
	check(weak.dead and weak.hp == weak.max_hp(), "permadeath: by default the dead are healed and keep the mark")
	TBw2ChallengeSection.shared().pokemon_died.disconnect(on_died)
	await _until(func() -> bool: return not TGameScreens.any_open(), 5.0)
	TSave.new_game()


func _test_nuzlocke_wipe() -> void:
	TSave.new_game()
	TBw2Nuzlocke.start()
	var only: TPokemon = _pokemon("Snivy", 2)
	_new_party([only])
	var battle: TBw2WildBattle = _field_battle([_pokemon("Watchog", 40, 5)], _drive_fight)
	var outcome: StringName = await _await_outcome(battle)
	var section: TBw2ChallengeSection = TBw2ChallengeSection.shared()
	check(outcome == TBw2WildBattle.BLACKED_OUT and only.dead and TBw2Nuzlocke.is_on() and section.wipes == 1 and not section.failed, "wipe, keep: the rules stay, the blackout follows")
	check(_has_text(battle.messages, "Every Pokémon of %s has fallen..." % battle.player_name()) and _has_text(battle.messages, "Keep playing with the Nuzlocke rules?"), "wipe: says so and asks")
	check(only.hp == only.max_hp(), "wipe, keep: the blackout heals the party")
	await _until(func() -> bool: return not TGameScreens.any_open(), 5.0)
	TGameScreens.close_all()
	TSave.new_game()
	TBw2Nuzlocke.start()
	TBw2Randomizer.start(777)
	only = _pokemon("Snivy", 2)
	_new_party([only])
	battle = _field_battle([_pokemon("Watchog", 40, 5)], _drive_fight)
	battle.keep_rules_answer = false
	outcome = await _await_outcome(battle)
	check(outcome == TBw2WildBattle.BLACKED_OUT and not TBw2Nuzlocke.is_on() and TBw2ChallengeSection.shared().failed, "wipe, drop: the Nuzlocke is turned off")
	check(TBw2Randomizer.is_on(), "wipe, drop: the randomizer stays")
	check(_has_text(battle.messages, "The Nuzlocke rules are off."), "wipe, drop: says so")
	await _until(func() -> bool: return not TGameScreens.any_open(), 5.0)
	TGameScreens.close_all()
	TSave.new_game()
	TBw2Nuzlocke.start()
	TGameFlags.set_value(TBw2Nuzlocke.NO_REVIVE, true)
	only = _pokemon("Snivy", 2)
	_new_party([only])
	battle = _field_battle([_pokemon("Watchog", 40, 5)], _drive_fight)
	outcome = await _await_outcome(battle)
	check(outcome == TBw2WildBattle.BLACKED_OUT and only.dead and only.hp == only.max_hp(), "wipe, keep, strict: the dead get back on their feet this once")
	await _until(func() -> bool: return not TGameScreens.any_open(), 5.0)
	TGameScreens.close_all()
	TSave.new_game()


func _test_capture_zones() -> void:
	TSave.new_game()
	var map: TesseraMap = TesseraMap.new()
	var props: TBw2MapProperties = TBw2MapProperties.new()
	props.place_name_key = &"PLACE_ROUTE_101"
	map.properties = props
	check_eq(TBw2CaptureZones.zone_at(map, Vector2i(3, 3)), "PLACE_ROUTE_101", "zones: without a zone, the place name")
	props.capture_zone = &"route_101_south"
	check_eq(TBw2CaptureZones.zone_at(map, Vector2i(3, 3)), "route_101_south", "zones: the map's zone")
	props.capture_zone_areas.append({"zone": &"route_101_lake", "cells": Rect2i(10, 0, 5, 5)})
	check_eq(TBw2CaptureZones.zone_at(map, Vector2i(12, 2)), "route_101_lake", "zones: a part of the map is a zone of its own")
	check_eq(TBw2CaptureZones.zone_at(map, Vector2i(9, 2)), "route_101_south", "zones: the rest of the map is the map's zone")
	map.free()
	check_eq(TBw2CaptureZones.name_of("PLACE_ROUTE_101"), "Route 101", "zones: a zone the file does not name shows its id translated")
	var section: TBw2ChallengeSection = TBw2ChallengeSection.shared()
	check(TBw2CaptureZones.status("route_101_lake") == TBw2CaptureZones.STATUS_NOT_VISITED, "zones: not visited")
	section.mark_visited("route_101_lake")
	check(TBw2CaptureZones.status("route_101_lake") == TBw2CaptureZones.STATUS_PENDING, "zones: visited, pending")
	section.record("route_101_lake", "Patrat", TBw2ChallengeSection.RESULT_CAUGHT)
	section.record("route_101_south", "Lillipup", TBw2ChallengeSection.RESULT_FLED)
	check(TBw2CaptureZones.status("route_101_lake") == TBw2CaptureZones.STATUS_CAUGHT and TBw2CaptureZones.status("route_101_south") == TBw2CaptureZones.STATUS_FAILED, "zones: caught, failed")
	check(TBw2CaptureZones.ids().has("route_101_lake") and TBw2CaptureZones.ids().has("route_101_south"), "zones: the zones met are listed")
	var copy: TBw2ChallengeSection = TBw2ChallengeSection.new()
	copy.read(section.write())
	check(copy.visited.has("route_101_lake") and copy.areas.size() == 2, "zones: saved")
	TSave.new_game()


func _test_rules_screen() -> void:
	const SCENE: String = "res://addons/tessera_kuronia/screens/challenge/kuronia_challenge_screen.tscn"
	if not ResourceLoader.exists(SCENE):
		return
	TSave.new_game()
	var screen: TBw2ChallengeScreen = (load(SCENE) as PackedScene).instantiate() as TBw2ChallengeScreen
	TGameScreens.push(self, screen, &"challenge")
	await process_frame
	check(screen.step == TBw2ChallengeScreen.Step.MODE and screen.mode_step.visible and not screen.rows.is_visible_in_tree() and not screen.begin_button.visible, "rules screen: New Game first asks for the mode")
	var titles: PackedStringArray = PackedStringArray()
	for card: TBw2ChallengeModeCard in screen.mode_cards:
		titles.append(card.mode.title_key if card.mode != null else "")
	check_eq(",".join(titles), "KURONIA_MODE_NORMAL,KURONIA_MODE_NUZLOCKE,KURONIA_MODE_RANDOMLOCKE", "rules screen: three modes, Normal, Nuzlocke, Randomlocke")
	check(screen.mode_cards[0].selected_mark.visible and not screen.mode_cards[1].selected_mark.visible, "rules screen: the cursor on Normal")
	screen._action(&"move_right")
	check(screen.mode_cursor == 1 and TAudio.last_ui() == screen.move_sound and screen.move_sound != null, "rules screen: right moves to Nuzlocke, with the cursor's sound")
	var hover: InputEventMouseMotion = InputEventMouseMotion.new()
	hover.device = 0
	screen.mode_cards[2].button.gui_input.emit(hover)
	check(screen.step == TBw2ChallengeScreen.Step.MODE and screen.mode_cursor == 2 and TAudio.last_ui() == screen.move_sound, "rules screen: the mouse over Randomlocke selects it")
	var finger: InputEventMouseMotion = InputEventMouseMotion.new()
	finger.device = InputEvent.DEVICE_ID_EMULATION
	screen.mode_cards[0].button.gui_input.emit(finger)
	check(screen.mode_cursor == 2, "rules screen: a finger moving is not a hover")
	screen.mode_cards[0].button.pressed.emit()
	check(screen.step == TBw2ChallengeScreen.Step.MODE and screen.mode_cursor == 0, "rules screen: a first tap on Normal selects it")
	screen.mode_cards[2].button.pressed.emit()
	check(screen.step == TBw2ChallengeScreen.Step.MODE and screen.mode_cursor == 2, "rules screen: a first tap on Randomlocke selects it")
	screen.mode_cards[2].button.pressed.emit()
	await process_frame
	check(screen.step == TBw2ChallengeScreen.Step.RULES and screen.mode == screen.modes[2] and TAudio.last_ui() == screen.choose_sound, "rules screen: the second tap chooses Randomlocke, with its sound")
	check(TBw2Nuzlocke.is_on() and TBw2Randomizer.is_on() and TGameFlags.flag(TBw2LevelCap.ENABLED), "rules screen: Randomlocke turns the Nuzlocke, the randomizer and the level caps on")
	var expected_rows: int = 0
	for section: String in screen.active_sections:
		expected_rows += screen.rules_of(section).size()
	var headings: int = 0
	for child: Node in screen.rows.get_children():
		headings += 1 if child is TBw2ChallengeHeading else 0
	check(screen.active_sections.size() == 3 and headings == 3 and not screen.tabs.any(func(tab_node: TBw2ChallengeTab) -> bool: return tab_node.visible), "rules screen: one list with three headings, no tabs")
	check(screen.row_nodes.size() == expected_rows and expected_rows > 9 and screen.mode_label.text == "KURONIA_MODE_RANDOMLOCKE", "rules screen: every section's rules in the list (%d)" % screen.row_nodes.size())
	check(screen.summary_label.text.begins_with("Nuzlocke: 7 of 8 rules on."), "rules screen: the summary (%s)" % screen.summary_label.text)
	screen._action(&"move_left")
	check(screen.tab == 0 and screen.cursor == 0, "rules screen: left and right do nothing in one list")
	screen.move_cursor(-1)
	check(screen.cursor == screen.row_nodes.size() - 1, "rules screen: the cursor wraps to the last rule")
	screen._action(&"cancel")
	check(screen.step == TBw2ChallengeScreen.Step.MODE and screen.mode_cursor == 2 and TAudio.last_ui() == screen.cancel_sound, "rules screen: B goes back to the modes, on the one chosen")
	screen._action(&"move_left")
	screen._action(&"interact")
	await process_frame
	check(screen.mode == screen.modes[1] and TBw2Nuzlocke.is_on() and not TBw2Randomizer.is_on() and screen.active_sections.size() == 2, "rules screen: Nuzlocke turns the randomizer off and lists two sections")
	check(screen.row_nodes[0].name_label.text == tr("BW2_NUZLOCKE_FIRST_ENCOUNTER") and screen.row_nodes[0].shown_value() == tr("KURONIA_CHALLENGE_ON"), "rules screen: the first row is the first clause")
	screen.row_nodes[2].button.gui_input.emit(hover)
	check(screen.cursor == 2 and TAudio.last_ui() == screen.move_sound, "rules screen: the mouse over a row selects it")
	screen.row_nodes[1].button.pressed.emit()
	check(screen.cursor == 1 and TAudio.last_ui() == screen.move_sound, "rules screen: touching a row selects it")
	var before: bool = TGameFlags.flag(&"FLAG_NUZLOCKE_DUPES")
	screen.row_nodes[1].button.pressed.emit()
	check(TGameFlags.flag(&"FLAG_NUZLOCKE_DUPES") != before and TAudio.last_ui() == screen.change_sound, "rules screen: touching it again changes it")
	screen.change_value()
	screen._action(&"pause")
	check(screen.step == TBw2ChallengeScreen.Step.CONFIRM and screen.confirm.visible and screen.confirm.on_yes and TAudio.last_ui() == screen.confirm_sound, "rules screen: Start asks first, with its sound")
	check(screen.confirm.mode_label.text == tr("KURONIA_MODE_NUZLOCKE") and screen.confirm.summary_label.text == screen.summary(), "rules screen: the question names the mode and its rules")
	screen._action(&"move_down")
	check(not screen.confirm.on_yes and TAudio.last_ui() == screen.move_sound, "rules screen: the cursor moves to Back")
	screen.confirm.yes_button.gui_input.emit(hover)
	check(screen.confirm.on_yes and screen.step == TBw2ChallengeScreen.Step.CONFIRM and TAudio.last_ui() == screen.move_sound, "rules screen: the mouse over Begin moves the cursor there")
	screen.confirm.no_button.pressed.emit()
	check(screen.step == TBw2ChallengeScreen.Step.CONFIRM and not screen.confirm.on_yes, "rules screen: a first tap on Back only moves the cursor")
	screen.confirm.no_button.pressed.emit()
	check(screen.step == TBw2ChallengeScreen.Step.RULES and not screen.confirm.visible and screen.rows.is_visible_in_tree() and TAudio.last_ui() == screen.cancel_sound, "rules screen: the second tap on Back returns to the rules")
	screen.begin_button.pressed.emit()
	check(screen.step == TBw2ChallengeScreen.Step.CONFIRM, "rules screen: the Start button asks by touch too")
	screen.confirm.no_button.pressed.emit()
	screen.confirm.no_button.pressed.emit()
	check(screen.step == TBw2ChallengeScreen.Step.RULES, "rules screen: touching Back twice answers no")
	screen.back_button.pressed.emit()
	check(screen.step == TBw2ChallengeScreen.Step.MODE, "rules screen: the Back button goes back to the modes by touch")
	screen.change_button.pressed.emit()
	check(screen.step == TBw2ChallengeScreen.Step.RULES and screen.mode == screen.modes[1], "rules screen: the Choose button chooses the mode under the cursor")
	screen._action(&"cancel")
	screen.select_mode(0)
	screen._action(&"interact")
	check(screen.step == TBw2ChallengeScreen.Step.CONFIRM and screen.active_sections.is_empty() and not TGameFlags.flag(TBw2LevelCap.ENABLED), "rules screen: Normal has no rules, no level caps, and asks at once")
	screen.confirm.no_button.pressed.emit()
	screen.confirm.no_button.pressed.emit()
	check(screen.step == TBw2ChallengeScreen.Step.MODE, "rules screen: Back from Normal's question returns to the modes")
	screen.select_mode(1)
	screen._action(&"interact")
	check(TGameFlags.flag(TBw2LevelCap.ENABLED), "rules screen: a Nuzlocke after Normal turns the level caps on again")
	TGameScreens.register(&"zz_opening", SCENE)
	screen.next_screen = &"zz_opening"
	screen._action(&"pause")
	var begin_sound: AudioStream = screen.choose_sound
	screen.confirm.yes_button.pressed.emit()
	var closing: bool = screen.is_closing
	await process_frame
	check(closing and TGameScreens.top() != null and TGameScreens.top().screen_id == &"zz_opening" and TAudio.last_ui() == begin_sound, "rules screen: Begin closes it and opens the opening")
	TGameScreens.close_all()
	TGameScreens.unregister(&"zz_opening")
	await process_frame
	TSave.new_game()


func _test_randomizer() -> void:
	TSave.new_game()
	check_eq(TBw2Randomizer.wild_species("Patrat", AREA_A), "Patrat", "randomizer: off, nothing changes")
	var used_seed: int = TBw2Randomizer.start(12345)
	check_eq(used_seed, 12345, "randomizer: the seed given")
	var first: String = TBw2Randomizer.wild_species("Patrat", AREA_A)
	check(first != "Patrat" and first == TBw2Randomizer.wild_species("Patrat", AREA_A), "randomizer: the same species in the same area (%s)" % first)
	var start_ms: int = Time.get_ticks_msec()
	var in_b: String = TBw2Randomizer.wild_species("Patrat", AREA_B)
	print("randomizer: pool ready in %d ms" % (Time.get_ticks_msec() - start_ms))
	var bst: int = BattleDex.get_species("Patrat").get_base_stat_total()
	var first_bst: int = BattleDex.get_species(first).resolved().get_base_stat_total()
	check(absf(float(first_bst - bst)) <= float(bst) * 0.35, "randomizer: similar strength (%d against %d)" % [first_bst, bst])
	var legend: String = TBw2Randomizer.species_for("Mewtwo", "static|x")
	check(legend != "Mewtwo" and TBw2Randomizer.is_legendary(BattleDex.get_species(legend)), "randomizer: a legendary for a legendary (%s)" % legend)
	var pool_ok: bool = true
	for i: int in 40:
		var picked: BattleSpecies = BattleDex.get_species(TBw2Randomizer.species_for("Patrat", "probe|%d" % i))
		pool_ok = pool_ok and picked.num > 0 and not TBw2Randomizer.is_legendary(picked) and picked.forme.is_empty()
	check(pool_ok, "randomizer: ordinary species, base forms")
	var beyond: bool = false
	for i: int in 200:
		beyond = beyond or BattleDex.get_species(TBw2Randomizer.species_for("Lillipup", "wide|%d" % i)).num > 649
	check(beyond, "randomizer: species past Black 2 / White 2's 649 come out")
	var team: Array[TPokemon] = [_pokemon("Lillipup", 12), _pokemon("Patrat", 14)]
	var random_team: Array[TPokemon] = TBw2Randomizer.trainer_team(team, "route_1:Youngster")
	var again: Array[TPokemon] = TBw2Randomizer.trainer_team(team, "route_1:Youngster")
	check(random_team[0].species == again[0].species and random_team[1].species == again[1].species and random_team[1].level == 14, "randomizer: a trainer's team the same every battle, levels kept")
	var gift: TPokemon = TBw2Randomizer.gift(_pokemon("Snivy", 5), "res://maps/lab.tscn")
	check(gift.species != "Snivy" and gift.level == 5, "randomizer: a gift (%s)" % gift.species)
	check_eq(TBw2Randomizer.found_item(&"potion", "res://maps/a.tscn:Ball"), &"potion", "randomizer: items off by default")
	TGameFlags.set_value(TBw2Randomizer.ITEMS, true)
	var found: StringName = TBw2Randomizer.found_item(&"potion", "res://maps/a.tscn:Ball")
	check(found == TBw2Randomizer.found_item(&"potion", "res://maps/a.tscn:Ball") and TItems.item(found) != null and not TItems.item(found).key_item, "randomizer: a found item, the same each time (%s)" % found)
	check_eq(TBw2Randomizer.found_item(&"bicycle", "res://maps/a.tscn:Ball"), &"bicycle", "randomizer: key items stay")
	TGameFlags.set_value(TBw2Randomizer.ABILITIES, true)
	var oshawott: TPokemon = _pokemon("Oshawott", 16)
	TBw2Randomizer.apply_ability(oshawott)
	var random_ability: String = oshawott.ability
	check(random_ability != "torrent" and BattleDex.get_ability(random_ability) != null, "randomizer: a random ability (%s)" % random_ability)
	TBw2Evolution.evolve(oshawott, "Dewott")
	check_eq(oshawott.ability, TBw2Randomizer.ability_for("Dewott", "0"), "randomizer: the evolution keeps the slot's random ability")
	TBw2Randomizer.start(54321)
	var other_seed: int = 0
	for area: String in ["a", "b", "c", "d"]:
		if TBw2Randomizer.wild_species("Patrat", area) != _with_seed(12345, "Patrat", area):
			other_seed += 1
	check(other_seed >= 3, "randomizer: another seed, other species (%d of 4 differ)" % other_seed)
	check(in_b == _with_seed(12345, "Patrat", AREA_B), "randomizer: the seed decides, not the order")
	TSave.new_game()


func _test_zones_screen() -> void:
	const SCENE: String = "res://addons/tessera_kuronia/screens/zones/kuronia_zones_screen.tscn"
	if not ResourceLoader.exists(SCENE):
		return
	TSave.new_game()
	check(not TBw2CaptureZones.menu_visible(), "zones: no pause menu entry without the Nuzlocke")
	TBw2Nuzlocke.start()
	check(TBw2CaptureZones.menu_visible() == TGameScreens.has(TBw2CaptureZones.SCREEN_ID), "zones: the entry shows with the Nuzlocke when the game has the screen")
	var zones_entry: TStartMenu.Entry = TStartMenu.entry(TBw2CaptureZones.SCREEN_ID)
	check(zones_entry != null and not zones_entry.listed, "zones: the entry is never a row of the pause list, only a shortcut")
	var kuronia_menu: PackedScene = load("res://addons/tessera_kuronia/screens/start_menu/kuronia_start_menu.tscn") as PackedScene
	if kuronia_menu != null:
		var menu: TStartMenuScreen = kuronia_menu.instantiate() as TStartMenuScreen
		check(menu.shortcut_buttons.get(TBw2CaptureZones.SCREEN_ID) is BaseButton and menu.shortcuts.get(&"page_previous") == TBw2CaptureZones.SCREEN_ID and not menu.entry_ids.has(TBw2CaptureZones.SCREEN_ID), "zones: Kuronia's pause menu opens them with a button of its bottom bar and L, not a row")
		check(menu.shortcut_buttons.get(&"box") is BaseButton and not menu.shortcut_buttons.has(&"link") and menu.shortcut_button_keys.size() == 2, "zones: Kuronia's bottom bar also has a touch button for PC Storage with its key, and none for Link (the C-Gear opens from the field)")
		menu.free()
	var template_menu: PackedScene = load("res://addons/tessera_pokebw2/screens/start_menu/bw2_start_menu_screen.tscn") as PackedScene
	var b2w2: TStartMenuScreen = template_menu.instantiate() as TStartMenuScreen
	check(b2w2.shortcut_buttons.get(TBw2CaptureZones.SCREEN_ID) is BaseButton and b2w2.shortcuts.get(&"page_previous") == TBw2CaptureZones.SCREEN_ID, "zones: the template's B2W2 pause menu opens them with a button and L too")
	var box_item: TStartMenuItem = null
	for item: TStartMenuItem in b2w2.own_entries:
		if item != null and item.id == &"box":
			box_item = item
	check(box_item != null and box_item.screen_id == &"box" and b2w2.shortcuts.get(&"box_mode") == &"box" and b2w2.shortcut_buttons.get(&"box") is BaseButton, "zones: the template's pause menu also opens PC Storage with a pill and Y")
	b2w2.free()
	var section: TBw2ChallengeSection = TBw2ChallengeSection.shared()
	for i: int in 9:
		section.mark_visited("ZONE_%d" % i)
	section.record("ZONE_0", "Patrat", TBw2ChallengeSection.RESULT_CAUGHT)
	section.record("ZONE_1", "Lillipup", TBw2ChallengeSection.RESULT_DEFEATED)
	var screen: TBw2ZonesScreen = (load(SCENE) as PackedScene).instantiate() as TBw2ZonesScreen
	root.add_child(screen)
	screen._opened()
	await process_frame
	check(screen.zones.size() >= 9 and screen.row_nodes.size() == screen.visible_rows and screen.rows.get_child_count() == screen.visible_rows, "zones: one row per zone in view (%d)" % screen.row_nodes.size())
	var first: TBw2ZoneRow = null
	for row: TBw2ZoneRow in screen.row_nodes:
		if row.species_label.text == "Patrat":
			first = row
	check(first != null and first.caught_mark.visible and not first.pending_mark.visible and first.picture.visible, "zones: a caught zone with its Pokémon")
	check(screen.count_label.text.begins_with("Caught: 1 · Failed: 1"), "zones: the count (%s)" % screen.count_label.text)
	check(screen.more_below.visible and not screen.more_above.visible, "zones: more below")
	screen._action(&"move_down")
	check(screen.first == 1 and screen.more_above.visible, "zones: down scrolls")
	screen.queue_free()
	await process_frame
	await _test_zones_touch(SCENE)
	TSave.new_game()


## The zones by touch, opened as the game opens them: the pad hidden, the Options screen's sounds, a
## finger dragged up and down on the rows scrolls them, the wheel too, and the back button closes.
func _test_zones_touch(scene: String) -> void:
	var screen: TBw2ZonesScreen = (load(scene) as PackedScene).instantiate() as TBw2ZonesScreen
	TGameScreens.push(root.get_tree(), screen, TBw2CaptureZones.SCREEN_ID, {})
	await process_frame
	await process_frame
	check(TTouchControls.hidden_by.has(screen._pad_reason()), "zones touch: the on-screen pad is hidden")
	var options: TOptionsScreen = (load("res://addons/tessera_pokebw2/screens/options/bw2_options_screen.tscn") as PackedScene).instantiate() as TOptionsScreen
	check(screen.move_sound != null and screen.move_sound == options.move_sound and screen.close_sound == options.close_sound, "zones touch: the Options screen's sounds")
	options.free()
	var viewport: Viewport = screen.get_viewport()
	viewport.notification(Node.NOTIFICATION_VP_MOUSE_ENTER)
	var start: Vector2 = screen.rows.get_global_rect().get_center()
	var step: float = screen.row_nodes[0].size.y + float(screen.rows.get_theme_constant(&"separation"))
	_zones_mouse(viewport, start, true)
	for i: int in 4:
		var motion: InputEventMouseMotion = InputEventMouseMotion.new()
		motion.position = start - Vector2(0, step * 0.5 * float(i + 1))
		motion.global_position = motion.position
		motion.relative = Vector2(0, -step * 0.5)
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		viewport.push_input(motion, true)
		await process_frame
	_zones_mouse(viewport, start - Vector2(0, step * 2.0), false)
	check(screen.first == 2, "zones touch: a finger dragged up two rows shows two rows further (%d)" % screen.first)
	var wheel: InputEventMouseButton = InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	wheel.position = start
	wheel.global_position = start
	viewport.push_input(wheel, true)
	check(screen.first == 1, "zones touch: the wheel scrolls back")
	screen.back_button.notification(Control.NOTIFICATION_MOUSE_ENTER)
	var back: Vector2 = screen.back_button.get_global_rect().get_center()
	_zones_mouse(viewport, back, true)
	await process_frame
	_zones_mouse(viewport, back, false)
	await process_frame
	check(not is_instance_valid(screen) or screen.is_closing or not screen.is_inside_tree(), "zones touch: a tap on Back closes the screen")
	TGameScreens.close_all()
	await process_frame


func _zones_mouse(viewport: Viewport, point: Vector2, pressed: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	event.position = point
	event.global_position = point
	viewport.push_input(event, true)


func _with_seed(value: int, species: String, area: String) -> String:
	var keep: int = TGameFlags.number(TBw2Randomizer.SEED)
	TGameFlags.set_value(TBw2Randomizer.SEED, value)
	var result: String = TBw2Randomizer.wild_species(species, area)
	TGameFlags.set_value(TBw2Randomizer.SEED, keep)
	return result
