class_name TBw2LevelUpWindow
extends Control
## The window that shows a Pokémon's stats as it grows a level, as Black 2 / White 2 (`btlv_scu.c`'s
## statWin in a battle, `PokeList_UpdateLevelUp` with a Rare Candy): first what each stat gained
## ("+3"), at a press the new stats, at another press it closes; each press plays `advance_sound`
## (SEQ_SE_MESSAGE). The scene is the design: the frame and one row per stat, in the order HP,
## Attack, Defense, Sp. Atk, Sp. Def, Speed; the script only writes `value_labels`.

signal pressed

const SCENE: String = "res://addons/tessera_pokebw2/battle/scene/level_up_window.tscn"
const GAIN_FORMAT: String = "+%d"

@export var value_labels: Array[Label] = []
@export var advance_sound: AudioStream


## Shows the window in `parent` at `at` with the gains from `before` to `after` (stats by id, as
## `TPokemon.stats`), then the new stats, waiting for a press each time, and frees it.
static func run(parent: Node, at: Vector2, before: Dictionary[String, int], after: Dictionary[String, int]) -> void:
	var window: TBw2LevelUpWindow = (load(SCENE) as PackedScene).instantiate() as TBw2LevelUpWindow
	if window == null or parent == null:
		return
	parent.add_child(window)
	window.position = at
	var gains: PackedStringArray = PackedStringArray()
	var totals: PackedStringArray = PackedStringArray()
	for stat: String in TPokemon.STATS:
		gains.append(GAIN_FORMAT % (int(after.get(stat, 0)) - int(before.get(stat, 0))))
		totals.append(str(int(after.get(stat, 0))))
	window.show_values(gains)
	await window.pressed
	window.show_values(totals)
	await window.pressed
	window.queue_free()


func show_values(texts: PackedStringArray) -> void:
	for i: int in mini(value_labels.size(), texts.size()):
		if value_labels[i] != null:
			value_labels[i].text = texts[i]


func _input(event: InputEvent) -> void:
	var touched: bool = (event is InputEventMouseButton and (event as InputEventMouseButton).pressed) or (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed)
	if not touched and not TGameInput.is_event_pressed(&"interact", event) and not TGameInput.is_event_pressed(&"cancel", event):
		return
	get_viewport().set_input_as_handled()
	TAudio.play_ui(advance_sound)
	pressed.emit()
