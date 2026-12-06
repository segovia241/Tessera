class_name TBoxScreen
extends TGameScreen
## Pokémon storage (screen id `box`), as the boxes of the latest games (Sword / Shield, Scarlet /
## Violet) with Black 2 / White 2's art: the party in a column, the box (6 by 5 on its wallpaper, its
## name above, L / R or the arrows change box), the Pokémon under the cursor in a panel.
##
## Three cursors, switched with Y (`box_mode`):
## - red: A on a Pokémon opens its menu (Move, Summary, Release);
## - blue: A picks a Pokémon up and A puts it down (on a Pokémon, they change places);
## - green: A marks a corner, the cursor stretches a rectangle over the box, A picks them all up; A
##   puts the group down where every slot it needs is free.
## X shows every box (pick one to go there). A on the box's name: rename, wallpaper. The party always
## keeps a Pokémon able to battle; party slots stay without gaps.
##
## By touch (the pad is hidden here, as on every screen): a tap on a slot or a party card moves the
## cursor there and does what A does; in the blue mode a finger pressed on a Pokémon lifts it and
## drops it where it is let go (or a second tap drops it), in the green mode the finger stretches the
## rectangle. A tap on an entry of the box list or the wallpaper picker chooses it (the wallpaper on a
## second tap), a tap outside them, or outside an open menu, is B; a tap closes a message. The
## buttons in `Touch` do what their keys do.
##
## Releasing follows Emerald (`pokemon_storage_system.c`, `Task_ReleaseMon`): after Yes the icon
## shrinks to 1/16 over 120 frames (`sAffineAnim_ReleaseMon_Release`, -2/256 a frame) and disappears,
## then "was released." and "Bye-bye!" each wait for a key; a party slot closes its gap after them.
## Emerald and Black 2 (`Box2PokeFree_Shrink`, 40 frames) play no cry; `release_cry` adds one.
##
## The scene holds every part as a node (restyle or move them): `party_slots` and `box_slots` are
## `TBoxSlot`s, `wallpaper` takes the box's wallpaper (`WALLPAPER_PATH`), the labels and the menus are
## plain nodes. Every picture is drawn 1:1 (never resized); texts use the game's pixel fonts at their
## own size. What the cursor carries leaves its slots and follows the cursor in `held_layer`.
@warning_ignore_start("integer_division")

const SCREEN_ID: StringName = &"box"
const MODE_ACTION: StringName = &"box_mode"
const PAGE_PREVIOUS: StringName = &"page_previous"
const PAGE_NEXT: StringName = &"page_next"
const WALLPAPER_PATH: String = "res://addons/tessera_pokebw2/art/bw2/ui/box/wallpaper_%02d.png"
const SUMMARY_SCREEN: StringName = &"summary"
const NAME_SCREEN: StringName = &"name_input"
const COLUMNS: int = TPokemonBoxes.COLUMNS

enum Mode { SELECT, MOVE, MULTI }
enum Area { PARTY, BOX, HEADER }

## Cursor colours by mode (red, blue, green).
@export var mode_colors: Array[Color] = [Color(0.95, 0.3, 0.3), Color(0.3, 0.6, 1.0), Color(0.35, 0.85, 0.45)]
## The mode's name drawn with one `LabelSettings` per mode (in `Mode` order) instead of tinted by
## `mode_colors`, for text whose shadow must stay lighter than its colour.
@export var mode_label_settings: Array[LabelSettings] = []
@export var party_slots: Array[TBoxSlot] = []
@export var box_slots: Array[TBoxSlot] = []
@export var wallpaper: TextureRect
## The part of the wallpaper picture `wallpaper` shows (an empty rect shows it whole): Black 2's
## pictures hold the name's banner and the box's body.
@export var wallpaper_region: Rect2 = Rect2()
## Shows the wallpaper's banner behind the box's name, the part `wallpaper_header_region` gives.
@export var wallpaper_header: TextureRect
@export var wallpaper_header_region: Rect2 = Rect2(28, 11, 112, 19)
@export var box_name_label: Label
@export var box_header: Control
@export var mode_label: Label
@export var hint_label: Label
## Where the info sprite and the carried icons come from; empty takes the module's (`TBoxSlot.SPRITES`).
@export var sprites: TBattleSpriteProvider
@export_group("Info")
## Shown only while there is a Pokémon to describe (the info panel as a whole); may be left empty.
@export var info_group: CanvasItem
@export var info_sprite: TextureRect
@export var info_name: Label
@export var info_level: Label
@export var info_types: Label
@export var info_item: Label
@export var info_ability: Label
@export var info_nature: Label
## Text keys the info lines are written with (`{level}`, `{item}`, `{ability}`, `{nature}`).
@export var level_format: StringName = &"BOX_INFO_LEVEL"
@export var item_format: StringName = &"BOX_INFO_ITEM"
@export var ability_format: StringName = &"BOX_INFO_ABILITY"
@export var nature_format: StringName = &"BOX_INFO_NATURE"
@export_group("Overlays")
## Holds the icons of what the cursor carries (one `TextureRect` per Pokémon, made here).
@export var held_layer: Control
## Where the carried icons sit from the cursor's slot, and the step between them in a group.
@export var held_offset: Vector2 = Vector2(-2, -14)
@export var held_step: Vector2 = Vector2(28, 24)
## The menu of a Pokémon and of the box (a `TPartyMenu`, as the party screen).
@export var menu: TPartyMenu
@export var box_list: Control
## One child per box (a `Label` inside or the node itself), filled by `show_box_list`.
@export var box_list_grid: GridContainer
## One entry of the box list (a `TBoxListEntry`); empty makes a plain `Label` per box.
@export var box_list_entry: PackedScene
## The box list's cursor.
@export var box_list_cursor: Color = Color(1.0, 0.85, 0.4)
@export var box_list_text: Color = Color.WHITE
@export_group("Wallpaper picker")
## Shown by the box's Wallpaper option: every wallpaper to pick from, the one under the cursor shown
## on the box as the cursor moves; A keeps it, B puts the old one back. Left empty, the option just
## goes to the next wallpaper.
@export var wallpaper_picker: Control
## One child per wallpaper, made from `wallpaper_entry` (a `TBoxWallpaperEntry`).
@export var wallpaper_picker_grid: GridContainer
@export var wallpaper_entry: PackedScene
## Hidden while the picker is open, so the wallpaper shows behind (the Pokémon's panel, say).
@export var hidden_while_picking: Array[CanvasItem] = []
@export_group("Touch")
## Buttons a finger presses instead of the keys; any may be left empty. B (back or cancel), Y (mode),
## X (the box list), the previous and next box, and the box's name (its options, as A on it).
@export var back_button: BaseButton
@export var mode_button: BaseButton
@export var list_button: BaseButton
@export var previous_button: BaseButton
@export var next_button: BaseButton
@export var header_button: BaseButton
@export_group("Sounds")
## The cursor moving (also the box changing and the lists' cursors), a choice made (A, a tap), and
## something put back or a list closed with B. Closing the screen plays `close_sound`.
@export var move_sound: AudioStream
@export var choose_sound: AudioStream
@export var cancel_sound: AudioStream
@export_group("Release")
## Emerald's release: frames the icon takes to shrink (at 60 a second) and the size it ends at.
@export var release_frames: int = 120
@export var release_end_scale: float = 16.0 / 256.0
## Plays the Pokémon's cry as it starts to shrink (neither Emerald nor Black 2 does).
@export var release_cry: bool = false
@export_group("")
## The screen's own message box (warnings and questions), closed with A or B.
@export var message_box: Control
@export var message_label: Label

var boxes: TPokemonBoxes = null
var party: TParty = null
var box: int = 0
var area: Area = Area.BOX
var index: int = 0
var mode: Mode = Mode.SELECT
## What the cursor carries: Array of {pokemon, area, box, index, offset (Vector2i in a group)}.
var held: Array[Dictionary] = []
var anchor: int = -1
var busy: bool = false
var list_index: int = 0
var _picked: int = -2
var _message_done: bool = true
var wallpaper_index: int = 0
var _picking_wallpaper: bool = false

enum Grab { NONE, PICKED, ANCHORED }

var _touch_down: bool = false
var _grab: Grab = Grab.NONE
var _grab_area: Area = Area.BOX
var _grab_index: int = -1


func _opened() -> void:
	close_on_cancel = false
	boxes = args.get("boxes") as TPokemonBoxes if args.get("boxes") is TPokemonBoxes else TPokemonBoxes.shared()
	party = args.get("party") as TParty if args.get("party") is TParty else TParty.current()
	box = clampi(int(args.get("box", 0)), 0, TPokemonBoxes.BOX_COUNT - 1)
	if menu != null:
		menu.close_menu()
		menu.chosen.connect(func(id: StringName) -> void:
			TAudio.play_ui(choose_sound)
			_picked = int(str(id)))
		menu.cancelled.connect(func() -> void:
			TAudio.play_ui(cancel_sound)
			_picked = -1)
	_connect_touch(back_button, &"cancel")
	_connect_touch(mode_button, MODE_ACTION)
	_connect_touch(list_button, &"menu")
	_connect_touch(previous_button, PAGE_PREVIOUS)
	_connect_touch(next_button, PAGE_NEXT)
	if header_button != null and not header_button.pressed.is_connected(_on_header_touched):
		header_button.pressed.connect(_on_header_touched)
	if box_list != null:
		box_list.visible = false
	if wallpaper_picker != null:
		wallpaper_picker.visible = false
	if message_box != null:
		message_box.visible = false
	refresh()


## Paints everything from the data.
func refresh() -> void:
	_show_wallpaper(boxes.wallpaper(box))
	if box_name_label != null:
		box_name_label.text = boxes.box_name(box)
	for slot: int in box_slots.size():
		box_slots[slot].show_pokemon(null if _is_held(Area.BOX, box, slot) else boxes.at(box, slot))
		box_slots[slot].set_selected(_in_selection(slot))
	for slot: int in party_slots.size():
		party_slots[slot].show_pokemon(party.at(slot) if slot < party.size() and not _is_held(Area.PARTY, 0, slot) else null)
		party_slots[slot].set_selected(false)
	_paint_cursor()
	_paint_info()
	if mode_label != null:
		mode_label.text = tr(["BOX_MODE_SELECT", "BOX_MODE_MOVE", "BOX_MODE_MULTI"][mode])
		if mode < mode_label_settings.size() and mode_label_settings[mode] != null:
			mode_label.label_settings = mode_label_settings[mode]
		else:
			mode_label.self_modulate = mode_colors[mode]


func _show_wallpaper(number: int) -> void:
	var picture: Texture2D = _wallpaper_picture(number)
	if wallpaper != null:
		wallpaper.texture = _part_of(picture, wallpaper_region)
	if wallpaper_header != null:
		wallpaper_header.texture = _part_of(picture, wallpaper_header_region)


func _wallpaper_picture(number: int) -> Texture2D:
	var path: String = WALLPAPER_PATH % number
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


func _part_of(picture: Texture2D, region: Rect2) -> Texture2D:
	if picture == null or region.size == Vector2.ZERO:
		return picture
	var atlas: AtlasTexture = AtlasTexture.new()
	atlas.atlas = picture
	atlas.region = region
	return atlas


func current() -> TPokemon:
	match area:
		Area.PARTY:
			return party.at(index) if index < party.size() else null
		Area.BOX:
			return boxes.at(box, index)
	return null


func _paint_cursor() -> void:
	var color: Color = mode_colors[mode]
	for slot: int in box_slots.size():
		box_slots[slot].set_cursor(area == Area.BOX and slot == index, color)
	for slot: int in party_slots.size():
		party_slots[slot].set_cursor(area == Area.PARTY and slot == index, color)
	if box_header != null:
		box_header.modulate = color.lightened(0.4) if area == Area.HEADER else Color.WHITE
	_paint_held()


func _is_held(where: Area, in_box: int, slot: int) -> bool:
	for entry: Dictionary in held:
		if entry["area"] == where and int(entry["index"]) == slot and (where == Area.PARTY or int(entry["box"]) == in_box):
			return true
	return false


func _paint_held() -> void:
	if held_layer == null:
		return
	for child: Node in held_layer.get_children():
		held_layer.remove_child(child)
		child.queue_free()
	held_layer.visible = not held.is_empty()
	var target: Control = _cursor_control()
	if held.is_empty() or target == null:
		return
	held_layer.global_position = target.global_position
	for entry: Dictionary in held:
		var icon: TextureRect = TextureRect.new()
		icon.texture = _icon_of(entry["pokemon"] as TPokemon)
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.position = held_offset + Vector2(entry["offset"] as Vector2i) * held_step
		held_layer.add_child(icon)


func _cursor_control() -> Control:
	match area:
		Area.PARTY:
			return party_slots[index] if index < party_slots.size() else null
		Area.BOX:
			return box_slots[index] if index < box_slots.size() else null
	return box_header


func _provider() -> TBattleSpriteProvider:
	return sprites if sprites != null else load(TBoxSlot.SPRITES) as TBattleSpriteProvider


func _icon_of(pokemon: TPokemon) -> Texture2D:
	var provider: TBattleSpriteProvider = _provider()
	if pokemon == null or provider == null:
		return null
	var sheet: Texture2D = provider.icon_or_placeholder(pokemon.species, pokemon.shiny, pokemon.gender == "F")
	if sheet is AtlasTexture:
		sheet = (sheet as AtlasTexture).atlas
	if sheet == null:
		return null
	var atlas: AtlasTexture = AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = Rect2(0, 0, float(sheet.get_width()) / float(maxi(1, provider.icon_frame_count(sheet))), sheet.get_height())
	return atlas


func _paint_info() -> void:
	var pokemon: TPokemon = current()
	if pokemon == null and not held.is_empty():
		pokemon = held[0]["pokemon"] as TPokemon
	var shown: bool = pokemon != null
	if info_group != null:
		info_group.visible = shown
	for label: Label in [info_name, info_level, info_types, info_item, info_ability, info_nature]:
		if label != null:
			label.visible = shown
	if info_sprite != null:
		info_sprite.texture = null
	if not shown:
		return
	var provider: TBattleSpriteProvider = _provider()
	if info_sprite != null and provider != null:
		info_sprite.texture = provider.still(pokemon.species, false, pokemon.shiny, pokemon.gender == "F")
	if info_name != null:
		info_name.text = pokemon.display_name()
	if info_level != null:
		var gender: String = "♂" if pokemon.gender == "M" else ("♀" if pokemon.gender == "F" else "")
		info_level.text = tr(level_format).format({"level": pokemon.level}) + ("  " + gender if not gender.is_empty() else "")
	if info_types != null:
		var types: PackedStringArray = PackedStringArray()
		for type_name: String in pokemon.types():
			types.append(tr(StringName("BATTLE_TYPE_" + type_name.to_upper())))
		info_types.text = " / ".join(types)
	if info_item != null:
		info_item.text = tr(item_format).format({"item": pokemon.item_name() if not pokemon.item.is_empty() else tr(&"BOX_INFO_NONE")})
	if info_ability != null:
		info_ability.text = tr(ability_format).format({"ability": pokemon.ability_name()})
	if info_nature != null:
		info_nature.text = tr(nature_format).format({"nature": pokemon.nature})


func _unhandled_input(event: InputEvent) -> void:
	if is_closing or not is_top():
		return
	for action: StringName in [MODE_ACTION, PAGE_PREVIOUS, PAGE_NEXT]:
		if TGameInput.is_event_pressed(action, event):
			_action(action)
			accept_event()
			return
	super(event)


func _action(action_name: StringName) -> bool:
	if not _message_done:
		if action_name == &"interact" or action_name == &"cancel":
			_message_done = true
		return true
	if menu != null and menu.is_open():
		if action_name == &"move_up" or action_name == &"move_down":
			TAudio.play_ui(move_sound)
		menu.handle_action(action_name)
		return true
	if _picking_wallpaper:
		return _wallpaper_action(action_name)
	if busy:
		return true
	if box_list != null and box_list.visible:
		return _box_list_action(action_name)
	match action_name:
		&"move_up", &"move_down", &"move_left", &"move_right":
			_move_cursor(action_name)
		PAGE_PREVIOUS:
			TAudio.play_ui(move_sound)
			change_box(box - 1)
		PAGE_NEXT:
			TAudio.play_ui(move_sound)
			change_box(box + 1)
		MODE_ACTION:
			if held.is_empty() and anchor < 0:
				TAudio.play_ui(choose_sound)
				mode = ((mode + 1) % 3) as Mode
				refresh()
		&"menu":
			if held.is_empty():
				TAudio.play_ui(choose_sound)
				show_box_list()
		&"interact":
			TAudio.play_ui(choose_sound)
			press()
		&"cancel":
			if anchor >= 0:
				TAudio.play_ui(cancel_sound)
				anchor = -1
				refresh()
			elif not held.is_empty():
				TAudio.play_ui(cancel_sound)
				_return_held()
			else:
				close()
	return true


func _move_cursor(action_name: StringName) -> void:
	TAudio.play_ui(move_sound)
	match area:
		Area.BOX:
			var column: int = index % COLUMNS
			var row: int = index / COLUMNS
			match action_name:
				&"move_left":
					if column == 0:
						area = Area.PARTY
						index = clampi(row * 6 / 5, 0, 5)
					else:
						index -= 1
				&"move_right":
					index = row * COLUMNS + (column + 1) % COLUMNS
				&"move_up":
					if row == 0:
						area = Area.HEADER
					else:
						index -= COLUMNS
				&"move_down":
					if row == TPokemonBoxes.BOX_SIZE / COLUMNS - 1:
						area = Area.HEADER
					else:
						index += COLUMNS
		Area.PARTY:
			match action_name:
				&"move_up":
					index = posmod(index - 1, 6)
				&"move_down":
					index = posmod(index + 1, 6)
				&"move_right", &"move_left":
					area = Area.BOX
					index = clampi(index * 5 / 6, 0, 4) * COLUMNS
		Area.HEADER:
			match action_name:
				&"move_left":
					change_box(box - 1)
					return
				&"move_right":
					change_box(box + 1)
					return
				&"move_down":
					area = Area.BOX
					index = 0
				&"move_up":
					area = Area.BOX
					index = TPokemonBoxes.BOX_SIZE - COLUMNS
	refresh()


func change_box(to: int) -> void:
	box = posmod(to, TPokemonBoxes.BOX_COUNT)
	anchor = -1
	refresh()


## A: what it does depends on the mode, the slot and what the cursor carries.
func press() -> void:
	if area == Area.HEADER:
		await _box_options()
		return
	if not held.is_empty():
		put_down()
		return
	var pokemon: TPokemon = current()
	match mode:
		Mode.SELECT:
			if pokemon != null:
				await _open_menu(pokemon)
		Mode.MOVE:
			if pokemon != null:
				pick_up()
		Mode.MULTI:
			if area != Area.BOX:
				if pokemon != null:
					pick_up()
			elif anchor < 0:
				anchor = index
				refresh()
			else:
				pick_up_selection()


## Picks up the Pokémon under the cursor (it stays in its slot until it is put down).
func pick_up() -> void:
	var pokemon: TPokemon = current()
	if pokemon == null:
		return
	if area == Area.PARTY and _last_able(pokemon):
		await _say(&"BOX_LAST_POKEMON")
		return
	held = [{"pokemon": pokemon, "area": area, "box": box, "index": index, "offset": Vector2i.ZERO}]
	refresh()


func pick_up_selection() -> void:
	var rect: Rect2i = _selection()
	held.clear()
	for y: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			var slot: int = y * COLUMNS + x
			var pokemon: TPokemon = boxes.at(box, slot)
			if pokemon != null:
				held.append({"pokemon": pokemon, "area": Area.BOX, "box": box, "index": slot, "offset": Vector2i(x, y) - rect.position})
	anchor = -1
	refresh()


## Puts what the cursor carries down on the cursor's slot: one Pokémon changes places with what is
## there; a group needs every slot it covers in this box free (or among its own).
func put_down() -> void:
	if held.size() == 1:
		var from: Dictionary = held[0]
		var target: TPokemon = current()
		if area == Area.PARTY and from["area"] == Area.BOX and target == null and party.is_full():
			await _say(&"BOX_PARTY_FULL")
			return
		if from["area"] == Area.PARTY and area == Area.BOX and target != null and _last_able(from["pokemon"] as TPokemon) and not _can_battle(target):
			await _say(&"BOX_LAST_POKEMON")
			return
		_swap_places(from, target)
		held.clear()
		refresh()
		return
	if area != Area.BOX:
		await _say(&"BOX_GROUP_ONLY_IN_BOX")
		return
	var origin: Vector2i = Vector2i(index % COLUMNS, index / COLUMNS)
	var targets: Array[int] = []
	var own: Dictionary = {}
	for entry: Dictionary in held:
		if int(entry["box"]) == box:
			own[int(entry["index"])] = true
	for entry: Dictionary in held:
		var at: Vector2i = origin + (entry["offset"] as Vector2i)
		if at.x >= COLUMNS or at.y >= TPokemonBoxes.BOX_SIZE / COLUMNS:
			await _say(&"BOX_NO_ROOM")
			return
		var slot: int = at.y * COLUMNS + at.x
		if boxes.at(box, slot) != null and not own.has(slot):
			await _say(&"BOX_NO_ROOM")
			return
		targets.append(slot)
	var moving: Array[TPokemon] = []
	for entry: Dictionary in held:
		moving.append(boxes.take(int(entry["box"]), int(entry["index"])))
	for i: int in moving.size():
		boxes.put(box, targets[i], moving[i])
	held.clear()
	refresh()


## Moves `from`'s Pokémon to the cursor's slot and `target` (what was there) to `from`'s place.
func _swap_places(from: Dictionary, target: TPokemon) -> void:
	var pokemon: TPokemon = from["pokemon"] as TPokemon
	var from_party: bool = from["area"] == Area.PARTY
	if from_party and area == Area.PARTY:
		party.swap(party.index_of(pokemon), mini(index, party.size() - 1))
		party.changed.emit()
		return
	if not from_party and area == Area.BOX:
		boxes.swap(int(from["box"]), int(from["index"]), box, index)
		return
	if from_party:
		var at: int = party.index_of(pokemon)
		boxes.put(box, index, pokemon)
		if target != null:
			party.members[at] = target
		else:
			party.remove(at)
	else:
		boxes.put(int(from["box"]), int(from["index"]), target)
		if target != null and index < party.size():
			party.members[party.index_of(target)] = pokemon
		else:
			party.add(pokemon)
	party.changed.emit()


func _return_held() -> void:
	held.clear()
	refresh()


func _last_able(pokemon: TPokemon) -> bool:
	if party.index_of(pokemon) < 0 or not _can_battle(pokemon):
		return false
	var able: int = 0
	for member: TPokemon in party.members:
		if _can_battle(member):
			able += 1
	return able <= 1


static func _can_battle(pokemon: TPokemon) -> bool:
	return pokemon != null and not pokemon.egg and pokemon.hp > 0


func _in_selection(slot: int) -> bool:
	if anchor < 0 or area != Area.BOX:
		return false
	return _selection().has_point(Vector2i(slot % COLUMNS, slot / COLUMNS))


func _selection() -> Rect2i:
	var a: Vector2i = Vector2i(anchor % COLUMNS, anchor / COLUMNS)
	var b: Vector2i = Vector2i(index % COLUMNS, index / COLUMNS)
	var top_left: Vector2i = Vector2i(mini(a.x, b.x), mini(a.y, b.y))
	return Rect2i(top_left, (a - b).abs() + Vector2i.ONE)


## The red cursor's menu: Move, Summary, Release, Cancel.
func _open_menu(pokemon: TPokemon) -> void:
	var picked: int = await choose([&"BOX_MENU_MOVE", &"BOX_MENU_SUMMARY", &"BOX_MENU_RELEASE", &"BOX_MENU_CANCEL"])
	match picked:
		0:
			pick_up()
		1:
			await _open_summary(pokemon)
		2:
			await _release(pokemon)


## Opens `menu` with `keys` and waits; returns the index picked or -1.
func choose(keys: Array[StringName]) -> int:
	if menu == null:
		return -1
	var items: Array[Dictionary] = []
	for i: int in keys.size():
		items.append({"id": StringName(str(i)), "text": str(keys[i])})
	_picked = -2
	menu.open_menu(items)
	while _picked == -2 and is_inside_tree():
		await get_tree().process_frame
	menu.close_menu()
	return _picked


func _open_summary(pokemon: TPokemon) -> void:
	if not TGameScreens.has(SUMMARY_SCREEN):
		return
	var list: Array = []
	if area == Area.PARTY:
		list = party.members.duplicate()
	else:
		for slot: int in TPokemonBoxes.BOX_SIZE:
			if boxes.at(box, slot) != null:
				list.append(boxes.at(box, slot))
	var screen: TGameScreen = open(SUMMARY_SCREEN, {"pokemon": list, "index": list.find(pokemon)})
	if screen != null:
		await screen.closed
	refresh()


func _release(pokemon: TPokemon) -> void:
	if area == Area.PARTY and _last_able(pokemon):
		await _say(&"BOX_LAST_POKEMON")
		return
	_show_message(tr(&"BOX_RELEASE_ASK").format({"pokemon": pokemon.display_name()}))
	var answer: int = await choose([&"BOX_YES", &"BOX_NO"])
	_hide_message()
	if answer != 0:
		return
	var slot: TBoxSlot = _cursor_control() as TBoxSlot
	var icon: Control = slot.icon if slot != null else null
	busy = true
	if release_cry:
		TBw2Cries.play(pokemon.species)
	await shrink_away(icon)
	if area == Area.BOX:
		boxes.take(box, index)
		refresh()
	await _say_text(tr(&"BOX_RELEASED").format({"pokemon": pokemon.display_name()}))
	await _say_text(tr(&"BOX_BYE_BYE").format({"pokemon": pokemon.display_name()}))
	if area == Area.PARTY:
		party.remove(party.index_of(pokemon))
		party.changed.emit()
	if icon != null:
		icon.scale = Vector2.ONE
		icon.visible = true
	busy = false
	refresh()


## Emerald's release (`sAffineAnim_ReleaseMon_Release`): `icon` shrinks about its centre to
## `release_end_scale` over `release_frames` frames, then hides.
func shrink_away(icon: Control) -> void:
	if icon == null or not is_inside_tree():
		return
	icon.pivot_offset = icon.size / 2.0
	var tween: Tween = create_tween()
	tween.tween_property(icon, ^"scale", Vector2.ONE * release_end_scale, float(release_frames) / 60.0).from(Vector2.ONE)
	await tween.finished
	icon.visible = false


## A on the box's name: rename it or change its wallpaper.
func _box_options() -> void:
	var picked: int = await choose([&"BOX_MENU_RENAME", &"BOX_MENU_WALLPAPER", &"BOX_MENU_CANCEL"])
	if picked == 0 and TGameScreens.has(NAME_SCREEN):
		var screen: TGameScreen = open(NAME_SCREEN, {"prompt": "BOX_RENAME_PROMPT", "max_length": 8, "text": boxes.box_name(box), "remember": "box"})
		if screen != null:
			var written: Variant = await screen.closed
			if written is String and not str(written).strip_edges().is_empty():
				boxes.set_box_name(box, str(written))
	elif picked == 1 and wallpaper_picker != null and wallpaper_picker_grid != null and wallpaper_entry != null:
		await pick_wallpaper()
	elif picked == 1:
		boxes.set_wallpaper(box, boxes.wallpaper(box) + 1)
	refresh()


## Opens the wallpaper picker on the box's wallpaper and waits until A or B closes it.
func pick_wallpaper() -> void:
	for child: Node in wallpaper_picker_grid.get_children():
		wallpaper_picker_grid.remove_child(child)
		child.queue_free()
	for i: int in TPokemonBoxes.WALLPAPER_COUNT:
		var entry: TBoxWallpaperEntry = wallpaper_entry.instantiate() as TBoxWallpaperEntry
		if entry == null:
			return
		wallpaper_picker_grid.add_child(entry)
		entry.show_wallpaper(_wallpaper_picture(i))
	wallpaper_index = boxes.wallpaper(box)
	for item: CanvasItem in hidden_while_picking:
		if item != null:
			item.visible = false
	wallpaper_picker.visible = true
	_picking_wallpaper = true
	_paint_wallpaper_picker()
	while _picking_wallpaper and is_inside_tree():
		await get_tree().process_frame
	wallpaper_picker.visible = false
	for item: CanvasItem in hidden_while_picking:
		if item != null:
			item.visible = true


func _paint_wallpaper_picker() -> void:
	for child: Node in wallpaper_picker_grid.get_children():
		if child is TBoxWallpaperEntry:
			(child as TBoxWallpaperEntry).set_current(child.get_index() == wallpaper_index)
	_show_wallpaper(wallpaper_index)


func _wallpaper_action(action_name: StringName) -> bool:
	var columns: int = maxi(1, wallpaper_picker_grid.columns)
	match action_name:
		&"cancel", &"menu":
			TAudio.play_ui(cancel_sound)
			_picking_wallpaper = false
			_show_wallpaper(boxes.wallpaper(box))
			return true
		&"interact":
			TAudio.play_ui(choose_sound)
			boxes.set_wallpaper(box, wallpaper_index)
			_picking_wallpaper = false
			return true
		&"move_left":
			wallpaper_index -= 1
		&"move_right":
			wallpaper_index += 1
		&"move_up":
			wallpaper_index -= columns
		&"move_down":
			wallpaper_index += columns
		_:
			return true
	TAudio.play_ui(move_sound)
	wallpaper_index = posmod(wallpaper_index, TPokemonBoxes.WALLPAPER_COUNT)
	_paint_wallpaper_picker()
	return true


## X: every box with how many Pokémon it holds; A goes to the one under the cursor.
func show_box_list() -> void:
	if box_list == null or box_list_grid == null:
		return
	for child: Node in box_list_grid.get_children():
		box_list_grid.remove_child(child)
		child.queue_free()
	for i: int in TPokemonBoxes.BOX_COUNT:
		var entry: TBoxListEntry = box_list_entry.instantiate() as TBoxListEntry if box_list_entry != null else null
		if entry != null:
			box_list_grid.add_child(entry)
			entry.show_box(boxes.box_name(i), boxes.count_in(i), TPokemonBoxes.BOX_SIZE)
			continue
		var label: Label = Label.new()
		label.text = "%s\n%d/%d" % [boxes.box_name(i), boxes.count_in(i), TPokemonBoxes.BOX_SIZE]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.add_theme_color_override(&"font_color", box_list_text)
		label.add_theme_color_override(&"font_shadow_color", Color(0, 0, 0, 0.6))
		box_list_grid.add_child(label)
	list_index = box
	box_list.visible = true
	_paint_list()


func _paint_list() -> void:
	for child: Node in box_list_grid.get_children():
		if child is TBoxListEntry:
			(child as TBoxListEntry).set_current(child.get_index() == list_index)
		else:
			(child as CanvasItem).modulate = box_list_cursor if child.get_index() == list_index else Color.WHITE


func _box_list_action(action_name: StringName) -> bool:
	var columns: int = maxi(1, box_list_grid.columns)
	match action_name:
		&"cancel", &"menu":
			TAudio.play_ui(cancel_sound)
			box_list.visible = false
			return true
		&"interact":
			TAudio.play_ui(choose_sound)
			box_list.visible = false
			change_box(list_index)
			return true
		&"move_left":
			list_index -= 1
		&"move_right":
			list_index += 1
		&"move_up":
			list_index -= columns
		&"move_down":
			list_index += columns
		_:
			return true
	TAudio.play_ui(move_sound)
	list_index = posmod(list_index, TPokemonBoxes.BOX_COUNT)
	_paint_list()
	return true


func _say(key: StringName) -> void:
	await _say_text(tr(key))


## Shows `text` in the screen's message box until A or B.
func _say_text(text: String) -> void:
	_show_message(text)
	_message_done = false
	while not _message_done and is_inside_tree():
		await get_tree().process_frame
	_message_done = true
	_hide_message()


func _show_message(text: String) -> void:
	if message_label != null:
		message_label.text = text
	if message_box != null:
		message_box.visible = true


func _hide_message() -> void:
	if message_box != null:
		message_box.visible = false


func _connect_touch(button: BaseButton, action_name: StringName) -> void:
	if button != null:
		button.pressed.connect(_action.bind(action_name))


## The box's name touched: its options, as A on it.
func _on_header_touched() -> void:
	if not _at_rest():
		return
	area = Area.HEADER
	refresh()
	TAudio.play_ui(choose_sound)
	press()


## Nothing open over the box (no message, menu, list or picker) and nothing running.
func _at_rest() -> bool:
	return _message_done and not busy and not _picking_wallpaper and (menu == null or not menu.is_open()) and (box_list == null or not box_list.visible)


func _input(event: InputEvent) -> void:
	if is_closing or not is_top():
		return
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		if _on_a_button(button.position):
			_touch_down = false
			return
		if button.pressed:
			_touch_down = true
			touch_press(button.position)
		elif _touch_down:
			_touch_down = false
			touch_release(button.position)
		get_viewport().set_input_as_handled()
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null and _touch_down and _grab != Grab.NONE:
		touch_drag(motion.position)


## Whether `point` is on a button of the screen (or of the open menu): those take the touch themselves.
## While a list, the picker or a message is open only the back button does; a tap elsewhere is the
## overlay's.
func _on_a_button(point: Vector2) -> bool:
	if menu != null and menu.is_open():
		return _rect_of(menu).has_point(point)
	var buttons: Array[BaseButton] = [back_button]
	if _at_rest():
		buttons.append_array([mode_button, list_button, previous_button, next_button, header_button])
	for button: BaseButton in buttons:
		if button != null and button.is_visible_in_tree() and _rect_of(button).has_point(point):
			return true
	return false


func _rect_of(control: Control) -> Rect2:
	return control.get_global_rect()


## The slot under `point`: {area, index}, or an empty Dictionary.
func slot_at(point: Vector2) -> Dictionary:
	for slot: int in box_slots.size():
		if box_slots[slot].is_visible_in_tree() and _rect_of(box_slots[slot]).has_point(point):
			return {"area": Area.BOX, "index": slot}
	for slot: int in party_slots.size():
		if party_slots[slot].is_visible_in_tree() and _rect_of(party_slots[slot]).has_point(point):
			return {"area": Area.PARTY, "index": slot}
	return {}


func _child_at(grid: Container, point: Vector2) -> int:
	if grid == null:
		return -1
	for child: Node in grid.get_children():
		var control: Control = child as Control
		if control != null and control.is_visible_in_tree() and _rect_of(control).has_point(point):
			return control.get_index()
	return -1


## A finger (or the mouse) goes down on the screen: in the blue mode on a Pokémon it lifts it, in the
## green mode on the box it marks the rectangle's first corner.
func touch_press(point: Vector2) -> void:
	_grab = Grab.NONE
	if not _at_rest() or not held.is_empty() or anchor >= 0:
		return
	var target: Dictionary = slot_at(point)
	if target.is_empty():
		return
	var to_area: Area = target["area"] as Area
	var to_index: int = int(target["index"])
	if mode == Mode.MULTI and to_area == Area.BOX:
		_put_cursor(to_area, to_index)
		anchor = index
		_grab = Grab.ANCHORED
		refresh()
		TAudio.play_ui(choose_sound)
	elif mode != Mode.SELECT:
		_put_cursor(to_area, to_index)
		if current() == null:
			refresh()
			return
		pick_up()
		if not held.is_empty():
			_grab = Grab.PICKED
			_grab_area = area
			_grab_index = index
			TAudio.play_ui(choose_sound)


## The finger moves while it holds something: the cursor (and what it carries, or the rectangle)
## follows it.
func touch_drag(point: Vector2) -> void:
	var target: Dictionary = slot_at(point)
	if target.is_empty():
		return
	var to_area: Area = target["area"] as Area
	if _grab == Grab.ANCHORED and to_area != Area.BOX:
		return
	if to_area == area and int(target["index"]) == index:
		return
	_put_cursor(to_area, int(target["index"]))
	refresh()
	TAudio.play_ui(move_sound)


## The finger lifts: it ends a drag, or it is a tap (what A, or B outside a list, does there).
func touch_release(point: Vector2) -> void:
	var grab: Grab = _grab
	_grab = Grab.NONE
	if not _message_done:
		_message_done = true
		return
	if menu != null and menu.is_open():
		menu.cancelled.emit()
		return
	if _picking_wallpaper:
		var entry: int = _child_at(wallpaper_picker_grid, point)
		if entry == wallpaper_index:
			_wallpaper_action(&"interact")
		elif entry >= 0:
			wallpaper_index = entry
			TAudio.play_ui(move_sound)
			_paint_wallpaper_picker()
		elif not _rect_of(wallpaper_picker_grid).has_point(point):
			_wallpaper_action(&"cancel")
		return
	if busy:
		return
	if box_list != null and box_list.visible:
		var entry: int = _child_at(box_list_grid, point)
		if entry >= 0:
			list_index = entry
			_box_list_action(&"interact")
		elif not _rect_of(box_list_grid).has_point(point):
			_box_list_action(&"cancel")
		return
	var target: Dictionary = slot_at(point)
	if grab == Grab.PICKED:
		if not target.is_empty() and (target["area"] != _grab_area or int(target["index"]) != _grab_index):
			_put_cursor(target["area"] as Area, int(target["index"]))
			TAudio.play_ui(choose_sound)
			put_down()
		return
	if grab == Grab.ANCHORED:
		if index != anchor:
			TAudio.play_ui(choose_sound)
			pick_up_selection()
		return
	if target.is_empty():
		return
	_put_cursor(target["area"] as Area, int(target["index"]))
	refresh()
	TAudio.play_ui(choose_sound)
	press()


func _put_cursor(to_area: Area, to_index: int) -> void:
	area = to_area
	index = to_index
