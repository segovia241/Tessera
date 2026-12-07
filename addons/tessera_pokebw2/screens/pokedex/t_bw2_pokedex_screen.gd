class_name TBw2PokedexScreen
extends TGameScreen
## The Pokédex (screen id `pokedex`): the National list (`TBw2DexList`) with what the player's record
## (`TBw2Pokedex`) knows of each species, and the selected one's entry beside it. A species never seen
## shows its number only; a seen one its icon, name, picture and types; a caught one also its
## category, height, weight and text, as Black 2 / White 2 (`zukan_list`, `zukan_info`) keep the
## entry for the species caught.
##
## Up and down move (holding them scrolls), left and right change the filter (all, seen, caught),
## A asks for the species' details (`details_requested`; the details view is not made yet), X plays the
## cry, B closes. By touch: a row selects it (again: the cry), a tab changes the filter,
## `back_button` closes. The design is the scene's; the script fills the nodes it is given and skips
## the ones left empty. Sounds, on the UI bus: `move_sound` when the cursor or the filter changes (keys,
## a row or a tab touched), `choose_sound` when A asks for the details, the screen's `close_sound`
## when it closes.

## Emitted when the player asks for the selected species' details (`details_action`): the details view
## is a later block; nothing listens yet.
signal details_requested(species_id: String)

## The game actions that ask for the details (A) and play the cry (X).
@export var details_action: StringName = &"interact"
@export var cry_action: StringName = &"menu"
## Where the rows go; what it holds in the scene (sample rows) is replaced when the screen opens.
@export var rows: Container
@export var row_scene: PackedScene
@export var visible_rows: int = 9
## The record against the National Pokédex: "{seen}", "{caught}" and "{total}" (its species).
@export var count_label: Label
@export var count_key: String = "BW2_DEX_COUNT"
## The filter tabs, in the order of `filter_keys` (all, seen, caught), and their touch buttons.
@export var tabs: Array[TBw2ChallengeTab] = []
@export var tab_buttons: Array[BaseButton] = []
@export var filter_keys: PackedStringArray = ["BW2_DEX_FILTER_ALL", "BW2_DEX_FILTER_SEEN", "BW2_DEX_FILTER_CAUGHT"]
## Shown while there are species above or below the rows in view.
@export var more_above: CanvasItem
@export var more_below: CanvasItem
## Shown instead of the rows when the filter keeps no species.
@export var empty_label: Label
@export var back_button: BaseButton
@export_group("Entry")
## The selected species' front sprite (`TPokemonPicture` of kind FRONT).
@export var picture: TPokemonPicture
@export var number_label: Label
@export var number_format: String = "Nº %03d"
@export var name_label: Label
@export var category_label: Label
@export var type_badges: Array[TPokemonBadge] = []
## Another way to show the types: an icon (from `type_textures`, by type id) and a name (the key
## `type_key_prefix` + the type in capitals, "BATTLE_TYPE_GRASS") per type.
@export var type_icons: Array[TextureRect] = []
@export var type_labels: Array[Label] = []
@export var type_textures: TPartyTextureSet
@export var type_key_prefix: String = "BATTLE_TYPE_"
## The species' footprint (`<dir>/<species id>.png`, the first folder that has it), as Black 2 / White
## 2's entry shows it; hidden when there is none.
@export var footprint: TextureRect
## Shown only while there is a footprint to show (its box).
@export var footprint_part: CanvasItem
@export var footprint_dirs: PackedStringArray = ["res://assets/bw2/pokemon/footprints", "res://templates/pokebw2/assets/bw2/pokemon/footprints"]
@export var height_label: Label
@export var height_key: String = "BW2_DEX_HEIGHT_VALUE"
@export var weight_label: Label
@export var weight_key: String = "BW2_DEX_WEIGHT_VALUE"
@export var text_label: Label
## Shown for a species never seen (with its "?" picture), a seen one and a caught one: the parts of
## the entry each shows.
@export var unknown_part: CanvasItem
@export var seen_part: CanvasItem
@export var caught_part: CanvasItem
## Shown for a species seen and not caught (what it lacks: "catch it to read its entry").
@export var seen_only_part: CanvasItem
## Shown for a species seen or caught, hidden for one never seen (the text's band).
@export var known_part: CanvasItem
## The entry's whole group and how far it moves for a species never seen, whose entry is shorter
## (no text band), so it stays in the middle of its space.
@export var entry_part: Control
@export var unknown_entry_offset: Vector2 = Vector2.ZERO
@export_group("Sounds")
@export var move_sound: AudioStream
@export var choose_sound: AudioStream
@export_group("")

var species: Array[Dictionary] = []
var filter: int = TBw2DexList.ALL
var selected: int = 0
var first: int = 0
var row_nodes: Array[TBw2DexRow] = []
var _entry_home: Vector2 = Vector2.ZERO


func _opened() -> void:
	if entry_part != null:
		_entry_home = entry_part.position
	if back_button != null and not back_button.pressed.is_connected(close):
		back_button.pressed.connect(close)
	for i: int in tab_buttons.size():
		var tab_button: BaseButton = tab_buttons[i]
		if tab_button != null and not tab_button.pressed.is_connected(set_filter):
			tab_button.pressed.connect(_on_tab_pressed.bind(i))
	_build_rows()
	set_filter(int(args.get("filter", TBw2DexList.ALL)))


func _action(action_name: StringName) -> bool:
	match action_name:
		&"move_up":
			move(-1)
			return true
		&"move_down":
			move(1)
			return true
		&"move_left":
			change_filter(wrapi(filter - 1, 0, filter_keys.size()))
			return true
		&"move_right":
			change_filter(wrapi(filter + 1, 0, filter_keys.size()))
			return true
	if action_name == details_action:
		if selected < species.size():
			_play(choose_sound)
			details_requested.emit(str(species[selected].get("id", "")))
		return true
	if action_name == cry_action:
		play_cry()
		return true
	return super._action(action_name)


## Keeps the species `value` (`TBw2DexList.ALL`, `SEEN`, `CAUGHT`) lets through and selects the first.
func set_filter(value: int) -> void:
	filter = clampi(value, 0, maxi(0, filter_keys.size() - 1))
	species = TBw2DexList.filtered(TBw2DexList.national(), TBw2Pokedex.shared(), filter)
	for i: int in tabs.size():
		if tabs[i] != null:
			tabs[i].show_section(tr(filter_keys[i]) if i < filter_keys.size() else "")
			tabs[i].set_selected(i == filter)
	select(0)


## `set_filter` as the player does it: with its sound when the filter changes.
func change_filter(value: int) -> void:
	var before: int = filter
	set_filter(value)
	if filter != before:
		_play(move_sound)


func move(step: int) -> void:
	var before: int = selected
	select(selected + step)
	if selected != before:
		_play(move_sound)


## Selects the species at `index` of the filtered list, scrolling the rows to keep it in view.
func select(index: int) -> void:
	selected = clampi(index, 0, maxi(0, species.size() - 1))
	if selected < first:
		first = selected
	elif selected >= first + row_nodes.size():
		first = selected - row_nodes.size() + 1
	first = clampi(first, 0, maxi(0, species.size() - row_nodes.size()))
	_fill_rows()
	_fill_entry()


func play_cry() -> void:
	if selected < species.size() and TBw2Pokedex.shared().is_seen(str(species[selected].get("id", ""))):
		TBw2Cries.play(str(species[selected].get("id", "")))


func _build_rows() -> void:
	row_nodes.clear()
	if rows == null:
		return
	for child: Node in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	if row_scene == null:
		return
	for i: int in visible_rows:
		var row: TBw2DexRow = row_scene.instantiate() as TBw2DexRow
		if row != null:
			rows.add_child(row)
			row.chosen.connect(_on_row_chosen)
			row_nodes.append(row)


func _fill_rows() -> void:
	var dex: TBw2Pokedex = TBw2Pokedex.shared()
	for i: int in row_nodes.size():
		var index: int = first + i
		var row: TBw2DexRow = row_nodes[i]
		row.visible = index < species.size()
		if not row.visible:
			continue
		var item: Dictionary = species[index]
		row.show_species(item, TBw2DexList.state_of(dex, str(item.get("id", ""))))
		row.set_selected(index == selected)
	if more_above != null:
		more_above.visible = first > 0
	if more_below != null:
		more_below.visible = first + row_nodes.size() < species.size()
	if empty_label != null:
		empty_label.visible = species.is_empty()
	if count_label != null:
		count_label.text = tr(count_key).format({"seen": dex.seen_count(), "caught": dex.caught_count(),
				"total": TBw2DexList.national().size()})


func _fill_entry() -> void:
	var has_one: bool = selected < species.size()
	var item: Dictionary = species[selected] if has_one else {}
	var id: String = str(item.get("id", ""))
	var state: int = TBw2DexList.state_of(TBw2Pokedex.shared(), id) if has_one else TBw2DexList.UNKNOWN
	var known: bool = state != TBw2DexList.UNKNOWN
	if unknown_part != null:
		unknown_part.visible = has_one and not known
	if seen_part != null:
		seen_part.visible = known
	if caught_part != null:
		caught_part.visible = state == TBw2DexList.STATE_CAUGHT
	if seen_only_part != null:
		seen_only_part.visible = state == TBw2DexList.STATE_SEEN
	if known_part != null:
		known_part.visible = known
	if entry_part != null:
		entry_part.position = _entry_home + (unknown_entry_offset if has_one and not known else Vector2.ZERO)
	if number_label != null:
		number_label.text = number_format % int(item.get("num", 0)) if has_one else ""
	if name_label != null:
		name_label.text = str(item.get("name", "")) if known else tr(&"BW2_DEX_UNKNOWN_NAME")
	if picture != null:
		picture.visible = known
		if known:
			picture.show_species(id)
		else:
			picture.clear()
	var entry_types: PackedStringArray = PackedStringArray()
	var battle_species: BattleSpecies = BattleDex.get_species(id) if known else null
	if battle_species != null:
		for battle_type: BattleType in battle_species.types:
			entry_types.append(String(battle_type.get_id()))
	for i: int in type_badges.size():
		if type_badges[i] != null:
			type_badges[i].visible = i < entry_types.size()
			if i < entry_types.size():
				type_badges[i].show_type(entry_types[i])
	for i: int in maxi(type_icons.size(), type_labels.size()):
		var shown: bool = i < entry_types.size()
		if i < type_icons.size() and type_icons[i] != null:
			type_icons[i].visible = shown
			type_icons[i].texture = type_textures.find(entry_types[i]) if shown and type_textures != null else null
		if i < type_labels.size() and type_labels[i] != null:
			type_labels[i].visible = shown
			type_labels[i].text = tr(type_key_prefix + entry_types[i].to_upper()) if shown else ""
	if footprint != null:
		footprint.texture = _footprint(id) if known else null
		footprint.visible = footprint.texture != null and footprint.texture.get_image() != null and not footprint.texture.get_image().is_invisible()
	if footprint_part != null:
		footprint_part.visible = footprint != null and footprint.visible
	var entry: Dictionary = TBw2DexList.entry(id) if state == TBw2DexList.STATE_CAUGHT else {}
	if category_label != null:
		category_label.text = TBw2DexList.localized(entry.get("category", ""))
	if text_label != null:
		text_label.text = TBw2DexList.localized(entry.get("text", "")).replace("\n", " ")
	var height: float = float(entry.get("height", battle_species.height_m if battle_species != null else 0.0))
	var weight: float = float(entry.get("weight", battle_species.weight_kg if battle_species != null else 0.0))
	if height_label != null:
		height_label.text = tr(height_key).format({"value": _decimal(height)})
	if weight_label != null:
		weight_label.text = tr(weight_key).format({"value": _decimal(weight)})


func _footprint(id: String) -> Texture2D:
	var file: String = TSpeciesSheets.sprite_id(id) + ".png"
	for dir: String in footprint_dirs:
		if ResourceLoader.exists(dir.path_join(file)):
			return load(dir.path_join(file)) as Texture2D
	return null


## `value` with one decimal and the language's decimal mark ("0,7" in Spanish).
func _decimal(value: float) -> String:
	var text: String = "%.1f" % value
	return text.replace(".", ",") if TranslationServer.get_locale().begins_with("es") else text


func _on_row_chosen(row: TBw2DexRow) -> void:
	var index: int = first + row_nodes.find(row)
	if index == selected:
		play_cry()
		return
	select(index)
	_play(move_sound)


func _on_tab_pressed(index: int) -> void:
	if is_top() and not is_closing:
		change_filter(index)


func _play(stream: AudioStream) -> void:
	TAudio.play_ui(stream)
