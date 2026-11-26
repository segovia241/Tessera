extends SceneTree
## Opens the party menu, every page of the summary and the save preview through the game's screen
## host and saves one PNG of each (needs a display):
## godot --path . --resolution 1280x720 -s res://tests/pokebw2/party/scene_lib/capture_party_screens.gd -- <output folder> [es]

var out_dir: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	out_dir = args[0] if not args.is_empty() else OS.get_environment("HOME").path_join(".cache/tessera_tests/party/shots")
	DirAccess.make_dir_recursive_absolute(out_dir)
	TLocale.user_path = OS.get_environment("HOME").path_join(".cache/tessera_tests/locale/tessera_locale.cfg")
	TLocale.set_locale("es" if args.has("es") else "en")
	TGameBoot.ensure()
	var party: TParty = TParty.current()
	party.clear()
	for pokemon: TPokemon in TPartySamples.members():
		party.add(pokemon)
	var list: TPartyScreen = TGameScreens.open(self, &"party") as TPartyScreen
	await _shot("party_list")
	list._action(&"move_right")
	await _shot("party_selected")
	list._action(&"interact")
	await _shot("party_menu")
	list.menu.choose(1)
	list._action(&"move_down")
	await _shot("party_switch")
	list._action(&"cancel")
	list._action(&"move_down")
	list._action(&"move_left")
	await _shot("party_fainted")
	TGameScreens.close_all()
	await _frames(2)
	var chooser: TPartyScreen = TGameScreens.open(self, &"party", {"mode": "choose", "filter": func(pokemon: TPokemon, _index: int) -> bool: return pokemon.is_able()}) as TPartyScreen
	chooser._action(&"move_down")
	chooser._action(&"interact")
	await _shot("party_choose_refused")
	TGameScreens.close_all()
	await _frames(2)
	var summary: TSummaryScreen = TGameScreens.open(self, &"summary", {"party": party, "index": 0}) as TSummaryScreen
	await _shot("summary_info")
	summary._action(&"interact")
	await _shot("summary_info_markings")
	summary._action(&"cancel")
	summary._action(&"move_right")
	await _shot("summary_stats")
	summary._action(&"menu")
	await _shot("summary_stats_ivs")
	summary._action(&"menu")
	await _shot("summary_stats_evs")
	summary._action(&"menu")
	summary._action(&"move_right")
	await _shot("summary_moves")
	summary._action(&"interact")
	summary._action(&"move_down")
	summary._action(&"menu")
	summary._action(&"move_down")
	await _shot("summary_moves_reorder")
	summary._action(&"cancel")
	summary._action(&"cancel")
	summary._action(&"move_right")
	await _shot("summary_origin")
	summary._action(&"move_down")
	await _shot("summary_origin_pikachu")
	summary._action(&"move_right")
	await _shot("summary_info_pikachu")
	summary._action(&"move_right")
	await _shot("summary_stats_pikachu")
	summary._action(&"move_down")
	summary._action(&"move_left")
	await _shot("summary_info_garchomp")
	summary._action(&"move_down")
	summary._action(&"move_left")
	await _shot("summary_origin_eevee")
	summary._action(&"move_down")
	summary._action(&"move_right")
	await _shot("summary_info_lucario")
	summary._action(&"move_down")
	await _shot("summary_info_kyogre")
	TGameScreens.close_all()
	await _frames(2)
	var host: TesseraScreenHost = TesseraScreenHost.new()
	root.add_child(host)
	var back: ColorRect = ColorRect.new()
	back.color = Color(0.1, 0.12, 0.18)
	back.size = Vector2(640, 360)
	host.viewport.add_child(back)
	var info: Dictionary = {"saved_at": 0, "sections": {TPartySection.ID: TPartySection.shared().summary()}}
	for node: Node in TSavePreviews.build(info):
		host.viewport.add_child(node)
		if node is Control:
			(node as Control).position = Vector2(20, 40)
	await _shot("save_preview")
	quit()


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _shot(name: String) -> void:
	await _frames(12)
	root.get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
