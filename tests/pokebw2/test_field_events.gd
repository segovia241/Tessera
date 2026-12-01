extends TTest

const MAP: String = "res://tests/fixtures/pokebw2_maps/maps/test_map.tscn"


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
	await _test_trainer_lines(map)
	await _test_sight(map)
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
	var seen_trainer: bool = await _fight_through(lead)
	var refused_run: bool = _refused_ball
	await _frames(10)
	check(seen_trainer and _team_size == 2, "trainer: the battle has its two Pokémon, no running")
	check(refused_run, "trainer: no Balls against a trainer")
	check(TScript.trainer_defeated(str(found["key"])), "trainer: beaten for good (%s)" % found["key"])
	check(TBag.current().money == money + 4 * 3 * 4, "trainer: the prize money (%d)" % (TBag.current().money - money))
	await _close_messages()
	_talk(map, joey)
	await _frames(20)
	check(TBw2WildBattle.active == null and not TBw2Encounters.is_busy(), "trainer: beaten, it only talks")
	await _close_messages()


## A project trainer's lines during the battle (B2W2's trainer hints): the first damage, its last
## Pokémon sent, and that one under half its HP, each once, in that order.
func _test_trainer_lines(map: TesseraMap) -> void:
	var id: String = "zz_lines_trainer"
	var dir: String = ProjectSettings.globalize_path(TBw2Trainers.DIR)
	var made_dir: bool = not DirAccess.dir_exists_absolute(dir)
	DirAccess.make_dir_recursive_absolute(dir)
	var file: String = dir.path_join(id + ".json")
	var lines: Translation = Translation.new()
	lines.locale = TranslationServer.get_locale()
	var said: Dictionary[String, String] = {"FIRST_DAMAGE": "Ouch, you got me!", "LAST_POKEMON_SENT": "My last one!", "LAST_POKEMON_LOW_HP": "Hang on!"}
	var messages: Dictionary = {}
	for event: String in said:
		messages[event] = "TRAINER_ZZ_LINES_" + event
		lines.add_message("TRAINER_ZZ_LINES_" + event, said[event])
	TranslationServer.add_translation(lines)
	var out: FileAccess = FileAccess.open(file, FileAccess.WRITE)
	out.store_string(JSON.stringify({"name": "Liner", "class": "youngster", "money": 4, "messages": messages,
		"party": [{"species": "Patrat", "level": 20}, {"species": "Lillipup", "level": 20}]}))
	out.close()
	TParty.current().clear()
	var lead: TPokemon = TPokemon.create("Snivy", 50)
	lead.moves = PackedStringArray(["tackle"])
	lead.restore_pp()
	TParty.current().add(lead)
	var liner: TesseraActor = _add(map, "ZzLiner", Vector2i(40, 3), TBw2FieldEvent.Kind.TRAINER, "", 1, "")
	var data: TBw2FieldEvent = liner.get_node("Pokemon") as TBw2FieldEvent
	data.trainer_id = id
	data._ready()
	_talk(map, liner)
	var heard: PackedStringArray = PackedStringArray()
	var battle: TBw2WildBattle = null
	for i: int in 12000:
		await physics_frame
		if TMessage.is_open() and TBw2WildBattle.active == null:
			_press_a()
		if TBw2WildBattle.active != null:
			battle = TBw2WildBattle.active
		if battle != null and TBw2WildBattle.active != null and battle.scene != null:
			battle.interactive = false
			battle.scene.presenter.speed = 0.0
			heard = battle.scene.presenter.messages.duplicate()
			if battle.scene.command_menu.visible:
				battle.scene.command_menu.fight_button.pressed.emit()
			elif battle.scene.move_menu.visible:
				battle.scene.move_menu.move_chosen.emit(0, "")
		if TBw2WildBattle.active == null and not TBw2Encounters.is_busy() and battle != null:
			break
	await _frames(10)
	var order: PackedInt32Array = PackedInt32Array()
	for event: String in ["FIRST_DAMAGE", "LAST_POKEMON_SENT", "LAST_POKEMON_LOW_HP"]:
		order.append(heard.find(said[event]))
	check(order[0] >= 0 and order[1] > order[0] and order[2] > order[1], "lines: first damage, last Pokémon sent, last one under half its HP, in order (%s)" % order)
	var once: bool = true
	for event: String in said:
		once = once and heard.count(said[event]) == 1
	check(once, "lines: each said once")
	await _close_messages()
	liner.queue_free()
	TranslationServer.remove_translation(lines)
	DirAccess.remove_absolute(file)
	if made_dir:
		DirAccess.remove_absolute(dir)
		var parent: String = dir.get_base_dir()
		if DirAccess.get_files_at(parent).is_empty() and DirAccess.get_directories_at(parent).is_empty():
			DirAccess.remove_absolute(parent)


var _refused_ball: bool = false
var _team_size: int = 0


## Drives a trainer battle that starts from a script to its end; whether one was seen.
func _fight_through(lead: TPokemon) -> bool:
	var battle: TBw2WildBattle = null
	var seen_trainer: bool = false
	_refused_ball = false
	for i: int in 12000:
		await physics_frame
		if TMessage.is_open() and TBw2WildBattle.active == null:
			_press_a()
		if TBw2WildBattle.active != null:
			battle = TBw2WildBattle.active
		if battle != null and TBw2WildBattle.active != null and battle.scene != null:
			seen_trainer = seen_trainer or (battle.is_trainer() and not bool(battle.context.get("can_run", true)))
			_team_size = battle.wild.size()
			_refused_ball = _refused_ball or battle.ball_refusal() == &"BW2_BATTLE_BALL_TRAINER"
			battle.interactive = false
			battle.scene.presenter.speed = 0.0
			if battle.scene.command_menu.visible:
				battle.scene.command_menu.fight_button.pressed.emit()
			elif battle.scene.move_menu.visible:
				battle.scene.move_menu.move_chosen.emit(_attack(lead), "")
		if TBw2WildBattle.active == null and not TBw2Encounters.is_busy() and seen_trainer:
			break
	await _frames(10)
	return seen_trainer


func _test_sight(map: TesseraMap) -> void:
	TParty.current().at(0).heal()
	var row: Vector2i = _free_row(map, 5)
	var sam: TesseraActor = _add(map, "ZzSam", row + Vector2i(4, 0), TBw2FieldEvent.Kind.TRAINER, "", 1, "")
	var data: TBw2FieldEvent = sam.get_node("Pokemon") as TBw2FieldEvent
	data.trainer_name = "Sam"
	data.party = PackedStringArray(["Patrat 2"])
	data.sight = 4
	map.register_actor_node(sam)
	await _frames(2)
	var player: TesseraPlayer = TBw2Encounters.local_player(map)
	map.world.face(sam.actor, TDir.LEFT)
	check(TBw2Trainers.sees(map.world, sam.actor, row + Vector2i(1, 0), 4) and not TBw2Trainers.sees(map.world, sam.actor, row + Vector2i(1, 1), 4)
		and not TBw2Trainers.sees(map.world, sam.actor, row + Vector2i(6, 0), 4), "sight: straight ahead only, within its range")
	map.world.place_actor(player.actor, row + Vector2i(1, 0), TDir.DOWN)
	map.world.step_finished.emit(player.actor)
	var seen: bool = await _fight_through(TParty.current().at(0))
	check(seen, "sight: seeing the player, it walks up and battles")
	check(TScript.trainer_defeated(str(TBw2Trainers.find_for_test(map, sam)["key"])), "sight: beaten after the battle")
	await _close_messages()
	map.world.step_finished.emit(player.actor)
	await _frames(20)
	check(not TBw2Encounters.is_busy() and TBw2WildBattle.active == null, "sight: a beaten trainer does not battle again")
	await _close_messages()
	TParty.current().at(0).heal()
	var kim_row: Vector2i = _free_row(map, 5)
	var kim: TesseraActor = _add(map, "ZzKim", kim_row + Vector2i(4, 0), TBw2FieldEvent.Kind.TRAINER, "", 1, "")
	var kim_data: TBw2FieldEvent = kim.get_node("Pokemon") as TBw2FieldEvent
	kim_data.trainer_name = "Kim"
	kim_data.party = PackedStringArray(["Patrat 2"])
	kim_data.sight = 4
	map.register_actor_node(kim)
	await _frames(2)
	map.world.face(kim.actor, TDir.RIGHT)
	map.world.place_actor(player.actor, kim_row + Vector2i(1, 0), TDir.DOWN)
	await _frames(5)
	check(not TBw2Encounters.is_busy() and TBw2WildBattle.active == null, "sight: a trainer looking away does not see the player")
	kim.actor.walk_area = Vector2i(0, 0)
	map.world.face(kim.actor, TDir.LEFT)
	check(await _fight_through(TParty.current().at(0)), "sight: a trainer turning to a player who stands still spots them (B2W2 checks every frame)")
	check(kim.actor.cell == kim_row + Vector2i(2, 0) and kim.actor.walk_area == Vector2i(0, 0),
		"approach: a trainer that only looks around (range 0) still walks up to the player, and keeps its range (at %s)" % kim.actor.cell)
	await _close_messages()


## The left end of `length` free cells in a row on the map.
func _free_row(map: TesseraMap, length: int) -> Vector2i:
	for y: int in range(1, map.world.grid.size.y - 1):
		for x: int in range(1, map.world.grid.size.x - length):
			var free: bool = true
			for i: int in length:
				var cell: Vector2i = Vector2i(x + i, y)
				free = free and not map.world.grid.is_blocked(cell) and map.world.actor_at(cell) == null
			if free:
				return Vector2i(x, y)
	return Vector2i(1, 1)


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
