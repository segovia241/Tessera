extends TTest
## A two-turn move that skips its wait (Solar Beam in the sun) on the real simulator, through the
## battle scene: Showdown writes its charge (`-prepare`) and then the strike (`-anim`), and both play
## their animation, as B2W2 plays the charge and the hit in the same turn.

const EVS: String = "||85,85,85,85,85,85||||"
const SUNNY: String = "Groudon||leftovers|drought|solarbeam" + EVS + "100|"
const TARGET: String = "Blissey||leftovers|naturalcure|softboiled" + EVS + "100|"


func run() -> void:
	var packed: PackedScene = load("res://addons/tessera_pokebw2/battle/scene/battle_scene.tscn") as PackedScene
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(640, 360)
	root.add_child(viewport)
	var scene: TBattleScene = packed.instantiate() as TBattleScene
	viewport.add_child(scene)
	scene.presenter.speed = 8.0
	var session: TBattleSession = TBattleSession.new(TBattleSetup.vs_ai(SUNNY, TARGET, TBattleBackend.SINGLES, "Nate", "Rival"))
	var client: TBattleLocalClient = session.client("p1")
	scene.bind(client)
	var driver: TSceneDriver = TSceneDriver.new(self, scene)
	var animated: Array[String] = []
	scene.presenter.animation_started.connect(func(id: String) -> void: animated.append(id))
	session.start()
	var choices: int = 0
	var limit: int = Time.get_ticks_msec() + 60000
	while choices < 2 and not scene.ended and Time.get_ticks_msec() < limit:
		await process_frame
		if scene.is_choosing() and not scene.presenter.is_busy():
			if client.last_request != null and client.last_request.kind == TBattleRequest.Kind.TEAM_PREVIEW:
				driver.perform("default")
				continue
			choices += 1
			if choices < 2:
				driver.perform("move 1")
	check(_has(scene.presenter.messages, "took in sunlight"), "Solar Beam in the sun: the charge line (%s)" % " | ".join(scene.presenter.messages))
	check_eq(animated.count("solarbeam"), 2, "Solar Beam in the sun plays its charge and its strike in the same turn (%s)" % ", ".join(animated))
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
