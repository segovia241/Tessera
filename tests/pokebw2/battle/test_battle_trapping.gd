extends TTest
## Moves that trap for some turns (Fire Spin) on the real simulator, through the battle scene: B2W2's
## line when the Pokémon gets trapped, its hurt line and effect (071) each turn and its freed line,
## the move's own animation, and the command
## menu keeping Pokémon and Run enabled while trapped (B2W2 says why instead).

const EVS: String = "||85,85,85,85,85,85||||"
const TRAPPER: String = "Charizard||leftovers|blaze|firespin" + EVS + "100|"
const TRAPPED: String = "Blissey||leftovers|naturalcure|softboiled" + EVS + "100|"
const BENCH: String = "Chansey||eviolite|naturalcure|softboiled" + EVS + "100|"


func run() -> void:
	var packed: PackedScene = load("res://addons/tessera_pokebw2/battle/scene/battle_scene.tscn") as PackedScene
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(640, 360)
	root.add_child(viewport)
	var scene: TBattleScene = packed.instantiate() as TBattleScene
	viewport.add_child(scene)
	scene.presenter.speed = 8.0
	var session: TBattleSession = TBattleSession.new(TBattleSetup.vs_ai(TRAPPED + "]" + BENCH, TRAPPER, TBattleBackend.SINGLES, "Nate", "Rival"))
	var client: TBattleLocalClient = session.client("p1")
	scene.bind(client)
	var driver: TSceneDriver = TSceneDriver.new(self, scene)
	var effects_seen: Array[StringName] = []
	scene.presenter.effects.effect_started.connect(func(id: StringName, _slot: TBattleSlot) -> void: effects_seen.append(id))
	var animated: Array[String] = []
	scene.presenter.animation_started.connect(func(id: String) -> void: animated.append(id))
	session.start()
	var trapped_seen: bool = false
	var party_enabled: bool = true
	var run_enabled: bool = true
	var choices: int = 0
	var limit: int = Time.get_ticks_msec() + 90000
	while choices < 8 and not scene.ended and Time.get_ticks_msec() < limit:
		await process_frame
		if scene.is_choosing() and not scene.presenter.is_busy():
			if client.last_request != null and client.last_request.kind == TBattleRequest.Kind.TEAM_PREVIEW:
				driver.perform("default")
				continue
			if client.last_request != null and not client.last_request.active.is_empty() and client.last_request.active[0].trapped:
				trapped_seen = true
				party_enabled = party_enabled and not scene.command_menu.party_button.disabled
				run_enabled = run_enabled and not scene.command_menu.run_button.disabled
			choices += 1
			driver.perform("move 1")
	var messages: PackedStringArray = scene.presenter.messages
	check(trapped_seen, "the player's Pokémon gets trapped by Fire Spin")
	check(party_enabled and run_enabled, "trapped: Pokémon and Run stay enabled in the command menu")
	check(_has(messages, "fiery vortex"), "Fire Spin's trap line (%s)" % " | ".join(messages))
	check(_has(messages, "is hurt by Fire Spin"), "the hurt line each turn")
	check(_has(messages, "was freed from Fire Spin"), "the freed line when it ends")
	check(animated.has("firespin"), "Fire Spin plays its B2W2 animation (%s)" % ", ".join(animated))
	check(effects_seen.count(&"trap_firespin") >= 2, "each turn it holds, B2W2's Fire Spin effect (071) plays (%d times)" % effects_seen.count(&"trap_firespin"))
	if not scene.ended:
		session.forfeit("p1")
		var wait_until: int = Time.get_ticks_msec() + 20000
		while not scene.ended and Time.get_ticks_msec() < wait_until:
			await process_frame
	session.close()
	viewport.queue_free()
	for i: int in 10:
		await process_frame
	check_eq(TShowdownEngine.open_battles(), 0, "no battle is left open")


func _has(messages: PackedStringArray, part: String) -> bool:
	for message: String in messages:
		if message.replace("\n", " ").contains(part):
			return true
	return false
