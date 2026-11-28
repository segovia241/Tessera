extends SceneTree
## Wild battles on the test map, as the player sees them, and saves PNGs (needs a display):
## godot --fixed-fps 60 --path . --resolution 1280x720 -s res://tests/ui/scene_lib/capture_wild_battle.gd -- <output folder>
## `wild_start.png` (the battle screen over the field, the wild Pokémon appearing),
## `wild_command.png` (the command menu), `wild_ball.png` (a Ball on its way and shaking),
## `wild_caught.png` ("Gotcha!"), `wild_exp.png` (the experience message), `wild_level.png` (the
## level up), `wild_return.png` (back on the map, the caught Pokémon following).

const MAP: String = "res://tests/fixtures/pokebw2_maps/maps/test_map.tscn"

var out: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var scratch: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/wildbattle")
	out = args[0] if not args.is_empty() else scratch.path_join("shots")
	DirAccess.make_dir_recursive_absolute(out)
	TLocale.user_path = scratch.path_join("capture_locale.cfg")
	TSettings.user_path = scratch.path_join("capture_settings.cfg")
	TSave.directory = scratch.path_join("capture_saves")
	DirAccess.remove_absolute(TSettings.user_path)
	TLocale.set_locale("en")
	TGameBoot.ensure()
	TInputBindings.shared()
	TSave.new_game()
	TSave.state().player_name = "Hilda"
	var party: TParty = TParty.current()
	party.clear()
	var snivy: TPokemon = TPokemon.create("Snivy", 5)
	party.add(snivy)
	TBag.current().add(&"masterball", 3)
	TBag.current().add(&"potion", 3)
	change_scene_to_file(MAP)
	await _frames(40)
	var map: TesseraMap = current_scene as TesseraMap
	var player: TesseraPlayer = map.get_players()[0]
	var patrat: TPokemon = TPokemon.create("Patrat", 4)
	var battle: TBw2WildBattle = TBw2WildBattle.start(map, player, [patrat] as Array[TPokemon], {"terrain": TBw2WildBattle.TERRAIN_GRASS})
	battle.interactive = false
	await _until(func() -> bool: return battle.scene != null and battle.screen.fade.color.a < 0.5)
	await _until(func() -> bool: return _said(battle, "A wild Patrat appeared!"))
	await _shot("wild_start")
	await _until(func() -> bool: return battle.scene.command_menu.visible)
	await _frames(20)
	await _shot("wild_command")
	battle.scene.command_menu.bag_button.pressed.emit()
	await _until(func() -> bool: return TGameScreens.is_open(&"bag"))
	await _frames(10)
	TGameScreens.top().close(&"masterball")
	await _until(func() -> bool: return battle.scene.presenter.effects._ball != null)
	await _frames(40)
	await _shot("wild_ball")
	await _until(func() -> bool: return _said(battle, "Gotcha! Patrat was caught!"))
	await _frames(10)
	await _shot("wild_caught")
	await _until(func() -> bool: return not TBw2WildBattle.is_running(), 1200)
	var foe: TPokemon = TPokemon.create("Patrat", 30)
	foe.hp = 1
	foe.status = "slp"
	battle = TBw2WildBattle.start(map, player, [foe] as Array[TPokemon], {"terrain": TBw2WildBattle.TERRAIN_GRASS})
	battle.interactive = false
	await _until(func() -> bool: return battle.scene != null and battle.scene.request != null and battle.scene.command_menu.visible, 6000)
	battle.scene.command_menu.fight_button.pressed.emit()
	await _frames(10)
	battle.scene.move_menu.move_chosen.emit(_attack(snivy) - 1, "")
	await _until(func() -> bool: return _said_start(battle, "Snivy gained"), 1200)
	await _frames(10)
	await _shot("wild_exp")
	await _frames(45)
	await _shot("wild_exp_bar")
	await _until(func() -> bool: return _said_start(battle, "Snivy grew to Lv."), 1200)
	await _frames(10)
	await _shot("wild_level")
	await _until(func() -> bool: return not TBw2WildBattle.is_running(), 2400)
	await _frames(60)
	await _shot("wild_return")
	var joey: Array[TPokemon] = [TPokemon.create("Patrat", 3), TPokemon.create("Lillipup", 4)]
	joey[0].hp = 1
	joey[1].hp = 1
	battle = TBw2WildBattle.start(map, player, joey, {"terrain": TBw2WildBattle.TERRAIN_GRASS, "trainer": true,
		"trainer_name": "Joey", "defeat_text": "You're strong!", "money_base": 4, "can_run": false})
	battle.interactive = false
	await _until(func() -> bool: return battle.scene != null and battle.scene.request != null and battle.scene.command_menu.visible, 6000)
	await _shot("trainer_start")
	for turn: int in 4:
		if not TBw2WildBattle.is_running():
			break
		await _until(func() -> bool: return not TBw2WildBattle.is_running() or (battle.scene.request != null and battle.scene.command_menu.visible), 3000)
		if not TBw2WildBattle.is_running() or _said_start(battle, "You defeated"):
			break
		battle.scene.command_menu.fight_button.pressed.emit()
		await _frames(10)
		battle.scene.move_menu.move_chosen.emit(_attack(snivy) - 1, "")
		await _until(func() -> bool: return _said_start(battle, "You defeated") or not battle.scene.command_menu.visible, 600)
		await _until(func() -> bool: return _said_start(battle, "You defeated") or battle.scene.command_menu.visible, 2400)
	await _until(func() -> bool: return _said_start(battle, "Hilda got") or _said_start(battle, "Player got") or not TBw2WildBattle.is_running(), 2400)
	await _frames(10)
	await _shot("trainer_prize")
	quit()


func _attack(pokemon: TPokemon) -> int:
	for i: int in pokemon.moves.size():
		var move: BattleMove = BattleDex.get_move(pokemon.moves[i])
		if move != null and move.category != "Status":
			return i + 1
	return 1


func _said(battle: TBw2WildBattle, text: String) -> bool:
	if battle.scene == null:
		return false
	for message: String in battle.scene.presenter.messages:
		if message.replace("\n", " ") == text:
			return true
	return false


func _said_start(battle: TBw2WildBattle, text: String) -> bool:
	if battle.scene == null:
		return false
	for message: String in battle.scene.presenter.messages:
		if message.begins_with(text):
			return true
	return false


func _until(done: Callable, limit: int = 600) -> void:
	for i: int in limit:
		if done.call():
			return
		await process_frame


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _shot(shot_name: String) -> void:
	await _frames(3)
	RenderingServer.force_draw()
	root.get_texture().get_image().save_png(out.path_join(shot_name + ".png"))
	print("shot ", shot_name)
