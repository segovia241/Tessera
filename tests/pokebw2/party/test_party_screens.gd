extends TTest

var party: TParty = null


func run() -> void:
	TGameBoot.reset()
	TGameBoot.ensure()
	_test_boot()
	await _test_picture()
	await _test_party_pad()
	await _test_party_click()
	await _test_party_items()
	await _test_party_choose()
	await _test_summary_pad()
	await _test_summary_click()
	await _test_save_preview()
	await _test_party_panel()
	await _test_one_column()
	TGameScreens.close_all()
	await _frames(2)


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _press(screen: TGameScreen, button: int) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = TPad.action(button)
	event.pressed = true
	screen._unhandled_input(event)


func _ui_sound() -> AudioStream:
	var player: AudioStreamPlayer = root.get_node_or_null(^"TesseraUiSounds") as AudioStreamPlayer
	return player.stream if player != null else null


func _click(control: Control) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	control._gui_input(event)


func _fresh_party() -> TParty:
	party = TPartySamples.party()
	return party


func _test_boot() -> void:
	check(TGameScreens.has(&"party") and TGameScreens.has(&"summary"), "boot: the party and summary screens are registered")
	var entry: TStartMenu.Entry = TStartMenu.entry(&"party")
	check(entry != null and entry.screen_id == &"party" and entry.order == 20, "boot: the start menu entry opens the party at order 20")
	check(entry != null and tr(entry.title_key) == "Pokémon", "boot: the entry title is translated")
	check(TSavePreviews.ids().has(&"pokebw2.party"), "boot: the save preview is registered")
	check(TSave.get_section(&"pokebw2.party") != null, "boot: the save section is registered")
	check(TGameInput.buttons(&"page_previous") == PackedInt32Array([TPad.L]) and TGameInput.buttons(&"page_next") == PackedInt32Array([TPad.R]), "boot: L and R change pages")
	for path: String in [TGameScreens.scene_path(&"party"), TGameScreens.scene_path(&"summary"), TSavePreviews.scene_path(&"pokebw2.party")]:
		check(ResourceLoader.exists(path), "boot: %s exists" % path)


func _test_picture() -> void:
	var scene: PackedScene = load("res://addons/tessera_pokebw2/party/ui/pokemon_picture.tscn") as PackedScene
	var picture: TPokemonPicture = scene.instantiate() as TPokemonPicture
	root.add_child(picture)
	picture.show_species("Pikachu", false, false)
	check(picture.icon_rect.visible and not picture.sprite.visible, "picture: the icon kind shows the icon")
	check_eq(picture.frame_count(), 2, "picture: an icon has two frames")
	var first: Texture2D = picture.icon_rect.texture
	picture.icon_frame_ticks = 3
	await _physics(4)
	check(picture.icon_rect.texture != first, "picture: the icon frames alternate")
	picture.kind = TPokemonPicture.Kind.FRONT
	picture.show_species("Pikachu", true, true)
	check(picture.sprite.visible and not picture.icon_rect.visible, "picture: the front kind shows the battle sprite")
	check(picture.sprite.sheet != null and picture.sprite.sheet.animated, "picture: with its animated sheet")
	check(picture.sprite.texture.resource_path.ends_with("front_female_shiny.png"), "picture: shiny and female pick their sheet (%s)" % picture.sprite.texture.resource_path)
	picture.kind = TPokemonPicture.Kind.ICON
	picture.show_species("Sylveon")
	check(picture.icon_rect.texture != null and picture.frame_count() == 2 and (picture.icon_rect.texture as AtlasTexture).atlas.resource_path == TBattleSpriteProvider.PLACEHOLDER_ICON, "picture: a species without an icon shows the Poké Ball placeholder icon, never its battle sprite")
	var provider: TBattleSpriteProvider = picture.provider
	var sheet_shape: ImageTexture = ImageTexture.create_from_image(Image.create_empty(64, 32, false, Image.FORMAT_RGBA8))
	var still_shape: ImageTexture = ImageTexture.create_from_image(Image.create_empty(72, 56, false, Image.FORMAT_RGBA8))
	check(provider.icon_frame_count(sheet_shape) == 2 and provider.icon_frame_count(still_shape) == 1, "picture: an icon file twice as wide as tall holds two frames, another shape is a still icon")
	var still_provider: StillIcons = StillIcons.new()
	still_provider.icon_frames = 1
	check_eq(still_provider.icon_frame_count(sheet_shape), 1, "picture: icon_frames 1 makes every icon file a still icon")
	still_provider.still_icon = still_shape
	picture.provider = still_provider
	picture.show_species("Charizard")
	check(picture.frame_count() == 1 and not picture.is_physics_processing(), "picture: a still icon has one frame and does not alternate")
	check(picture.icon_rect.size == Vector2(72, 56) and picture.icon_rect.position == Vector2(-20, -24), "picture: an icon larger than the picture stands on the middle of its bottom edge (%s at %s)" % [picture.icon_rect.size, picture.icon_rect.position])
	picture.provider = provider
	picture.show_species("Pikachu")
	check(picture.icon_rect.size == Vector2(32, 32) and picture.icon_rect.position == Vector2.ZERO, "picture: a B2W2 icon after it is back in its place")
	picture.clear()
	check(picture.icon_rect.texture == null, "picture: clear")
	picture.queue_free()
	await _frames(1)


func _physics(count: int) -> void:
	for i: int in count:
		await physics_frame


func _test_party_pad() -> void:
	_fresh_party()
	var screen: TPartyScreen = TGameScreens.open(self, &"party", {"party": party}) as TPartyScreen
	check(screen != null and screen.is_top(), "party: the screen opens")
	check_eq(screen.plates.size(), 6, "party: six plates")
	var first: TPartyPlate = screen.plates[0]
	check_eq(first.name_label.text, "Charizard", "party: the plate shows the name")
	check_eq(first.level_label.text, "Lv.36", "party: the level")
	check_eq(first.hp_label.text, "%d / %d" % [party.at(0).hp, party.at(0).max_hp()], "party: the HP numbers")
	check_eq(first.gender_label.text, "♂", "party: the gender")
	check(first.item_mark.visible, "party: the held item mark")
	check(is_equal_approx(first.hp_fill_top.size.x, 48.0), "party: a full HP bar")
	check(first.leader and first.background.texture == first.leader_skin.selected, "party: the first plate is the leader's, selected")
	var second: TPartyPlate = screen.plates[1]
	check_eq(second.name_label.text, "Sparky", "party: nicknames")
	check(second.status_icon.visible and second.level_label.text.is_empty(), "party: a status icon replaces the level")
	check(not second.item_mark.visible, "party: no item mark without an item")
	check(second.hp_fill_top.size.x < 8.0 and second.hp_color() == "red", "party: a low HP bar is short and red")
	check(screen.plates[2].background.texture == screen.plates[2].skin.fainted, "party: a fainted Pokémon has the fainted plate")
	check_eq(screen.plates[2].status_key(), "fnt", "party: and the fainted icon")
	check(screen.message_label.text == "Choose a Pokémon.", "party: the prompt (%s)" % screen.message_label.text)
	screen.move_sound = AudioStreamWAV.new()
	screen.choose_sound = AudioStreamWAV.new()
	screen.cancel_sound = AudioStreamWAV.new()
	screen.switch_sound = AudioStreamWAV.new()
	screen.plates[3].mouse_entered.emit()
	check_eq(screen.cursor, 0, "party: as in B2W2 the pointer over a plate does not move the cursor")
	screen.hover_moves_cursor = true
	screen.plates[3].mouse_entered.emit()
	check(screen.cursor == 3 and screen.plates[3].state == TPartyPlate.State.SELECTED, "party: hover_moves_cursor moves it to the plate under the pointer")
	screen.hover_moves_cursor = false
	screen.cursor = 0
	screen.refresh()
	_press(screen, TPad.DPAD_RIGHT)
	check_eq(screen.cursor, 1, "party pad: right moves to the other column")
	await _frames(1)
	check(_ui_sound() == screen.move_sound, "party sounds: moving the cursor")
	check(second.background.texture == second.skin.selected and first.background.texture == first.leader_skin.normal, "party pad: the selected plate changes")
	_press(screen, TPad.DPAD_DOWN)
	check_eq(screen.cursor, 3, "party pad: down moves a row")
	_press(screen, TPad.DPAD_UP)
	_press(screen, TPad.DPAD_UP)
	check_eq(screen.cursor, 5, "party pad: up wraps around")
	_press(screen, TPad.DPAD_LEFT)
	check_eq(screen.cursor, 4, "party pad: left")
	_press(screen, TPad.A)
	check(screen.state == TPartyScreen.State.MENU and screen.menu.is_open(), "party pad: interact opens the menu")
	check_eq(screen.menu.entry_ids(), [&"summary", &"switch", &"item", &"cancel"] as Array[StringName], "party pad: the menu entries")
	check(screen.dim.visible and screen.message_label.text == "Do what with Lucario?", "party pad: the menu message")
	check(_ui_sound() == screen.choose_sound, "party sounds: choosing a Pokémon")
	_press(screen, TPad.B)
	check(screen.state == TPartyScreen.State.CHOOSING and not screen.menu.is_open(), "party pad: cancel closes the menu")
	check(_ui_sound() == screen.cancel_sound, "party sounds: cancelling the menu")
	_press(screen, TPad.A)
	_press(screen, TPad.DPAD_DOWN)
	check_eq(screen.menu.cursor, 1, "party pad: down moves in the menu")
	check(_ui_sound() == screen.move_sound, "party sounds: moving in the menu")
	_press(screen, TPad.A)
	check(screen.state == TPartyScreen.State.SWITCH_TARGET and screen.marked == 4, "party pad: Switch marks the Pokémon")
	check(_ui_sound() == screen.choose_sound, "party sounds: choosing a menu entry")
	check(screen.plates[4].background.texture == screen.plates[4].skin.marked_selected, "party pad: the marked plate")
	_press(screen, TPad.A)
	check(screen.state == TPartyScreen.State.CHOOSING and screen.marked == -1, "party pad: choosing the same one cancels the switch")
	_press(screen, TPad.A)
	_press(screen, TPad.DPAD_DOWN)
	_press(screen, TPad.A)
	_press(screen, TPad.DPAD_UP)
	_press(screen, TPad.DPAD_UP)
	check_eq(screen.cursor, 0, "party pad: the cursor moves while choosing the target")
	var switched: Array[Vector2i] = []
	screen.switched.connect(func(a: int, b: int) -> void: switched.append(Vector2i(a, b)))
	var lucario: TPokemon = party.at(4)
	var charizard: TPokemon = party.at(0)
	screen.switch_steps = 3
	_press(screen, TPad.A)
	check_eq(screen.state, TPartyScreen.State.SWITCHING, "party pad: the plates slide")
	check(_ui_sound() == screen.switch_sound, "party sounds: two Pokémon switching places")
	_press(screen, TPad.B)
	check_eq(screen.state, TPartyScreen.State.SWITCHING, "party pad: input waits for the slide")
	await _physics(10)
	check_eq(screen.state, TPartyScreen.State.CHOOSING, "party pad: the switch ends")
	check(party.at(0) == lucario and party.at(4) == charizard, "party pad: the two changed places in the party")
	check_eq(switched, [Vector2i(0, 4)] as Array[Vector2i], "party pad: switched is emitted")
	check_eq(screen.plates[0].name_label.text, "Lucario", "party pad: the plates show the new order")
	check(screen.plates[0].position == Vector2.ZERO, "party pad: the plates are back in place")
	var results: Array[Variant] = []
	screen.closed.connect(func(value: Variant) -> void: results.append(value))
	_press(screen, TPad.B)
	check_eq(results, [null] as Array[Variant], "party pad: cancel closes the screen with no result")
	await _frames(2)
	var again: TPartyScreen = TGameScreens.open(self, &"party", {"party": party, "cursor": 2}) as TPartyScreen
	check_eq(again.cursor, 2, "party: the start cursor comes from args")
	_press(again, TPad.X)
	check(not TGameScreens.any_open(), "party pad: menu closes every screen")
	await _frames(2)
	var short: TParty = TParty.from_list([party.at(0), party.at(1), party.at(2)] as Array[TPokemon])
	var small: TPartyScreen = TGameScreens.open(self, &"party", {"party": short}) as TPartyScreen
	check(small.plates[4].pokemon == null and small.plates[4].background.texture == small.plates[4].skin.empty, "party: empty slots show the empty plate")
	_press(small, TPad.DPAD_DOWN)
	check_eq(small.cursor, 2, "party pad: the cursor skips empty slots")
	_press(small, TPad.DPAD_DOWN)
	check_eq(small.cursor, 0, "party pad: and wraps over them")
	TGameScreens.close_all()
	await _frames(2)


func _test_party_click() -> void:
	_fresh_party()
	var screen: TPartyScreen = TGameScreens.open(self, &"party", {"party": party}) as TPartyScreen
	_click(screen.plates[3])
	check(screen.cursor == 3 and screen.menu.is_open(), "party click: a plate opens its menu")
	_click(screen.plates[1])
	check_eq(screen.cursor, 3, "party click: plates wait while the menu is open")
	screen.menu.buttons[1].pressed.emit()
	check(screen.state == TPartyScreen.State.SWITCH_TARGET and screen.marked == 3, "party click: a menu entry is chosen by click")
	screen.switch_steps = 2
	var eevee: TPokemon = party.at(3)
	_click(screen.plates[1])
	await _physics(8)
	check(party.at(1) == eevee and screen.state == TPartyScreen.State.CHOOSING, "party click: a click on another plate switches them")
	_click(screen.plates[0])
	screen.menu.buttons[0].pressed.emit()
	var summary: TSummaryScreen = TGameScreens.top() as TSummaryScreen
	check(summary != null and summary.index == 0, "party click: Summary opens the summary of that Pokémon")
	check(not screen.visible, "party click: the summary covers the party")
	summary.change_pokemon(1)
	summary.back_button.pressed.emit()
	await _frames(2)
	check(TGameScreens.top() == screen and screen.cursor == 1, "party click: back from the summary the cursor is on the Pokémon last seen")
	_click(screen.plates[1])
	screen.menu.buttons[screen.menu.buttons.size() - 1].pressed.emit()
	check(screen.state == TPartyScreen.State.CHOOSING, "party click: Cancel closes the menu")
	var results: Array[Variant] = []
	screen.closed.connect(func(value: Variant) -> void: results.append(value))
	screen.back_button.pressed.emit()
	check_eq(results.size(), 1, "party click: the cancel button closes the screen")
	await _frames(2)


func _test_party_items() -> void:
	_fresh_party()
	TPartyItems.store = Callable()
	var extra: Array[int] = []
	var add_entries: Callable = func(_index: int, entries: Array[Dictionary]) -> void:
		entries.append({"id": &"fly", "text": "FLY", "action": func(index: int) -> void: extra.append(index)})
	var screen: TPartyScreen = TGameScreens.open(self, &"party", {"party": party, "menu_entries": add_entries}) as TPartyScreen
	_press(screen, TPad.A)
	check_eq(screen.menu.entry_ids(), [&"summary", &"switch", &"item", &"fly", &"cancel"] as Array[StringName], "party items: custom entries go before Cancel")
	screen.menu.choose(3)
	check_eq(extra, [0] as Array[int], "party items: a custom entry calls its action")
	_press(screen, TPad.A)
	screen.menu.choose(2)
	check(screen.state == TPartyScreen.State.ITEM_MENU, "party items: Item opens the item menu")
	check_eq(screen.menu.entry_ids(), [&"give", &"take", &"cancel"] as Array[StringName], "party items: Give, Take, Cancel")
	screen.menu.choose(1)
	check_eq(party.at(0).item, "charcoal", "party items: without a bag nothing is taken")
	check_eq(screen.message_label.text, "There is no Bag to use.", "party items: and the message says so")
	var stored: PackedStringArray = PackedStringArray()
	TPartyItems.store = func(item: String) -> bool:
		stored.append(item)
		return true
	var taken: Array[String] = []
	screen.item_taken.connect(func(_index: int, item: String) -> void: taken.append(item))
	_press(screen, TPad.A)
	screen.menu.choose(2)
	screen.menu.choose(1)
	check(party.at(0).item.is_empty() and stored == PackedStringArray(["charcoal"]), "party items: Take puts the item in the bag")
	check_eq(taken, ["charcoal"] as Array[String], "party items: item_taken is emitted")
	check(not screen.plates[0].item_mark.visible, "party items: the mark goes away")
	check_eq(screen.message_label.text, "Put the Charcoal in the Bag.", "party items: the message names the item")
	_press(screen, TPad.A)
	screen.menu.choose(2)
	screen.menu.choose(1)
	check_eq(screen.message_label.text, "Charizard isn't holding anything.", "party items: nothing to take")
	var bag_scene: String = TGameScreens.scene_path(TPartyItems.GIVE_SCREEN)
	TGameScreens.unregister(TPartyItems.GIVE_SCREEN)
	_press(screen, TPad.A)
	screen.menu.choose(2)
	screen.menu.choose(0)
	check_eq(screen.message_label.text, "There is no Bag to use.", "party items: Give needs the bag screen")
	if not bag_scene.is_empty():
		TGameScreens.register(TPartyItems.GIVE_SCREEN, bag_scene)
	var bag: TGameScreen = TGameScreen.new()
	bag.screen_id = TPartyItems.GIVE_SCREEN
	party.at(4).item = "lucarionite"
	screen._giving = 4
	var given: Array[String] = []
	screen.item_given.connect(func(_index: int, item: String, previous: String) -> void: given.append(item + "<" + previous))
	screen._resumed(bag, {"item": "Oran Berry"})
	check_eq(party.at(4).item, "oranberry", "party items: the bag's result becomes the held item")
	check(stored.has("lucarionite"), "party items: the item it held goes back to the bag")
	check_eq(given, ["oranberry<lucarionite"] as Array[String], "party items: item_given is emitted")
	check_eq(screen.message_label.text, "Lucario is now holding the Oran Berry.", "party items: the message")
	bag.free()
	TPartyItems.store = Callable()
	TGameScreens.close_all()
	await _frames(2)


func _test_party_choose() -> void:
	_fresh_party()
	var able: Callable = func(pokemon: TPokemon, _index: int) -> bool: return pokemon.is_able()
	var screen: TPartyScreen = TGameScreens.open(self, &"party", {"mode": "choose", "party": party, "filter": able}) as TPartyScreen
	var results: Array[Variant] = []
	screen.closed.connect(func(value: Variant) -> void: results.append(value))
	_press(screen, TPad.DPAD_DOWN)
	_press(screen, TPad.A)
	check(results.is_empty() and screen.is_top(), "choose: a Pokémon the filter refuses is not chosen")
	check_eq(screen.message_label.text, "Garchomp can't be chosen.", "choose: and the message says so")
	check(not screen.menu.is_open(), "choose: there is no menu in this mode")
	_press(screen, TPad.DPAD_RIGHT)
	_press(screen, TPad.A)
	check_eq(results, [3] as Array[Variant], "choose: the screen closes with the chosen index")
	await _frames(2)
	var why: Callable = func(_pokemon: TPokemon, index: int) -> String: return "PARTY_MSG_NO_ITEM" if index == 0 else ""
	var forced: TPartyScreen = TGameScreens.open(self, &"party", {"mode": "choose", "party": party, "validate": why, "can_cancel": false, "prompt": "PARTY_PROMPT_SWITCH"}) as TPartyScreen
	check_eq(forced.message_label.text, "Move to where?", "choose: the prompt comes from args")
	check(not forced.back_button.visible, "choose: no cancel button when it cannot be cancelled")
	_press(forced, TPad.B)
	check(forced.is_top(), "choose: cancel does not close it")
	_press(forced, TPad.A)
	check(forced.is_top() and forced.message_label.text == "Charizard isn't holding anything.", "choose: validate gives the reason")
	var got: Array[Variant] = []
	forced.closed.connect(func(value: Variant) -> void: got.append(value))
	_click(forced.plates[1])
	check_eq(got, [1] as Array[Variant], "choose: a click chooses too")
	await _frames(2)
	var plain: TPartyScreen = TGameScreens.open(self, &"party", {"mode": "choose", "party": party}) as TPartyScreen
	var cancelled: Array[Variant] = []
	plain.closed.connect(func(value: Variant) -> void: cancelled.append(value))
	plain.back_button.pressed.emit()
	check_eq(cancelled, [null] as Array[Variant], "choose: cancelling gives null")
	await _frames(2)


func _row(page: TSummaryPage, node_name: String) -> TSummaryRow:
	for part: Node in page.parts:
		if part.name == node_name:
			return part as TSummaryRow
	return null


func _test_summary_pad() -> void:
	_fresh_party()
	var screen: TSummaryScreen = TGameScreens.open(self, &"summary", {"party": party, "index": 1}) as TSummaryScreen
	check(screen != null and screen.is_top(), "summary: the screen opens")
	check_eq(screen.live_pages.size(), 4, "summary: four pages")
	check_eq(screen.page_tabs.size(), 4, "summary: one tab per page")
	check_eq(screen.title_label.text, "« STATUS »", "summary: the page name in the title bar")
	check_eq(screen.position_label.text, "2/6", "summary: which Pokémon")
	var header: TSummaryHeader = screen.parts[1] as TSummaryHeader
	check_eq(header.name_label.text, "Sparky", "summary: the name plate")
	check_eq(header.level_label.text, "Lv. 22", "summary: the level")
	check(header.shiny_icon.visible and header.cured_icon.visible, "summary: the shiny star and the cured Pokérus face")
	check_eq(header.status_shown, "par", "summary: the status icon")
	check(header.ball_icon.texture.resource_path.ends_with("ultraball.png"), "summary: its ball")
	var status: TSummaryPage = screen.current_page()
	check_eq(_row(status, "Dex").value_text, "025", "summary status: the dex number")
	check_eq(_row(status, "Name").value_text, "Pikachu", "summary status: the species")
	check_eq(_row(status, "Trainer").value_text, "Nate", "summary status: the original trainer")
	check_eq(_row(status, "Id").value_text, "31337", "summary status: the trainer id")
	check_eq(_row(status, "Experience").value_text, "10,648", "summary status: the experience")
	var types: TSummaryTypes = status.parts[2] as TSummaryTypes
	check_eq(types.shown_types(), PackedStringArray(["electric"]), "summary status: the type badges")
	var memo: Dictionary[String, String] = {}
	for part: Node in status.parts:
		var line: TSummaryMemoLine = part as TSummaryMemoLine
		if line != null and line.visible:
			memo[String(line.name)] = line.value_text
	check_eq(memo.get("Place", ""), "Route 19", "summary status: the memo says where it was met")
	check_eq(memo.get("Date", ""), "10/07/2012", "summary status: and when")
	check(memo.has("MetLevel") and memo.has("Nature") and memo.has("Characteristic"), "summary status: nature, met level and characteristic")
	check(not memo.has("EggDate") and not memo.has("EggPlace"), "summary status: no egg lines for a caught Pokémon")
	var item_box: TSummaryRow = screen.parts[2] as TSummaryRow
	check_eq(item_box.value_label.text, "None", "summary: no held item")
	_press(screen, TPad.DPAD_RIGHT)
	check_eq(screen.page_index, 1, "summary pad: right goes to the next page")
	check_eq(screen.title_label.text, "« STATS »", "summary pad: the title follows")
	var stats_page: TSummaryPageMoves = screen.current_page() as TSummaryPageMoves
	var hp: TSummaryStat = stats_page.parts[0] as TSummaryStat
	check_eq(hp.value_label.text, "5/%d" % party.at(1).max_hp(), "summary stats: HP with what is left")
	var speed: TSummaryStat = stats_page.parts[5] as TSummaryStat
	check_eq(speed.value, party.at(1).stat("spe"), "summary stats: a stat")
	check_eq(stats_page.slots.filter(func(slot: TSummaryMoveSlot) -> bool: return slot.visible).size(), 4, "summary stats: four move plates (the fifth only while forgetting)")
	check_eq(stats_page.slots[0].name_label.text, party.at(1).move_name(0), "summary stats: a move plate")
	_press(screen, TPad.R)
	check_eq(screen.page_index, 2, "summary pad: R goes to the next page")
	_press(screen, TPad.L)
	_press(screen, TPad.L)
	check_eq(screen.page_index, 0, "summary pad: L goes back")
	_press(screen, TPad.DPAD_LEFT)
	check_eq(screen.page_index, 3, "summary pad: pages wrap around")
	var training: TSummaryPageStats = screen.current_page() as TSummaryPageStats
	check_eq(training.view, TSummaryStat.View.IVS, "summary training: starts on the IVs")
	check_eq(training.stats[1].value_label.text, "0", "summary training: an IV")
	check_eq(training.stats[1].judge_label.text, "No good", "summary training: with the Judge's rating")
	_press(screen, TPad.X)
	check_eq(training.view, TSummaryStat.View.EVS, "summary pad: menu changes the view")
	check_eq(training.stats[3].value_label.text, "252", "summary training: an EV")
	check(is_equal_approx(training.hexagon.values["spa"], 252.0), "summary training: the chart follows")
	_press(screen, TPad.DPAD_DOWN)
	check_eq(screen.index, 2, "summary pad: down shows the next Pokémon")
	check_eq(header.name_label.text, "Garchomp", "summary pad: the name plate follows")
	check_eq(header.status_shown, "fnt", "summary: a fainted Pokémon shows it")
	_press(screen, TPad.DPAD_UP)
	_press(screen, TPad.DPAD_UP)
	check_eq(screen.index, 0, "summary pad: up goes back")
	party.at(5).egg = true
	_press(screen, TPad.DPAD_UP)
	check_eq(screen.index, 4, "summary pad: eggs are skipped")
	party.at(5).egg = false
	screen.go_to_pokemon(0)
	screen.change_page(1)
	var charizard: TPokemon = party.at(0)
	_press(screen, TPad.A)
	check(screen.inside, "summary pad: interact enters the move plates")
	_press(screen, TPad.DPAD_DOWN)
	_press(screen, TPad.X)
	check_eq((screen.current_page() as TSummaryPageMoves).marked, 1, "summary pad: menu marks a move")
	_press(screen, TPad.DPAD_DOWN)
	_press(screen, TPad.X)
	check_eq(charizard.moves, PackedStringArray(["flamethrower", "dragonclaw", "airslash", "roost"]), "summary pad: the two moves change places")
	_press(screen, TPad.A)
	check_eq(screen.page_index, 2, "summary pad: interact on a move opens its details")
	var moves_page: TSummaryPageMoves = screen.current_page() as TSummaryPageMoves
	check_eq(moves_page.cursor, 2, "summary moves: the move is selected")
	check_eq(moves_page.detail.power_label.text, "75", "summary moves: its power")
	check_eq(moves_page.detail.accuracy_label.text, "95", "summary moves: its accuracy")
	check_eq(moves_page.detail.category_badge.key, "special", "summary moves: its category")
	check(moves_page.detail.description_label.text.length() > 20, "summary moves: its description")
	_press(screen, TPad.A)
	_press(screen, TPad.DPAD_UP)
	check_eq(moves_page.detail.move_id, "dragonclaw", "summary pad: inside the page up and down pick the move")
	_press(screen, TPad.B)
	check(not screen.inside and screen.is_top(), "summary pad: cancel leaves the page first")
	screen.change_page(0)
	_press(screen, TPad.A)
	check(screen.marking and screen.markings.editing, "summary pad: interact on a plain page edits the markings")
	_press(screen, TPad.DPAD_RIGHT)
	_press(screen, TPad.A)
	check(charizard.has_marking(1), "summary pad: interact toggles the marking under the cursor")
	_press(screen, TPad.B)
	check(not screen.marking and screen.is_top(), "summary pad: cancel stops editing the markings")
	var results: Array[Variant] = []
	screen.closed.connect(func(value: Variant) -> void: results.append(value))
	_press(screen, TPad.B)
	check_eq(results, [0] as Array[Variant], "summary pad: cancel closes with the index shown")
	await _frames(2)


func _test_summary_click() -> void:
	_fresh_party()
	var list: Array[TPokemon] = [party.at(3), party.at(0)]
	var screen: TSummaryScreen = TGameScreens.open(self, &"summary", {"pokemon": list, "page": 1}) as TSummaryScreen
	check_eq(screen.page_index, 1, "summary: the start page comes from args")
	check_eq(screen.position_label.text, "1/2", "summary: a list of Pokémon instead of a party")
	screen.page_tabs[0].pressed.emit()
	check_eq(screen.page_index, 0, "summary click: a tab opens its page")
	var memo: Dictionary[String, String] = {}
	for part: Node in screen.current_page().parts:
		var line: TSummaryMemoLine = part as TSummaryMemoLine
		if line != null and line.visible:
			memo[String(line.name)] = line.value_text
	check_eq(memo.get("EggPlace", ""), "Day Care", "summary status: a hatched Pokémon shows where the egg came from")
	check(memo.has("EggDate") and not memo.has("MetLevel"), "summary status: the egg date, and no met level")
	screen.next_button.pressed.emit()
	check_eq(screen.index, 1, "summary click: the arrows change Pokémon")
	screen.previous_button.pressed.emit()
	check_eq(screen.index, 0, "summary click: both ways")
	screen.next_button.pressed.emit()
	var charizard: TPokemon = party.at(0)
	screen.markings.buttons[4].pressed.emit()
	check(not charizard.has_marking(4), "summary click: a marking is toggled by click")
	screen.enter_button.pressed.emit()
	check(screen.marking, "summary click: the enter button edits the markings")
	screen.back_button.pressed.emit()
	check(not screen.marking and screen.is_top(), "summary click: back leaves the markings first")
	screen.page_tabs[1].pressed.emit()
	(screen.current_page() as TSummaryPageMoves).slots[3].pressed.emit()
	check_eq(screen.page_index, 2, "summary click: a move plate opens its details")
	var moves_page: TSummaryPageMoves = screen.current_page() as TSummaryPageMoves
	check_eq(moves_page.detail.move_id, "roost", "summary click: of that move")
	check_eq(moves_page.detail.power_label.text, "-", "summary moves: a status move has no power")
	moves_page.slots[0].pressed.emit()
	check_eq(moves_page.detail.move_id, "flamethrower", "summary click: plates on the details page select")
	screen.enter_button.pressed.emit()
	screen.extra_button.pressed.emit()
	moves_page.slots[1].pressed.emit()
	check_eq(charizard.moves[0], "airslash", "summary click: Reorder and a click swap two moves")
	screen.enter_button.pressed.emit()
	check(not screen.inside, "summary click: Done leaves the page")
	screen.page_tabs[3].pressed.emit()
	var training: TSummaryPageStats = screen.current_page() as TSummaryPageStats
	training.view_button.pressed.emit()
	check_eq(training.view, TSummaryStat.View.EVS, "summary click: the view header changes the view")
	screen.extra_button.pressed.emit()
	check_eq(training.view, TSummaryStat.View.STATS, "summary click: and so does its button")
	TLocale.set_locale("es")
	screen.change_page(0)
	check_eq(screen.title_label.text, "« ESTADO »", "summary: page names are translated")
	TLocale.set_locale("en")
	var results: Array[Variant] = []
	screen.closed.connect(func(value: Variant) -> void: results.append(value))
	screen.back_button.pressed.emit()
	check_eq(results, [1] as Array[Variant], "summary click: back closes with the index shown")
	await _frames(2)
	var under: TPartyScreen = TGameScreens.open(self, &"party", {"party": party}) as TPartyScreen
	var top: TSummaryScreen = under.open(&"summary", {"party": party}) as TSummaryScreen
	top.close_button.pressed.emit()
	check(not TGameScreens.any_open(), "summary click: the X closes every screen")
	await _frames(2)


func _test_party_panel() -> void:
	var current: TParty = TParty.current()
	var kept: Array[TPokemon] = current.members.duplicate()
	current.members.assign(_fresh_party().members.slice(0, 3))
	var scene: PackedScene = load("res://addons/tessera_pokebw2/screens/party/party_plate.tscn") as PackedScene
	var panel: TPartyPanel = TPartyPanel.new()
	for i: int in 6:
		var plate: TPartyPlate = scene.instantiate() as TPartyPlate
		panel.add_child(plate)
		panel.plates.append(plate)
	root.add_child(panel)
	await _frames(1)
	var shown: int = 0
	for plate: TPartyPlate in panel.plates:
		if plate.visible:
			shown += 1
	check(shown == 3 and panel.plates[0].pokemon == current.members[0] and panel.plates[0].leader, "panel: one plate per member of the party being played, the first as leader")
	current.members.remove_at(2)
	TGameScreens.events().screen_closed.emit(null, null)
	check(not panel.plates[2].visible and panel.plates[1].pokemon == current.members[1], "panel: it shows the party again when a screen closes")
	panel.show_empty = true
	panel.refresh()
	check(panel.plates[5].visible and panel.plates[5].pokemon == null, "panel: show_empty keeps the plates past the party, empty")
	var plate: TPartyPlate = panel.plates[0]
	var sick: TPokemon = current.members[0]
	sick.status = "psn"
	plate.show_pokemon(sick, 0)
	check(plate.level_label.text.is_empty(), "plate: as in B2W2 the status icon takes the level's place")
	plate.level_with_status = true
	plate.show_pokemon(sick, 0)
	check(not plate.level_label.text.is_empty(), "plate: level_with_status keeps the level beside the status")
	sick.status = ""
	plate.hp_fill_width = 0.0
	plate.hp_bar.size.x = 80.0
	sick.hp = sick.max_hp()
	plate.show_pokemon(sick, 0)
	check(is_equal_approx(plate.hp_fill_top.size.x, 78.0), "plate: hp_fill_width 0 fills the bar's own width (%.0f)" % plate.hp_fill_top.size.x)
	var rest_y: float = plate.picture_position.y
	var moved: bool = false
	for i: int in 30:
		await _physics(1)
		moved = moved or not is_equal_approx(plate.picture.position.y, rest_y)
	check(not moved, "plate: as in B2W2 a picture that is not selected stays still")
	plate.bob_height = 2.0
	var heights: Dictionary[float, bool] = {}
	for i: int in 30:
		await _physics(1)
		heights[plate.picture.position.y] = true
	check(heights.has(rest_y) and heights.has(rest_y - 2.0) and heights.size() == 2, "plate: bob_height moves every picture up and down (%s)" % [heights.keys()])
	sick.status = "psn"
	plate.show_pokemon(sick, 0)
	var hidden: bool = false
	for i: int in 100:
		await _physics(1)
		hidden = hidden or not plate.picture.visible
	check(hidden, "plate: the picture blinks with a status")
	plate.status_blink = false
	hidden = false
	for i: int in 100:
		await _physics(1)
		hidden = hidden or not plate.picture.visible
	check(not hidden, "plate: status_blink off keeps it shown")
	sick.status = ""
	panel.queue_free()
	current.members.assign(kept)
	await _frames(1)


func _test_save_preview() -> void:
	var backdrop: TextureRect = TextureRect.new()
	var tint: TBw2GenderTint = TBw2GenderTint.new()
	backdrop.add_child(tint)
	var kept_gender: int = TSave.state().get_var(TBw2PlayerLook.GENDER_VAR)
	TSave.state().set_var(TBw2PlayerLook.GENDER_VAR, 1)
	root.add_child(backdrop)
	check(backdrop.modulate == tint.girl_color, "tint: a girl's colour on its parent")
	TSave.state().set_var(TBw2PlayerLook.GENDER_VAR, 0)
	tint.apply()
	check(backdrop.modulate == tint.boy_color, "tint: a boy's colour")
	var girl_bag: ImageTexture = ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))
	var icon_menu: TStartMenuScreen = TStartMenuScreen.new()
	var icons: TBw2GenderIcons = TBw2GenderIcons.new()
	icons.menu = icon_menu
	icons.girl_icons = {&"bag": girl_bag} as Dictionary[StringName, Texture2D]
	icons.apply()
	check(not icon_menu.entry_icons.has(&"bag"), "icons: a boy keeps the menu's icons")
	TSave.state().set_var(TBw2PlayerLook.GENDER_VAR, 1)
	icons.apply()
	check(icon_menu.entry_icons.get(&"bag") == girl_bag, "icons: a girl gets her own (her Bag)")
	icons.free()
	icon_menu.free()
	TSave.state().set_var(TBw2PlayerLook.GENDER_VAR, kept_gender)
	backdrop.queue_free()
	check_eq([TPokemon.hp_band_of(60, 100), TPokemon.hp_band_of(50, 100), TPokemon.hp_band_of(21, 100), TPokemon.hp_band_of(20, 100), TPokemon.hp_band_of(0, 100)], ["green", "yellow", "yellow", "red", ""], "pokemon: the HP bands of B2W2's gauges, decided by the Pokémon")
	var carrier: TPokemon = _fresh_party().members[0]
	carrier.pokerus = 0x11
	carrier.status = ""
	carrier.hp = carrier.max_hp()
	check(carrier.status_key() == "pkrs" and carrier.status_key(false) == "", "pokemon: status_key can leave Pokérus out (the party list)")
	var state_summary: Dictionary = TSave.state().summary()
	check(state_summary.has(TGameState.SUMMARY_VARS) and (state_summary[TGameState.SUMMARY_VARS] as Dictionary).has(String(TBw2PlayerLook.GENDER_VAR)), "summary: the module writes the player's gender in the save summary")
	check(TBw2PlayerSavePreview.is_girl_save({TGameState.SUMMARY_VARS: {String(TBw2PlayerLook.GENDER_VAR): 1}, "sheet": "res://nate.png"}), "summary: the preview takes the gender from the save, not from the sheet's name")
	check(not TBw2PlayerSavePreview.is_girl_save({TGameState.SUMMARY_VARS: {String(TBw2PlayerLook.GENDER_VAR): 0}, "sheet": "res://rosa.png"}), "summary: a boy is a boy whatever his sheet is called")
	check(TBw2PlayerSavePreview.is_girl_save({"sheet": "res://assets/rosa.png"}), "summary: a save made before reads the sheet's name")
	var money: TBagSavePreview = TBagSavePreview.new()
	money.money_label = Label.new()
	money.show_save({"sections": {TBagSection.ID: {TBagSection.SUMMARY_MONEY: 12345}}})
	check(money.visible and money.money_label.text.contains("12345"), "preview: the money of the save is shown (%s)" % money.money_label.text)
	money.show_save({})
	check(not money.visible, "preview: a save without a bag hides the money")
	money.money_label.free()
	money.free()
	var dex: TBw2PokedexSavePreview = TBw2PokedexSavePreview.new()
	dex.seen_label = Label.new()
	dex.caught_label = Label.new()
	dex.show_save({"sections": {TBw2PokedexSavePreview.SECTION_ID: {"seen": 120, "caught": 45}}})
	check(dex.visible and dex.seen_label.text == "120" and dex.caught_label.text == "45", "preview: the Pokédex counts are shown")
	dex.show_save({})
	check(not dex.visible, "preview: without a Pokédex section the counts are hidden")
	dex.seen_label.free()
	dex.caught_label.free()
	dex.free()
	_fresh_party()
	var info: Dictionary = {"saved_at": 0, "sections": {TPartySection.ID: {"members": party.summary()}}}
	var nodes: Array[Node] = TSavePreviews.build(info)
	var preview: TPartySavePreview = null
	for node: Node in nodes:
		if node is TPartySavePreview:
			preview = node as TPartySavePreview
		root.add_child(node)
	check(preview != null, "preview: the registry builds the party preview")
	if preview == null:
		return
	await _frames(1)
	check_eq(preview.shown.size(), 6, "preview: one picture per member")
	check(preview.shown[1].shiny and preview.shown[1].female and preview.shown[1].species == "pikachu", "preview: species, shiny and gender come from the summary")
	check(preview.shown[0].icon_rect.texture != null, "preview: the icons are shown")
	check(not preview.empty_label.visible, "preview: no empty text with Pokémon")
	var left: HBoxContainer = HBoxContainer.new()
	var right: HBoxContainer = HBoxContainer.new()
	preview.add_child(left)
	preview.add_child(right)
	preview.row = left
	preview.more_rows = [right] as Array[Container]
	preview.per_row = 4
	preview.show_save(info)
	await _frames(1)
	check(left.get_child_count() == 4 and right.get_child_count() == 2, "preview: per_row splits the party between rows (%d, %d)" % [left.get_child_count(), right.get_child_count()])
	check(preview.shown.size() == 6 and preview.shown[4].get_parent() == right, "preview: in order, the first ones in the first row")
	preview.rise = PackedFloat32Array([5.0, 9.0])
	preview.show_save(info)
	await _frames(1)
	var heights: Array[float] = []
	for picture: TPokemonPicture in preview.shown:
		heights.append(-picture.sprite.position.y)
	check_eq(heights, [9.0, 9.0, 9.0, 5.0, 5.0, 9.0] as Array[float], "preview: rise lifts each picture by its place from the player (the end of the first row, the start of the next)")
	var depths: Array[int] = []
	for picture: TPokemonPicture in preview.shown:
		depths.append(picture.z_index)
	check_eq(depths, [1, 2, 3, 4, 4, 3] as Array[int], "preview: the nearest to the player stand in front, the raised ones behind")
	preview.rise = PackedFloat32Array()
	preview.balance_rows = true
	var shares: Array[String] = []
	for count: int in [1, 2, 3, 4, 5, 6]:
		var few: Array = (info["sections"][TPartySection.ID]["members"] as Array).slice(0, count)
		preview.show_save({"saved_at": 0, "sections": {TPartySection.ID: {"members": few}}})
		await _frames(1)
		var on_left: int = 0
		for picture: TPokemonPicture in preview.shown:
			if picture.get_parent() == left:
				on_left += 1
		shares.append("%d/%d" % [on_left, preview.shown.size() - on_left])
	check_eq(shares, ["1/0", "1/1", "2/1", "2/2", "3/2", "3/3"] as Array[String], "preview: balance_rows shares the party evenly, in order")
	preview.balance_rows = false
	preview.show_save(info)
	await _frames(1)
	for picture: TPokemonPicture in preview.shown:
		picture.custom_minimum_size.x = 40.0
	preview.row_widths = PackedFloat32Array([100.0, 0.0])
	preview.fit_rows()
	var gap: float = float(left.get_theme_constant(&"separation"))
	var spread: float = 3.0 * (40.0 + gap) + 40.0
	var outer: TPokemonPicture = left.get_child(0) as TPokemonPicture
	var nearest: TPokemonPicture = left.get_child(3) as TPokemonPicture
	check(is_equal_approx(outer.shift_x, spread - 100.0) and is_zero_approx(nearest.shift_x), "preview: row_widths packs a wide row towards the player, the nearest staying (outer %.1f, nearest %.1f)" % [outer.shift_x, nearest.shift_x])
	check(is_zero_approx((right.get_child(0) as TPokemonPicture).shift_x), "preview: a row without a limit is not moved")
	preview.row_widths = PackedFloat32Array()
	preview.overlap_share = 0.5
	preview.fit_rows()
	check(is_equal_approx((right.get_child(1) as TPokemonPicture).shift_x, -20.0), "preview: overlap_share draws a Pokémon over its neighbour by that share of the narrower (%.1f)" % (right.get_child(1) as TPokemonPicture).shift_x)
	preview.overlap_share = 0.0
	preview.show_save({})
	await _frames(1)
	check(preview.shown.is_empty() and preview.empty_label.visible, "preview: a save without Pokémon says so")
	var picture_scene: PackedScene = load("res://addons/tessera_pokebw2/party/ui/pokemon_picture.tscn") as PackedScene
	var slots: Array[TPokemonPicture] = []
	for i: int in 6:
		var slot: TPokemonPicture = picture_scene.instantiate() as TPokemonPicture
		preview.add_child(slot)
		slots.append(slot)
	preview.slot_pictures = slots
	var three: Array = (info["sections"][TPartySection.ID]["members"] as Array).slice(0, 3)
	preview.show_save({"saved_at": 0, "sections": {TPartySection.ID: {"members": three}}})
	await _frames(1)
	var slot_species: Array[String] = []
	for slot: TPokemonPicture in slots:
		slot_species.append(slot.species)
	check_eq(slot_species, [str(three[0]["species"]).to_lower(), "pikachu", str(three[2]["species"]).to_lower(), "", "", ""] as Array[String], "preview: slot_pictures shows the party on the scene's own slots, in order (%s)" % [slot_species])
	check(slots[0].icon_rect.visible and slots[0].icon_rect.texture != null and not slots[3].icon_rect.visible, "preview: the filled slots show their icon, the empty ones nothing")
	check(preview.shown.is_empty() and left.get_child_count() == 0 and not preview.empty_label.visible, "preview: with slot_pictures no picture is added to the rows")
	preview.show_save({})
	await _frames(1)
	check(slots[0].species.is_empty() and preview.empty_label.visible, "preview: an empty save clears every slot")
	preview.slot_pictures = [] as Array[TPokemonPicture]
	for node: Node in nodes:
		node.queue_free()
	await _frames(1)



class StillIcons:
	extends TBattleSpriteProvider
	var still_icon: Texture2D = null

	func icon_or_placeholder(_species: String, _shiny: bool = false, _female: bool = false) -> Texture2D:
		return still_icon


func _test_one_column() -> void:
	_fresh_party()
	var screen: TPartyScreen = (load(TGameScreens.scene_path(&"party")) as PackedScene).instantiate() as TPartyScreen
	screen.vertical_step = 1
	TGameScreens.push(self, screen, &"party", {"mode": "choose", "party": party})
	_press(screen, TPad.DPAD_DOWN)
	check_eq(screen.cursor, 1, "one column: down moves to the next plate")
	_press(screen, TPad.DPAD_UP)
	check_eq(screen.cursor, 0, "one column: up moves back")
	screen.close()
	await _frames(2)
	var plate: TPartyPlate = TPartyPlate.new()
	var content: Control = Control.new()
	var icon: TextureRect = TextureRect.new()
	var lit: Control = Control.new()
	var male: ImageTexture = ImageTexture.create_from_image(Image.create(8, 10, false, Image.FORMAT_RGBA8))
	var female: ImageTexture = ImageTexture.create_from_image(Image.create(8, 10, false, Image.FORMAT_RGBA8))
	plate.add_child(content)
	content.add_child(icon)
	content.add_child(lit)
	plate.content = content
	plate.gender_icon = icon
	plate.selected_frame = lit
	plate.male_texture = male
	plate.female_texture = female
	root.add_child(plate)
	var pokemon: TPokemon = party.at(0)
	pokemon.gender = "F"
	plate.show_pokemon(pokemon, 0)
	check(icon.texture == female and icon.visible, "gender icon: a female shows the female picture")
	pokemon.gender = "M"
	plate.show_pokemon(pokemon, 0)
	check(icon.texture == male, "gender icon: a male the male one")
	pokemon.gender = "N"
	plate.show_pokemon(pokemon, 0)
	check(not icon.visible, "gender icon: none without a gender")
	check(not lit.visible, "selected frame: hidden on a plate not selected")
	plate.state = TPartyPlate.State.SELECTED
	check(lit.visible, "selected frame: shown while the plate is selected")
	plate.state = TPartyPlate.State.NORMAL
	check(not lit.visible, "selected frame: hidden again")
	plate.free()

