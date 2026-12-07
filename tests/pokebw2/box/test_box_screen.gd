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
	await _test_release()
	TGameScreens.close_all()
	await _frames(2)
	await _test_kuronia()
	await _test_kuronia_touch()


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


## Emerald's release: Yes, the icon shrinks to 1/16 over 120 frames and hides, then "was released."
## and "Bye-bye!" each wait for A; the slot is empty and its icon back to its size.
func _test_release() -> void:
	screen.area = TBoxScreen.Area.BOX
	screen.index = 27
	screen.refresh()
	var icon: Control = screen.box_slots[27].icon
	await _press(TPad.A)
	await _press(TPad.DPAD_DOWN, 2)
	await _press(TPad.A)
	await _frames(2)
	check(screen.message_box.visible and screen.message_label.text == "Release Oshawott?" and screen.menu.is_open(), "release: asks first, with Yes and No")
	await _press(TPad.A)
	await _frames(59)
	check(screen.busy and icon.visible and icon.scale.x > 0.4 and icon.scale.x < 0.65 and boxes.at(0, 27) != null, "release: half way the icon is about half its size (%.2f)" % icon.scale.x)
	await _frames(70)
	check(not icon.visible and boxes.at(0, 27) == null and screen.message_label.text == "Oshawott was released.", "release: after 120 frames the icon is gone and the message says so (%s)" % screen.message_label.text)
	await _press(TPad.A)
	check(screen.message_box.visible and screen.message_label.text == "Bye-bye, Oshawott!", "release: then bye-bye")
	await _press(TPad.A)
	await _frames(2)
	check(not screen.busy and not screen.message_box.visible and icon.visible and icon.scale == Vector2.ONE and screen.box_slots[27].pokemon == null, "release: done, the slot empty and its icon back to its size")


func _point_of(control: Control) -> Vector2:
	return control.get_global_rect().get_center()


func _push(target: Control, event: InputEvent) -> void:
	target.get_viewport().push_input(event, true)


func _mouse(target: Control, point: Vector2, pressed: bool) -> void:
	if pressed:
		target.get_viewport().notification(Node.NOTIFICATION_VP_MOUSE_ENTER)
		var hover: InputEventMouseMotion = InputEventMouseMotion.new()
		hover.position = point
		hover.global_position = point
		_push(target, hover)
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	event.position = point
	event.global_position = point
	_push(target, event)


## A finger taps `point` of the screen (a press and a lift, as Godot turns a touch into the mouse).
func _tap_at(target: Control, point: Vector2) -> void:
	_mouse(target, point, true)
	await _frames(1)
	_mouse(target, point, false)
	await _frames(2)


## A tap on `control`; it is told the pointer is over it, as a button needs (the window has no real
## pointer in a headless run).
func _tap(target: Control, control: Control) -> void:
	control.notification(Control.NOTIFICATION_MOUSE_ENTER)
	await _tap_at(target, _point_of(control))
	if is_instance_valid(control):
		control.notification(Control.NOTIFICATION_MOUSE_EXIT)


## A finger pressed on `from`, dragged to `to` and lifted there.
func _drag(target: Control, from: Control, to: Control) -> void:
	var start: Vector2 = _point_of(from)
	var end: Vector2 = _point_of(to)
	_mouse(target, start, true)
	await _frames(1)
	for step: int in range(1, 5):
		var motion: InputEventMouseMotion = InputEventMouseMotion.new()
		motion.position = start.lerp(end, float(step) / 4.0)
		motion.global_position = motion.position
		motion.relative = (end - start) / 4.0
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		_push(target, motion)
		await _frames(1)
	_mouse(target, end, false)
	await _frames(2)


## Kuronia's scene by touch: the pad hidden, the hints (Y once, X in the bottom bar), the sounds of the
## Options screen, and every path a finger takes: a slot's menu, the mode, dragging and tapping a
## Pokémon to another slot and into the party, the green rectangle, the box arrows, the list, the
## name's options, a release, and back.
func _test_kuronia_touch() -> void:
	var touch_boxes: TPokemonBoxes = TPokemonBoxes.new()
	touch_boxes.put(0, 0, TPokemon.create("Eevee", 5))
	touch_boxes.put(0, 1, TPokemon.create("Snivy", 5))
	touch_boxes.put(0, 7, TPokemon.create("Tepig", 5))
	var touch_party: TParty = TParty.new()
	touch_party.add(TPokemon.create("Pikachu", 12))
	var packed: PackedScene = load("res://addons/tessera_kuronia/screens/box/kuronia_box_screen.tscn") as PackedScene
	var kuronia: TBoxScreen = packed.instantiate() as TBoxScreen
	TGameScreens.push(get_root().get_tree(), kuronia, &"box", {"boxes": touch_boxes, "party": touch_party})
	await _frames(3)
	check(not kuronia.keeps_touch_pad and TTouchControls.hidden_by.has(kuronia._pad_reason()), "touch: the on-screen pad is hidden on the boxes")
	var options: TOptionsScreen = (load("res://addons/tessera_pokebw2/screens/options/bw2_options_screen.tscn") as PackedScene).instantiate() as TOptionsScreen
	check(kuronia.move_sound == options.move_sound and kuronia.choose_sound == options.choose_sound and kuronia.cancel_sound == options.close_sound and kuronia.close_sound == options.close_sound and kuronia.move_sound != null, "touch: the Options screen's sounds")
	options.free()
	var y_hints: int = 0
	for label: Node in kuronia.find_children("*", "Label", true, false):
		if (label as Label).text == "Y":
			y_hints += 1
	check(y_hints == 1 and kuronia.get_node_or_null(^"BottomBar/List") != null and kuronia.get_node_or_null(^"Box/ListButton") == null, "touch: Y is named once (the mode pill), X's box list is in the bottom bar")
	await _tap(kuronia, kuronia.box_slots[1])
	check(kuronia.index == 1 and kuronia.menu.is_open(), "touch: a tap on a Pokémon moves the cursor there and opens its menu")
	await _tap_at(kuronia, Vector2(40, 20))
	await _frames(2)
	check(not kuronia.menu.is_open(), "touch: a tap outside the menu closes it")
	await _tap(kuronia, kuronia.mode_button)
	check(kuronia.mode == TBoxScreen.Mode.MOVE, "touch: the mode pill changes the mode")
	await _drag(kuronia, kuronia.box_slots[0], kuronia.box_slots[2])
	check(touch_boxes.at(0, 0) == null and touch_boxes.at(0, 2) != null and touch_boxes.at(0, 2).species == "Eevee" and kuronia.held.is_empty(), "touch: a Pokémon dragged to an empty slot is put there")
	await _tap(kuronia, kuronia.box_slots[2])
	check(kuronia.held.size() == 1, "touch: a tap lifts it")
	await _tap(kuronia, kuronia.box_slots[1])
	check(touch_boxes.at(0, 1).species == "Eevee" and touch_boxes.at(0, 2).species == "Snivy", "touch: a second tap on a Pokémon puts it down there, they change places")
	await _drag(kuronia, kuronia.box_slots[7], kuronia.party_slots[1])
	check(touch_party.size() == 2 and touch_party.at(1).species == "Tepig" and touch_boxes.at(0, 7) == null, "touch: dragged onto the party, it joins it")
	await _tap(kuronia, kuronia.mode_button)
	await _drag(kuronia, kuronia.box_slots[1], kuronia.box_slots[2])
	check(kuronia.held.size() == 2 and kuronia.mode == TBoxScreen.Mode.MULTI, "touch: in the green mode a drag picks up the rectangle")
	await _tap(kuronia, kuronia.box_slots[13])
	check(touch_boxes.at(0, 13).species == "Eevee" and touch_boxes.at(0, 14).species == "Snivy" and kuronia.held.is_empty(), "touch: a tap puts the group down")
	await _tap(kuronia, kuronia.mode_button)
	check(kuronia.mode == TBoxScreen.Mode.SELECT, "touch: back to the red mode")
	await _tap(kuronia, kuronia.next_button)
	check(kuronia.box == 1, "touch: the right arrow goes to the next box")
	await _tap(kuronia, kuronia.previous_button)
	check(kuronia.box == 0, "touch: the left arrow to the one before")
	await _tap(kuronia, kuronia.list_button)
	check(kuronia.box_list.visible, "touch: X's button opens the box list")
	await _tap(kuronia, kuronia.box_list_grid.get_child(3) as Control)
	check(not kuronia.box_list.visible and kuronia.box == 3, "touch: a tap on a box goes there")
	await _tap(kuronia, kuronia.list_button)
	await _tap_at(kuronia, Vector2(620, 20))
	check(not kuronia.box_list.visible and kuronia.box == 3, "touch: a tap outside the list closes it")
	await _tap(kuronia, kuronia.previous_button)
	await _tap(kuronia, kuronia.previous_button)
	await _tap(kuronia, kuronia.previous_button)
	await _tap(kuronia, kuronia.header_button)
	check(kuronia.area == TBoxScreen.Area.HEADER and kuronia.menu.is_open() and kuronia.menu.entries.size() == 3, "touch: the box's name opens its options")
	await _tap(kuronia, kuronia.menu.buttons[1])
	await _frames(2)
	check(kuronia.wallpaper_picker.visible, "touch: the Wallpaper entry opens the picker")
	await _tap(kuronia, kuronia.wallpaper_picker_grid.get_child(5) as Control)
	check(kuronia.wallpaper_picker.visible and kuronia.wallpaper_index == 5 and touch_boxes.wallpaper(0) == 0, "touch: a tap on a wallpaper shows it")
	await _tap(kuronia, kuronia.wallpaper_picker_grid.get_child(5) as Control)
	await _frames(2)
	check(not kuronia.wallpaper_picker.visible and touch_boxes.wallpaper(0) == 5, "touch: a second tap keeps it")
	await _tap(kuronia, kuronia.box_slots[13])
	await _tap(kuronia, kuronia.menu.buttons[2])
	await _frames(2)
	check(kuronia.message_box.visible and kuronia.menu.is_open() and kuronia.menu.entries.size() == 2, "touch: Release asks Yes / No")
	await _tap(kuronia, kuronia.menu.buttons[0])
	await _frames(125)
	check(kuronia.message_box.visible and touch_boxes.at(0, 13) == null, "touch: Yes releases it after the animation")
	await _tap_at(kuronia, Vector2(300, 200))
	await _tap_at(kuronia, Vector2(300, 200))
	await _frames(2)
	check(not kuronia.busy and not kuronia.message_box.visible, "touch: a tap closes each message")
	await _tap(kuronia, kuronia.back_button)
	await _frames(2)
	check(not is_instance_valid(kuronia) or kuronia.is_closing or not kuronia.is_inside_tree(), "touch: Back closes the boxes")
	TGameScreens.close_all()
	await _frames(2)
