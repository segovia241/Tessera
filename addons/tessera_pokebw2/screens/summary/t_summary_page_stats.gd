class_name TSummaryPageStats
extends TSummaryPage
## The stats page: the six stats around the radar chart, the experience and its bar. Menu (X), or
## a click on `view_button`, changes what the chart and the numbers show: stats, IVs with the
## Judge's rating, EVs.

@export var hexagon: TSummaryHexagon
@export var stats: Array[TSummaryStat] = []
## Says which view is shown.
@export var view_label: Label
@export var view_button: BaseButton
@export var view_keys: PackedStringArray = ["SUMMARY_VIEW_STATS", "SUMMARY_VIEW_IVS", "SUMMARY_VIEW_EVS"]

var view: TSummaryStat.View = TSummaryStat.View.STATS


func _ready() -> void:
	if view_button != null:
		view_button.pressed.connect(cycle_view)


func _shown() -> void:
	if pokemon == null:
		return
	var values: Dictionary[String, float] = {}
	var top: float = 1.0
	for part: TSummaryStat in stats:
		if part == null:
			continue
		part.show_view(pokemon, view)
	for id: String in TPokemon.STATS:
		var amount: float = 0.0
		if view == TSummaryStat.View.IVS:
			amount = float(pokemon.ivs.get(id, 0))
			top = float(TPokemon.MAX_IV)
		elif view == TSummaryStat.View.EVS:
			amount = float(pokemon.evs.get(id, 0))
			top = float(TPokemon.MAX_EV)
		else:
			amount = float(pokemon.stat(id))
			top = maxf(top, amount)
		values[id] = amount
	if hexagon != null:
		hexagon.show_values(values, top)
	if view_label != null and int(view) < view_keys.size():
		view_label.text = view_keys[int(view)]


func cycle_view() -> void:
	view = ((int(view) + 1) % 3) as TSummaryStat.View
	_shown()
	action_done.emit(&"stats_view", int(view))


func overview_action(action: StringName) -> bool:
	if action == &"menu":
		cycle_view()
		return true
	return false
