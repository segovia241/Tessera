extends TTest

var boxes: TPokemonBoxes = null
var party: TParty = null
var screen: TBoxScreen = null


func run() -> void:
	TGameBoot.reset()
	TGameBoot.ensure()
	_test_boot()
	await _open()
	await _test_paint()
	await _test_cursor()
	await _test_move_mode()
	await _test_party_swap()
	await _test_multi()
	await _test_box_list()
	await _test_menu()
	await _test_wallpaper()
	TGameScreens.close_all()
	await _frames(2)
	await _test_kuronia()


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _press(button: int, times: int = 1) -> void:
	for i: int in times:
		var event: InputEventAction = InputEventAction.new()
		event.action = TPad.action(button)
		event.pressed = true
		screen._unhandled_input(event)
		await _frames(1)


func _test_boot() -> void:
	check(TGameScreens.has(&"box") and ResourceLoader.exists(TGameScreens.scene_path(&"box")), "boot: the storage screen is registered")
	check(TGameInput.buttons(&"box_mode") == PackedInt32Array([TPad.Y]), "boot: Y changes the cursor mode")
	check(TScript.special("ShowPokemonStorageSystemPC").is_valid(), "boot: the PC special opens it")


func _open() -> void:
	boxes = TPokemonBoxes.new()
	boxes.put(0, 0, TPokemon.create("Snivy", 5))
	boxes.put(0, 1, TPokemon.create("Tepig", 6))
	boxes.put(0, 7, TPokemon.create("Oshawott", 7))
	boxes.put(1, 0, TPokemon.create("Lillipup", 3))
	party = TParty.new()
	party.add(TPokemon.create("Patrat", 4))
	party.add(TPokemon.create("Purrloin", 4))
	screen = TGameScreens.open(get_root().get_tree(), &"box", {"boxes": boxes, "party": party}) as TBoxScreen
	await _frames(2)
	check(screen != null, "open: the screen opens")


func _test_paint() -> void:
	check(screen.box_slots.size() == 30 and screen.party_slots.size() == 6, "paint: 30 box slots and 6 party slots")
	check(screen.box_slots[0].pokemon != null and screen.box_slots[0].pokemon.species == "Snivy" and screen.box_slots[2].pokemon == null, "paint: the box keeps its gaps")
	check(screen.box_slots[0].icon.texture != null, "paint: the slot shows the menu icon")
	check(screen.party_slots[1].pokemon.species == "Purrloin" and screen.party_slots[2].pokemon == null, "paint: the party column")
	check(screen.wallpaper.texture != null and screen.box_name_label.text == "BOX 1", "paint: wallpaper and box name")
	check(screen.info_name.text == "Snivy" and screen.info_sprite.texture != null, "paint: the panel shows the Pokémon under the cursor")


func _test_cursor() -> void:
	await _press(TPad.DPAD_RIGHT)
	check(screen.area == TBoxScreen.Area.BOX and screen.index == 1 and screen.info_name.text == "Tepig", "cursor: right")
	await _press(TPad.DPAD_LEFT, 2)
	check(screen.area == TBoxScreen.Area.PARTY and screen.index == 0 and screen.info_name.text == "Patrat", "cursor: left from the first column goes to the party")
	await _press(TPad.DPAD_RIGHT)
	await _press(TPad.DPAD_UP)
	check(screen.area == TBoxScreen.Area.HEADER, "cursor: up from the top row is the box name")
	await _press(TPad.DPAD_RIGHT)
	check(screen.box == 1 and screen.box_name_label.text == "BOX 2", "cursor: right on the name changes box")
	await _press(TPad.R)
	await _press(TPad.L, 2)
	check(screen.box == 0, "cursor: L and R change box")
	await _press(TPad.DPAD_DOWN)
	check(screen.area == TBoxScreen.Area.BOX and screen.index == 0, "cursor: back in the box")


func _test_move_mode() -> void:
	await _press(TPad.Y)
	check(screen.mode == TBoxScreen.Mode.MOVE and screen.mode_label.text == "Move", "mode: Y turns the cursor blue (%s, %s)" % [screen.mode, screen.mode_label.text])
	await _press(TPad.A)
	check(screen.held.size() == 1 and screen.held_layer.visible and screen.box_slots[0].pokemon == null, "move: A picks the Pokémon up (it leaves its slot)")
	await _press(TPad.DPAD_RIGHT, 2)
	await _press(TPad.A)
	check(boxes.at(0, 0) == null and boxes.at(0, 2).species == "Snivy" and screen.held.is_empty(), "move: A puts it down on an empty slot")
	await _press(TPad.A)
	await _press(TPad.DPAD_LEFT)
	await _press(TPad.A)
	check(boxes.at(0, 1).species == "Snivy" and boxes.at(0, 2).species == "Tepig", "move: on a Pokémon they change places")
	await _press(TPad.A)
	await _press(TPad.R)
	await _press(TPad.A)
	check(boxes.at(1, 1).species == "Snivy" and boxes.at(0, 1) == null, "move: carried to another box")
	await _press(TPad.L)


func _test_party_swap() -> void:
	await _press(TPad.DPAD_RIGHT)
	await _press(TPad.A)
	await _press(TPad.DPAD_LEFT, 3)
	await _press(TPad.DPAD_DOWN, 2)
	await _press(TPad.A)
	check(party.size() == 3 and party.at(2).species == "Tepig" and boxes.at(0, 2) == null, "party: a box Pokémon joins the party")
	await _press(TPad.DPAD_UP, 2)
	await _press(TPad.A)
	await _press(TPad.DPAD_RIGHT)
	await _press(TPad.DPAD_RIGHT, 2)
	await _press(TPad.A)
	check(party.size() == 2 and party.at(0).species == "Purrloin" and boxes.at(0, 2).species == "Patrat", "party: deposited, the party closes its gap")
	screen.area = TBoxScreen.Area.BOX
	screen.index = 0
	screen.refresh()


func _test_multi() -> void:
	await _press(TPad.Y)
	check(screen.mode == TBoxScreen.Mode.MULTI, "multi: Y again turns the cursor green")
	await _press(TPad.A)
	await _press(TPad.DPAD_RIGHT, 2)
	await _press(TPad.DPAD_DOWN)
	check(screen.box_slots[8].selected_frame.visible and not screen.box_slots[9].selected_frame.visible, "multi: the rectangle is marked")
	await _press(TPad.A)
	check(screen.held.size() == 2, "multi: A picks up every Pokémon in it")
	await _press(TPad.DPAD_DOWN, 2)
	await _press(TPad.A)
	check(boxes.at(0, 2) == null and boxes.at(0, 7) == null and boxes.at(0, 22).species == "Patrat" and boxes.at(0, 27).species == "Oshawott", "multi: the group is put down keeping its shape")
	screen.index = 21
	screen.anchor = -1
	screen.refresh()
	await _press(TPad.A)
	await _press(TPad.DPAD_RIGHT)
	await _press(TPad.DPAD_DOWN)
	await _press(TPad.A)
	check(screen.held.size() == 2 and screen.box_slots[22].pokemon == null and screen.held_layer.get_child_count() == 2, "multi: the group leaves its slots and follows the cursor")
	await _press(TPad.DPAD_RIGHT)
	await _press(TPad.A)
	check(screen.held.size() == 2 and screen.message_box.visible and screen.message_label.text == "There's no room for them there.", "multi: no room is told in the screen")
	await _press(TPad.A)
	check(not screen.message_box.visible, "multi: A closes the message")
	await _press(TPad.B)
	check(screen.held.is_empty() and boxes.at(0, 22).species == "Patrat" and boxes.at(0, 27).species == "Oshawott" and screen.box_slots[22].pokemon != null, "multi: B puts the group back")
	screen.area = TBoxScreen.Area.BOX
	await _press(TPad.Y)


func _test_box_list() -> void:
	await _press(TPad.X)
	check(screen.box_list.visible and screen.box_list_grid.get_child_count() == 24, "list: X shows every box")
	check((screen.box_list_grid.get_child(1) as Label).text.ends_with("2/30"), "list: with how many Pokémon each holds")
	await _press(TPad.DPAD_RIGHT)
	await _press(TPad.A)
	check(not screen.box_list.visible and screen.box == 1, "list: A goes to the box")
	await _press(TPad.L)


func _test_menu() -> void:
	check(screen.mode == TBoxScreen.Mode.SELECT, "menu: back in the red mode")
	screen.area = TBoxScreen.Area.BOX
	screen.index = 27
	screen.refresh()
	await _press(TPad.A)
	check(screen.menu.is_open() and screen.menu.entries.size() == 4, "menu: A on a Pokémon opens Move, Summary, Release, Cancel")
	await _press(TPad.A)
	await _frames(2)
	check(not screen.menu.is_open() and screen.held.size() == 1, "menu: Move picks it up")
	await _press(TPad.B)
	check(screen.held.is_empty() and boxes.at(0, 27).species == "Oshawott", "menu: B puts it back")


func _test_wallpaper() -> void:
	screen.area = TBoxScreen.Area.HEADER
	screen.refresh()
	await _press(TPad.A)
	check(screen.menu.is_open() and screen.menu.entries.size() == 3, "header: A opens Name, Wallpaper, Cancel")
	await _press(TPad.DPAD_DOWN)
	await _press(TPad.A)
	await _frames(2)
	check(boxes.wallpaper(0) == 1 and screen.wallpaper.texture.resource_path.ends_with("wallpaper_01.png"), "header: the wallpaper changes")


## Kuronia's scene: icons from its own provider (one 72x56 frame), the party's names and levels, the
## info panel hidden on an empty slot, the box list made of its entry scene.
func _test_kuronia() -> void:
	var kuronia_boxes: TPokemonBoxes = TPokemonBoxes.new()
	kuronia_boxes.put(0, 0, TPokemon.create("Eevee", 5))
	var kuronia_party: TParty = TParty.new()
	kuronia_party.add(TPokemon.create("Pikachu", 12))
	var packed: PackedScene = load("res://addons/tessera_kuronia/screens/box/kuronia_box_screen.tscn") as PackedScene
	var kuronia: TBoxScreen = packed.instantiate() as TBoxScreen
	TGameScreens.push(get_root().get_tree(), kuronia, &"box", {"boxes": kuronia_boxes, "party": kuronia_party})
	await _frames(2)
	var atlas: AtlasTexture = kuronia.box_slots[0].icon.texture as AtlasTexture
	check(atlas != null and atlas.atlas.resource_path.contains("tessera_kuronia/art/pokemon/icons") and atlas.region.size == Vector2(72, 56), "kuronia: the box icon is Kuronia's, its whole 72x56 frame")
	check(kuronia.party_slots[0].name_label.text == "Pikachu" and kuronia.party_slots[0].level_label.text == tr(&"KURONIA_BOX_PARTY_LEVEL").format({"level": 12}) and kuronia.party_slots[1].name_label.text.is_empty(), "kuronia: the party cards show name and level, an empty card nothing")
	var body: AtlasTexture = kuronia.wallpaper.texture as AtlasTexture
	var banner: AtlasTexture = kuronia.wallpaper_header.texture as AtlasTexture
	check(body != null and body.region == Rect2(6, 39, 156, 114) and banner != null and banner.region == Rect2(28, 11, 112, 19), "kuronia: the wallpaper's body and its banner, each its own part of the picture")
	check(kuronia.info_group.visible and kuronia.info_item.text == tr(&"KURONIA_BOX_INFO_ITEM").format({"item": tr(&"BOX_INFO_NONE")}), "kuronia: the info panel shows the Pokémon, values without captions")
	kuronia.mode = TBoxScreen.Mode.MOVE
	kuronia.refresh()
	check(kuronia.mode_label.label_settings == kuronia.mode_label_settings[1] and kuronia.mode_label.self_modulate == Color.WHITE, "kuronia: the mode's name takes the mode's own text style, not a tint")
	kuronia.mode = TBoxScreen.Mode.SELECT
	kuronia.index = 1
	kuronia.refresh()
	check(not kuronia.info_group.visible, "kuronia: the info panel hides on an empty slot")
	await _test_kuronia_wallpapers(kuronia, kuronia_boxes)
	kuronia.show_box_list()
	await _frames(1)
	var first: TBoxListEntry = kuronia.box_list_grid.get_child(0) as TBoxListEntry
	check(kuronia.box_list_grid.get_child_count() == TPokemonBoxes.BOX_COUNT and first != null and first.count_label.text == "1/30" and first.current_frame.visible, "kuronia: the box list is made of entries, the current box framed")
	TGameScreens.close_all()
	await _frames(2)


## Kuronia's wallpaper picker: every wallpaper, the one under the cursor shown on the box, A keeps it,
## B puts the old one back, the hidden parts come back.
func _test_kuronia_wallpapers(kuronia: TBoxScreen, kuronia_boxes: TPokemonBoxes) -> void:
	kuronia.pick_wallpaper()
	await _frames(1)
	check(kuronia.wallpaper_picker.visible and kuronia.wallpaper_picker_grid.get_child_count() == TPokemonBoxes.WALLPAPER_COUNT and not kuronia.info_group.visible, "wallpapers: the picker shows every wallpaper, the panel hidden")
	kuronia._action(&"move_right")
	var shown: AtlasTexture = kuronia.wallpaper.texture as AtlasTexture
	check(shown.atlas.resource_path.ends_with("wallpaper_01.png") and kuronia_boxes.wallpaper(0) == 0, "wallpapers: the cursor's wallpaper is shown, not kept yet")
	kuronia._action(&"interact")
	await _frames(2)
	check(kuronia_boxes.wallpaper(0) == 1 and not kuronia.wallpaper_picker.visible and kuronia.info_group.visible, "wallpapers: A keeps it and closes the picker")
	kuronia.pick_wallpaper()
	await _frames(1)
	kuronia._action(&"move_down")
	kuronia._action(&"cancel")
	await _frames(2)
	shown = kuronia.wallpaper.texture as AtlasTexture
	check(kuronia_boxes.wallpaper(0) == 1 and shown.atlas.resource_path.ends_with("wallpaper_01.png"), "wallpapers: B puts the old one back")
