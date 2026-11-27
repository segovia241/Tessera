extends TTest

const MAP: String = "res://app/modules/pokebw2/demo/maps/test_map.tscn"


func run() -> void:
	TGameBoot.ensure()
	TSave.new_game()
	check(not TScript.is_stub("setwildbattle") and not TScript.is_stub("dowildbattle") and TScript.has_command("berrytree"), "commands: the module makes them real")
	var map: TesseraMap = (load(MAP) as PackedScene).instantiate() as TesseraMap
	var ball: TesseraActor = _add(map, "ZzBall", Vector2i(30, 3), TBw2FieldEvent.Kind.ITEM, "potion", 2, "FLAG_ZZ_BALL")
	var hidden: TesseraActor = _add(map, "ZzHidden", Vector2i(32, 3), TBw2FieldEvent.Kind.HIDDEN_ITEM, "oranberry", 1, "FLAG_ZZ_HIDDEN")
	var tree: TesseraActor = _add(map, "ZzTree", Vector2i(34, 3), TBw2FieldEvent.Kind.BERRY_TREE, "sitrusberry", 3, "")
	var legend: TesseraActor = _add(map, "ZzLegend", Vector2i(36, 3), TBw2FieldEvent.Kind.STATIC, "", 1, "FLAG_ZZ_LEGEND")
	(legend.get_node("Pokemon") as TBw2FieldEvent).species = "Mewtwo"
	(legend.get_node("Pokemon") as TBw2FieldEvent).level = 70
	root.add_child(map)
	current_scene = map
	await _frames(6)
	var event: TesseraEvent = ball.get_node("Event") as TesseraEvent
	check(event.script_label.begins_with(TBw2FieldEvents.PROGRAM_PREFIX) and event.script_label.ends_with(":Main"), "item: the event runs the built script")
	check(TBw2FieldEvents.source(legend.get_node("Pokemon")).contains("setwildbattle(Mewtwo, 70)"), "static: its script sets up the battle")
	var potions: int = TBag.current().count(&"potion")
	_talk(map, ball)
	await _frames(6)
	check_eq(TBag.current().count(&"potion"), potions + 2, "item ball: its items go to the bag")
	check(TScript.get_flag("FLAG_ZZ_BALL") and not ball.visible, "item ball: gone through its flag")
	await _close_messages()
	_talk(map, hidden)
	await _frames(6)
	check(TBag.current().count(&"oranberry") >= 1 and TScript.get_flag("FLAG_ZZ_HIDDEN"), "hidden item: found")
	await _close_messages()
	var berries: int = TBag.current().count(&"sitrusberry")
	_talk(map, tree)
	await _frames(6)
	check_eq(TBag.current().count(&"sitrusberry"), berries + 3, "berry tree: its berries")
	await _close_messages()
	_talk(map, tree)
	await _frames(6)
	check_eq(TBag.current().count(&"sitrusberry"), berries + 3, "berry tree: none again the same day")
	check(tree.visible, "berry tree: stays")
	await _close_messages()
	await _test_trainer(map)
	map.queue_free()
	await _frames(2)


func _test_trainer(map: TesseraMap) -> void:
	TParty.current().clear()
	var lead: TPokemon = TPokemon.create("Snivy", 40)
	TParty.current().add(lead)
	var money: int = TBag.current().money
	var joey: TesseraActor = _add(map, "ZzJoey", Vector2i(38, 3), TBw2FieldEvent.Kind.TRAINER, "", 1, "")
	var data: TBw2FieldEvent = joey.get_node("Pokemon") as TBw2FieldEvent
	data.trainer_name = "Joey"
	data.party = PackedStringArray(["Patrat 2", "Lillipup 3"])
	data.intro_text = "Let's battle!"
	data.defeat_text = "You're strong!"
	data._ready()
	var found: Dictionary = TBw2Trainers.find_for_test(map, joey)
	check(found.get("name") == "Joey" and (found.get("party", []) as Array).size() == 2, "trainer: its name and team from the editor's component")
	_talk(map, joey)
	var battle: TBw2WildBattle = null
	var seen_trainer: bool = false
	var refused_run: bool = false
	for i: int in 12000:
		await physics_frame
		if TMessage.is_open() and TBw2WildBattle.active == null:
			_press_a()
		if TBw2WildBattle.active != null:
			battle = TBw2WildBattle.active
		if battle != null and TBw2WildBattle.active != null and battle.scene != null:
			seen_trainer = seen_trainer or (battle.is_trainer() and battle.wild.size() == 2 and not bool(battle.context.get("can_run", true)))
			refused_run = refused_run or battle.ball_refusal() == &"BW2_BATTLE_BALL_TRAINER"
			battle.interactive = false
			battle.scene.presenter.speed = 0.0
			if battle.scene.command_menu.visible:
				battle.scene.command_menu.fight_button.pressed.emit()
			elif battle.scene.move_menu.visible:
				battle.scene.move_menu.move_chosen.emit(_attack(lead), "")
		if TBw2WildBattle.active == null and not TBw2Encounters.is_busy() and seen_trainer:
			break
	await _frames(10)
	check(seen_trainer, "trainer: the battle has its two Pokémon, no running")
	check(refused_run, "trainer: no Balls against a trainer")
	check(TScript.trainer_defeated(str(found["key"])), "trainer: beaten for good (%s)" % found["key"])
	check(TBag.current().money == money + 4 * 3 * 4, "trainer: the prize money (%d)" % (TBag.current().money - money))
	await _close_messages()
	_talk(map, joey)
	await _frames(20)
	check(TBw2WildBattle.active == null and not TBw2Encounters.is_busy(), "trainer: beaten, it only talks")
	await _close_messages()


func _attack(pokemon: TPokemon) -> int:
	for i: int in pokemon.moves.size():
		var move: BattleMove = BattleDex.get_move(pokemon.moves[i])
		if move != null and move.category != "Status":
			return i
	return 0


func _press_a() -> void:
	var press: InputEventAction = InputEventAction.new()
	press.action = TPad.action(TPad.A)
	press.pressed = true
	Input.parse_input_event(press)
	var release: InputEventAction = InputEventAction.new()
	release.action = TPad.action(TPad.A)
	release.pressed = false
	Input.parse_input_event(release)


func _add(map: TesseraMap, node_name: String, cell: Vector2i, kind: TBw2FieldEvent.Kind, item: String, quantity: int, flag: String) -> TesseraActor:
	var actor: TesseraActor = TesseraActor.new()
	actor.name = node_name
	actor.position = Vector2(cell.x * 16 + 8, (cell.y + 1) * 16)
	var event: TesseraEvent = TesseraEvent.new()
	event.name = "Event"
	event.event_flag = flag
	actor.add_child(event)
	var data: TBw2FieldEvent = TBw2FieldEvent.new()
	data.name = "Pokemon"
	data.kind = kind
	data.item = item
	data.quantity = quantity
	actor.add_child(data)
	map.add_child(actor)
	return actor


func _talk(map: TesseraMap, actor: TesseraActor) -> void:
	var event: TesseraEvent = actor.get_node("Event") as TesseraEvent
	var parts: PackedStringArray = event.script_label.rsplit(":", true, 1)
	TScript.run(map, parts[0], parts[1], actor)


func _close_messages() -> void:
	for i: int in 200:
		if not TMessage.is_open():
			return
		var press: InputEventAction = InputEventAction.new()
		press.action = TPad.action(TPad.A)
		press.pressed = true
		Input.parse_input_event(press)
		await process_frame
		var release: InputEventAction = InputEventAction.new()
		release.action = TPad.action(TPad.A)
		release.pressed = false
		Input.parse_input_event(release)
		await process_frame


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame
