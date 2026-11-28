extends TTest

const MAP: String = "res://tests/fixtures/pokebw2_maps/maps/test_map.tscn"

var _pressing: bool = false


func run() -> void:
	time_limit = 300.0
	TBw2EvolutionScreen.time_scale = 16.0
	TGameBoot.ensure()
	TSave.new_game()
	_test_rules()
	_test_evolve()
	change_scene_to_file(MAP)
	await _frames(20)
	TGameScreens.close_all()
	await _test_screen()
	await _test_after_battle()
	await _test_in_battle()
	await _test_stone()
	await _test_learning()
	_pressing = false
	TBw2Evolution.night_override = -1


func _make(species: String, level: int, gender: String = "") -> TPokemon:
	var pokemon: TPokemon = TPokemon.create(species, level)
	if not gender.is_empty():
		pokemon.gender = gender
	return pokemon


func _test_rules() -> void:
	check_eq(TBw2Evolution.by_level(_make("Charmander", 16)), "Charmeleon", "level: Charmander at 16")
	check_eq(TBw2Evolution.by_level(_make("Charmander", 15)), "", "level: not before its level")
	var held: TPokemon = _make("Charmander", 20)
	held.item = "Everstone"
	check_eq(TBw2Evolution.by_level(held), "", "level: an Everstone stops it")
	check_eq(TBw2Evolution.by_item(_make("Pikachu", 10), "thunderstone"), "Raichu", "item: Thunder Stone on Pikachu")
	check_eq(TBw2Evolution.by_item(_make("Eevee", 10), "firestone"), "Flareon", "item: Fire Stone on Eevee")
	check_eq(TBw2Evolution.by_item(_make("Charmander", 10), "firestone"), "", "item: no effect on others")
	check_eq(TBw2Evolution.by_item(_make("Kirlia", 30, "M"), "dawnstone"), "Gallade", "item: Dawn Stone on a male Kirlia")
	check_eq(TBw2Evolution.by_item(_make("Kirlia", 30, "F"), "dawnstone"), "", "item: not on a female one")
	var golbat: TPokemon = _make("Golbat", 25)
	golbat.friendship = 100
	check_eq(TBw2Evolution.by_level(golbat), "", "friendship: low, no")
	golbat.friendship = 230
	check_eq(TBw2Evolution.by_level(golbat), "Crobat", "friendship: high, Crobat")
	var eevee: TPokemon = _make("Eevee", 20)
	eevee.friendship = 230
	TBw2Evolution.night_override = 0
	check_eq(TBw2Evolution.by_level(eevee), "Espeon", "friendship by day: Espeon")
	TBw2Evolution.night_override = 1
	check_eq(TBw2Evolution.by_level(eevee), "Umbreon", "friendship at night: Umbreon")
	TBw2Evolution.night_override = -1


func _test_evolve() -> void:
	var mon: TPokemon = _make("Charmander", 16)
	mon.hp = mon.max_hp() - 5
	var old_max: int = mon.max_hp()
	TBw2Evolution.evolve(mon, "Charmeleon")
	check(mon.species == "Charmeleon" and mon.max_hp() > old_max and mon.hp == mon.max_hp() - 5, "evolve: species changed, the damage kept")
	check_eq(mon.display_name(), "Charmeleon", "evolve: the name follows the species")
	var named: TPokemon = _make("Charmander", 16)
	named.nickname = "Flamy"
	TBw2Evolution.evolve(named, "Charmeleon")
	check_eq(named.display_name(), "Flamy", "evolve: a nickname stays")


func _test_screen() -> void:
	var mon: TPokemon = _make("Charmander", 16)
	_pressing = true
	_press_loop()
	var evolved: bool = await TBw2EvolutionScreen.play(get_root().get_tree(), mon, "Charmeleon")
	check(evolved and mon.species == "Charmeleon", "screen: it evolves")
	check(not TGameScreens.any_open(), "screen: closed after")
	var stopped: TPokemon = _make("Charmander", 16)
	_pressing = false
	var done: Array[bool] = [false, false]
	_play_and_cancel(stopped, done)
	for i: int in 20000:
		await process_frame
		if done[0]:
			break
	check(done[0] and not done[1] and stopped.species == "Charmander", "screen: B stops it")
	await _frames(5)


func _play_and_cancel(mon: TPokemon, done: Array[bool]) -> void:
	_cancel_when_animating()
	var evolved: bool = await TBw2EvolutionScreen.play(get_root().get_tree(), mon, "Charmeleon")
	done[1] = evolved
	done[0] = true


func _cancel_when_animating() -> void:
	for i: int in 20000:
		await process_frame
		var top: TGameScreen = TGameScreens.top()
		if TMessage.is_open():
			_press(TPad.A)
		elif top is TBw2EvolutionScreen and (top as TBw2EvolutionScreen)._pieces.is_moving():
			_press(TPad.B)
			break
	_pressing = true
	_press_loop()


func _test_after_battle() -> void:
	var snivy: TPokemon = _make("Snivy", 16)
	snivy.experience = snivy.experience_at(17) - 1
	TParty.current().clear()
	TParty.current().add(snivy)
	var foe: TPokemon = _make("Patrat", 3)
	foe.hp = 1
	_pressing = true
	_press_loop()
	var battle: TBw2WildBattle = TBw2WildBattle.start(null, null, [foe] as Array[TPokemon], {"speed": 0.0})
	battle.interactive = false
	for i: int in 30000:
		await process_frame
		if not battle.outcome.is_empty():
			break
		if battle.scene != null and battle.scene.request != null and battle.scene.command_menu.visible:
			battle.scene.command_menu.fight_button.pressed.emit()
			battle.scene.move_menu.move_chosen.emit(_attack(snivy), "")
	check_eq(battle.outcome, TBw2WildBattle.WON, "after battle: won")
	check(snivy.level >= 17 and snivy.species == "Servine", "after battle: grown to 17, it evolved into Servine (%s %d)" % [snivy.species, snivy.level])
	_pressing = false
	await _frames(5)


func _test_in_battle() -> void:
	TGameFlags.set_value(TBw2Flags.BATTLE_EVOLUTION, true)
	var snivy: TPokemon = _make("Snivy", 16)
	snivy.experience = snivy.experience_at(17) - 1
	TParty.current().clear()
	TParty.current().add(snivy)
	var foes: Array[TPokemon] = [_make("Patrat", 3), _make("Patrat", 3)]
	foes[0].hp = 1
	_pressing = true
	_press_loop()
	var battle: TBw2WildBattle = TBw2WildBattle.start(null, null, foes, {"speed": 0.0, "trainer": true, "trainer_name": "Joey", "can_run": false})
	battle.interactive = false
	var on_field: bool = false
	for i: int in 30000:
		await process_frame
		if not battle.outcome.is_empty():
			break
		if battle.scene != null:
			var mon: TBattleState.Mon = battle.scene.presenter.state.mon_of("p1a: Snivy")
			on_field = on_field or (mon != null and mon.species == "Servine" and not TGameScreens.is_open(&"bw2_evolution"))
			if battle.scene.request != null and battle.scene.command_menu.visible:
				battle.scene.command_menu.fight_button.pressed.emit()
				battle.scene.move_menu.move_chosen.emit(_attack(snivy), "")
	check(on_field, "in battle: with the flag, it evolves during the battle and the field shows Servine")
	check(battle.outcome == TBw2WildBattle.WON and snivy.species == "Servine", "in battle: the battle goes on and is won as Servine")
	TGameFlags.set_value(TBw2Flags.BATTLE_EVOLUTION, false)
	_pressing = false
	await _frames(5)


func _test_stone() -> void:
	TParty.current().clear()
	var pikachu: TPokemon = _make("Pikachu", 10)
	TParty.current().add(pikachu)
	var item: TItem = TItems.item(&"thunderstone")
	check(item != null and TItemUse.can_use(item), "stone: the bag can use a Thunder Stone")


func _test_learning() -> void:
	_pressing = false
	var mon: TPokemon = _make("Charmander", 10)
	mon.moves = PackedStringArray(["scratch", "growl", "ember", "smokescreen"])
	mon.move_pp = PackedInt32Array([35, 40, 25, 20])
	mon.pp_ups = PackedInt32Array([0, 0, 0, 0])
	var done: Array[int] = [-1]
	_learn_in_background(mon, "dragonrage", done)
	var forgot_with_summary: bool = false
	for i: int in 3000:
		await process_frame
		if done[0] >= 0:
			break
		var top: TGameScreen = TGameScreens.top()
		if top != null and top.screen_id == &"summary":
			forgot_with_summary = str(top.args.get("forget_move", "")) == "dragonrage"
			top.close(1)
		elif TMessage.is_open() and i % 3 == 0:
			_press(TPad.A)
	check(forgot_with_summary, "learning: four moves, FORGET opens the summary in its forget mode")
	check(done[0] == 1 and mon.moves[1] == "dragonrage" and mon.moves.size() == 4, "learning: the move picked is replaced (%s)" % ",".join(mon.moves))
	var keeper: TPokemon = _make("Charmander", 10)
	keeper.moves = PackedStringArray(["scratch", "growl", "ember", "smokescreen"])
	keeper.move_pp = PackedInt32Array([35, 40, 25, 20])
	keeper.pp_ups = PackedInt32Array([0, 0, 0, 0])
	done[0] = -1
	_learn_in_background(keeper, "dragonrage", done)
	var asked: int = 0
	for i: int in 3000:
		await process_frame
		if done[0] >= 0:
			break
		if TMessage.is_open() and i % 3 == 0:
			var box: TMessageScreen = TMessage.box()
			if box != null and not box._choices.is_empty() and asked == 0:
				asked = 1
				_press(TPad.B)
			else:
				_press(TPad.A)
	check(done[0] == 0 and not keeper.knows_move("dragonrage"), "learning: keeping the old moves and giving up, it is not learned")
	var room: TPokemon = _make("Charmander", 5)
	room.moves = PackedStringArray(["scratch"])
	room.move_pp = PackedInt32Array([35])
	room.pp_ups = PackedInt32Array([0])
	done[0] = -1
	_pressing = true
	_press_loop()
	_learn_in_background(room, "ember", done)
	for i: int in 600:
		await process_frame
		if done[0] >= 0:
			break
	check(done[0] == 1 and room.knows_move("ember"), "learning: with room it is learned")
	_pressing = false
	await _frames(5)


func _learn_in_background(mon: TPokemon, move: String, done: Array[int]) -> void:
	var learned: bool = await TBw2MoveLearning.learn(get_root().get_tree(), mon, move)
	done[0] = 1 if learned else 0


func _attack(pokemon: TPokemon) -> int:
	for i: int in pokemon.moves.size():
		var move: BattleMove = BattleDex.get_move(pokemon.moves[i])
		if move != null and move.category != "Status":
			return i
	return 0


func _press_loop() -> void:
	while _pressing:
		await process_frame
		if TMessage.is_open():
			_press(TPad.A)


func _press(button: int) -> void:
	var press: InputEventAction = InputEventAction.new()
	press.action = TPad.action(button)
	press.pressed = true
	Input.parse_input_event(press)
	var release: InputEventAction = InputEventAction.new()
	release.action = TPad.action(button)
	release.pressed = false
	Input.parse_input_event(release)


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame
