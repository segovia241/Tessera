class_name TBw2ChallengeScreen
extends TGameScreen
## The rules of a new game (Nuzlocke, randomizer, level caps), chosen before it starts: one tab per
## flag section of `sections`, one row (`row_scene`) per rule of the tab, the rule's text under the
## cursor and a summary of every tab. Up and down move the cursor, left and right change the tab, the
## confirm button changes the rule's value (a switch turns over, a choice or a number goes to its next
## value: a number's `presets` when it has them), cancel goes back to `back_screen`, and the pause
## button (Start) begins the game: every screen closes and `next_screen` opens (the game's opening).
## A game makes it its New Game step by naming its id in `tessera/game/start` (after `TSave.new_game`,
## so the values chosen are the new save's). The design is the scene's; the script fills the nodes it
## is given and skips the ones left empty.

## The flag sections shown, one per tab, in order.
@export var sections: PackedStringArray = ["BW2_FLAGS_SECTION_NUZLOCKE", "BW2_FLAGS_SECTION_RANDOMIZER", "BW2_FLAGS_SECTION_LEVEL_CAP"]
## Flags of those sections left out (values the game sets as it goes).
@export var hidden_flags: PackedStringArray = ["VAR_LEVEL_CAP", "VAR_RANDOMIZER_SEED"]
## The tabs, one per section in order (scenes placed in the screen's scene); a tab past the sections
## is hidden.
@export var tabs: Array[TBw2ChallengeTab] = []
## Where the rows go; what it holds in the scene (sample rows) is removed when the screen opens.
@export var rows: Container
@export var row_scene: PackedScene
@export var heading_label: Label
@export var info_label: Label
@export var summary_label: Label
@export var on_key: String = "KURONIA_CHALLENGE_ON"
@export var off_key: String = "KURONIA_CHALLENGE_OFF"
## A number flag shown with a text at 0 (the randomizer's Pokédex limit: every species).
@export var zero_keys: Dictionary[String, String] = {"VAR_RANDOMIZER_MAX_DEX": "BW2_CHALLENGE_ALL_SPECIES"}
@export var summary_on_key: String = "BW2_CHALLENGE_SUMMARY_ON"
@export var summary_off_key: String = "BW2_CHALLENGE_SUMMARY_OFF"
## A section on whose other rules are not switches (the level cap).
@export var summary_on_only_key: String = "BW2_CHALLENGE_SUMMARY_ON_ONLY"
@export var next_screen: StringName = &"bw2_intro"
@export var back_screen: StringName = &"title"
@export_group("Sounds")
@export var move_sound: AudioStream
@export var change_sound: AudioStream
@export_group("")

var tab: int = 0
var cursor: int = 0
var row_nodes: Array[TBw2ChallengeRow] = []
var _player: AudioStreamPlayer = null


func _opened() -> void:
	show_tab(0)


func _action(action_name: StringName) -> bool:
	match action_name:
		&"move_up":
			move_cursor(-1)
		&"move_down":
			move_cursor(1)
		&"move_left":
			show_tab(posmod(tab - 1, sections.size()))
			_play(move_sound)
		&"move_right":
			show_tab(posmod(tab + 1, sections.size()))
			_play(move_sound)
		&"interact":
			change_value()
		&"cancel":
			go_back()
		&"pause", &"menu":
			begin()
		_:
			return super._action(action_name)
	return true


## The rules of `section` that are shown.
func rules_of(section: String) -> Array[TGameFlags.Definition]:
	var list: Array[TGameFlags.Definition] = []
	for item: TGameFlags.Definition in TGameFlags.in_section(section):
		if not hidden_flags.has(String(item.name)):
			list.append(item)
	return list


func show_tab(index: int) -> void:
	if sections.is_empty():
		return
	tab = clampi(index, 0, sections.size() - 1)
	cursor = 0
	for i: int in tabs.size():
		var tab_node: TBw2ChallengeTab = tabs[i]
		if tab_node == null:
			continue
		tab_node.visible = i < sections.size()
		if i < sections.size():
			tab_node.show_section(tr(sections[i]))
		tab_node.set_selected(i == tab)
	_build_rows()
	refresh()


func _build_rows() -> void:
	row_nodes.clear()
	if rows == null:
		return
	for child: Node in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	if row_scene == null:
		return
	for item: TGameFlags.Definition in rules_of(sections[tab]):
		var row: TBw2ChallengeRow = row_scene.instantiate() as TBw2ChallengeRow
		if row == null:
			continue
		row.flag_name = item.name
		rows.add_child(row)
		row_nodes.append(row)


## Shows every value, the cursor, the rule's text and the summary again.
func refresh() -> void:
	var list: Array[TGameFlags.Definition] = rules_of(sections[tab]) if not sections.is_empty() else ([] as Array[TGameFlags.Definition])
	for i: int in mini(row_nodes.size(), list.size()):
		var state: int = -1
		if list[i].kind == TGameFlags.Kind.SWITCH:
			state = 1 if TGameFlags.flag(list[i].name) else 0
		row_nodes[i].show_rule(tr(list[i].label_key), value_text(list[i]), state)
		row_nodes[i].set_selected(i == cursor)
	var current: TGameFlags.Definition = list[cursor] if cursor < list.size() else null
	if heading_label != null:
		heading_label.text = tr(current.label_key) if current != null else ""
	if info_label != null:
		info_label.text = tr(current.description_key) if current != null and not current.description_key.is_empty() else ""
	if summary_label != null:
		summary_label.text = summary()


func value_text(item: TGameFlags.Definition) -> String:
	var shown: Variant = TGameFlags.value(item.name, item.kind)
	if item.kind == TGameFlags.Kind.SWITCH:
		return tr(on_key if bool(shown) else off_key)
	if item.kind == TGameFlags.Kind.NUMBER and int(shown) == 0 and zero_keys.has(String(item.name)):
		return tr(zero_keys[String(item.name)])
	return TGameFlags.format_value(item, shown)


## One line per section: off, on, or how many of its rules are on.
func summary() -> String:
	var lines: PackedStringArray = PackedStringArray()
	for section: String in sections:
		var list: Array[TGameFlags.Definition] = rules_of(section)
		if list.is_empty():
			continue
		var mode: TGameFlags.Definition = list[0]
		if mode.kind == TGameFlags.Kind.SWITCH and not TGameFlags.flag(mode.name):
			lines.append(tr(summary_off_key).format({"section": tr(section)}))
			continue
		var on: int = 0
		var total: int = 0
		for i: int in range(1, list.size()):
			if list[i].kind == TGameFlags.Kind.SWITCH:
				total += 1
				on += 1 if TGameFlags.flag(list[i].name) else 0
		var key: String = summary_on_key if total > 0 else summary_on_only_key
		lines.append(tr(key).format({"section": tr(section), "on": on, "total": total}))
	return "\n".join(lines)


func move_cursor(step: int) -> void:
	if row_nodes.is_empty():
		return
	cursor = posmod(cursor + step, row_nodes.size())
	_play(move_sound)
	refresh()


## The rule under the cursor goes to its next value.
func change_value() -> void:
	var list: Array[TGameFlags.Definition] = rules_of(sections[tab]) if not sections.is_empty() else ([] as Array[TGameFlags.Definition])
	if cursor >= list.size():
		return
	var item: TGameFlags.Definition = list[cursor]
	TGameFlags.set_value(item.name, next_value(item), item.kind)
	_play(change_sound)
	refresh()


static func next_value(item: TGameFlags.Definition) -> Variant:
	var current: Variant = TGameFlags.value(item.name, item.kind)
	match item.kind:
		TGameFlags.Kind.SWITCH:
			return not bool(current)
		TGameFlags.Kind.CHOICE:
			var values: Array[int] = []
			for choice: TGameFlags.Choice in item.choices:
				values.append(choice.value)
			var at: int = values.find(int(current))
			return values[(at + 1) % values.size()] if not values.is_empty() else current
		TGameFlags.Kind.NUMBER:
			if not item.presets.is_empty():
				var at: int = item.presets.find(int(current))
				return item.presets[(at + 1) % item.presets.size()]
			var stepped: int = int(current) + item.step
			return item.min_value if stepped > item.max_value else stepped
	return current


func go_back() -> void:
	var tree: SceneTree = get_tree()
	TGameScreens.close_all()
	if TGameScreens.has(back_screen):
		TGameScreens.open(tree, back_screen)


## Starts the game with the rules chosen.
func begin() -> void:
	var tree: SceneTree = get_tree()
	TGameScreens.close_all()
	if TGameScreens.has(next_screen):
		TGameScreens.open(tree, next_screen)


func _play(stream: AudioStream) -> void:
	if stream == null:
		return
	if _player == null:
		_player = AudioStreamPlayer.new()
		_player.bus = &"SFX" if AudioServer.get_bus_index(&"SFX") >= 0 else &"Master"
		add_child(_player)
	_player.stream = stream
	_player.play()
