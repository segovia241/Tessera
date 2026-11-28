extends TTest
## The Pokémon module's game flags (`TBw2Flags`): the eight badges and `FLAG_CAN_SURF` in their
## sections, `GetBadgeCount`, the Surf gate, and the example of `docs/user/FLAGS.md` on Route 104:
## with the Surf flag turned off by the project setting, a gym leader's script says a line, gives
## the first badge and sets the Surf flag, and only then is Surf offered on the water.

const ROUTE_104: String = "res://tests/fixtures/pokebw2_maps/maps/route_104.tscn"
const SHORE: Vector2i = Vector2i(20, 8)
const WATER: Vector2i = Vector2i(20, 9)
const SURF_SETTING: String = "tessera/flags/FLAG_CAN_SURF"
const LEADER_SCRIPT: String = """
script Cheren_Talk {
	msgbox("You've earned this. Take the Basic Badge!")
	setflag(FLAG_BADGE01_GET)
	setflag(FLAG_CAN_SURF)
	specialvar(VAR_TEST_BADGES, GetBadgeCount)
}
"""


func run() -> void:
	time_limit = 90.0
	TGameBoot.ensure()
	TSave.new_game()
	TLocale.load_once()
	TranslationServer.set_locale("en")
	_test_definitions()
	_test_badge_count()
	_test_surf_gate()
	await _test_leader_on_route()
	ProjectSettings.set_setting(SURF_SETTING, null)
	TSave.new_game()


func _frames(n: int) -> void:
	for i: int in n:
		await physics_frame


func _test_definitions() -> void:
	var badges: Array[TGameFlags.Definition] = TGameFlags.in_section(TBw2Flags.SECTION_BADGES)
	check_eq(badges.size(), 8, "definitions: eight badges")
	var names: PackedStringArray = PackedStringArray()
	for badge: TGameFlags.Definition in badges:
		names.append(String(badge.name))
	check_eq(names[0], "FLAG_BADGE01_GET", "definitions: pokeemerald's names, first")
	check_eq(names[7], "FLAG_BADGE08_GET", "definitions: last")
	check(badges[0].owner == TBw2Flags.OWNER and badges[0].label() == "Basic Badge" and badges[7].label() == "Wave Badge", "definitions: owned by the module, with the Unova badge names")
	check(not TGameFlags.flag(&"FLAG_BADGE01_GET"), "definitions: badges are off by default")
	var surf: TGameFlags.Definition = TGameFlags.definition(TBw2Flags.CAN_SURF)
	check(surf != null and surf.section == TBw2Flags.SECTION_FIELD and bool(surf.default_value()), "definitions: FLAG_CAN_SURF is on by default, in the Field section")
	var order: PackedStringArray = TGameFlags.sections()
	check(order.find(TGameFlags.SECTION_PLAYER) < order.find(TBw2Flags.SECTION_BADGES) and order.find(TBw2Flags.SECTION_BADGES) < order.find(TBw2Flags.SECTION_FIELD), "definitions: Player, Badges, Field (%s)" % ", ".join(order))
	var top: Array[TDebugMenu.Entry] = TDebugMenu.entry(TDebugFlags.ENTRY).children()
	var badge_row: TDebugMenu.Entry = null
	for entry: TDebugMenu.Entry in top:
		if entry.text() == "Badges":
			badge_row = entry
	check(badge_row != null and badge_row.status_text() == "0/8", "debug: the Badges section shows how many are on")


func _test_badge_count() -> void:
	TSave.new_game()
	check_eq(TBw2Flags.badge_count(), 0, "badges: none at first")
	TSave.state().set_flag(TBw2Flags.badge_flag(3))
	TSave.state().set_flag(TBw2Flags.badge_flag(8))
	check(TBw2Flags.has_badge(3) and not TBw2Flags.has_badge(1), "badges: has_badge reads the flags")
	check_eq(TBw2Flags.badge_count(), 2, "badges: counted")
	check(not TScript.special("GetBadgeCount").is_null() and TScript.special("GetBadgeCount").call(null) == 2, "badges: GetBadgeCount is no longer a stub")
	TSave.new_game()


func _surfer() -> TPokemon:
	var pokemon: TPokemon = TPokemon.create("Oshawott", 30)
	pokemon.learn_move("surf", 0)
	return pokemon


func _test_surf_gate() -> void:
	var party: TParty = TParty.new()
	party.add(_surfer())
	check(TBw2Surf.allowed(party), "surf: allowed by default, as in B2W2")
	TSave.state().set_flag(TBw2Flags.CAN_SURF, false)
	check(not TBw2Surf.allowed(party), "surf: clearing FLAG_CAN_SURF forbids it")
	TGameFlags.reset(TBw2Flags.CAN_SURF)
	check(TBw2Surf.allowed(party), "surf: reset to the default allows it again")
	ProjectSettings.set_setting(SURF_SETTING, false)
	check(not TBw2Surf.allowed(party), "surf: a project can start with Surf off")
	TSave.state().set_flag(TBw2Flags.CAN_SURF)
	check(TBw2Surf.allowed(party), "surf: and turn it on from a script")
	TBw2Surf.required_flag = "FLAG_BADGE05_GET"
	check(not TBw2Surf.allowed(party), "surf: required_flag still adds a condition")
	TBw2Surf.required_flag = ""
	ProjectSettings.set_setting(SURF_SETTING, null)
	TSave.new_game()


func _asked(player: TesseraPlayer) -> bool:
	TSurf.on_interact(player)
	for i: int in 10:
		await physics_frame
	var box: TMessageScreen = TMessage.box()
	var asked: bool = box != null
	if box != null:
		for i: int in 200:
			box = TMessage.box()
			if box == null:
				break
			if box.is_choosing() and box.text.is_finished():
				box._action(&"cancel")
			elif box.text.is_finished() or box.text.is_prompting():
				box.press()
			await physics_frame
	await _frames(10)
	return asked


func _test_leader_on_route() -> void:
	ProjectSettings.set_setting(SURF_SETTING, false)
	TSave.new_game()
	change_scene_to_file(ROUTE_104)
	await _frames(10)
	var map: TesseraMap = current_scene as TesseraMap
	check(map != null, "route: Route 104 loads")
	if map == null:
		return
	await _frames(30)
	TGameScreens.close_all()
	var player: TesseraPlayer = map.get_players()[0]
	map.world.place_actor(player.actor, SHORE, TDir.DOWN)
	TParty.current().clear()
	TParty.current().add(_surfer())
	check(TSurf.faces_water(map.world, player.actor), "route: the player faces the water with a Pokémon that knows Surf")
	check(not await _asked(player), "route: before the badge Surf is not offered (FLAG_CAN_SURF off by the project setting)")
	check(not player.actor.swimming, "route: still on land")
	var program: TPksProgram = TPksProgram.from_source(LEADER_SCRIPT, "res://tests/leader.pks")
	check(program.error.is_empty(), "script: the leader's script compiles (%s)" % program.error)
	var runner: TesseraMapScripts = TesseraMapScripts.of(map, true)
	await _frames(3)
	var context: TScriptContext = runner.run_program(program, "Cheren_Talk")
	var lines: int = 0
	for i: int in 400:
		if context.done:
			break
		var box: TMessageScreen = TMessage.box()
		if box != null and (box.text.is_finished() or box.text.is_prompting()):
			lines += 1
			box.press()
		await physics_frame
	check(context.done and context.error.is_empty(), "script: the leader's script ends (%s)" % context.error)
	check(lines >= 1, "script: the leader says a line")
	check(TGameFlags.flag(&"FLAG_BADGE01_GET") and TBw2Flags.has_badge(1), "script: the player has the Basic Badge")
	check(TBw2Flags.can_surf(), "script: Surf is allowed now")
	check_eq(TScript.get_var("VAR_TEST_BADGES"), 1, "script: GetBadgeCount counts it")
	await _frames(10)
	TGameScreens.close_all()
	map.world.place_actor(player.actor, SHORE, TDir.DOWN)
	check(await _asked(player), "route: after the badge Surf is offered on the same water")
	TParty.current().clear()
	ProjectSettings.set_setting(SURF_SETTING, null)
