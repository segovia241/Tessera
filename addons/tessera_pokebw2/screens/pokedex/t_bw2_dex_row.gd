class_name TBw2DexRow
extends Control
## One species of the Pokédex list (`TBw2PokedexScreen`): its number, its menu icon and its name, as
## the scene draws a species never seen (`unknown_mark`), seen (`known_mark`) and caught (`known_mark`
## and `caught_marks`), and while it is the selected one (`selected_marks`, else `normal_marks`):
## Black 2 / White 2's rows (`zukan_list`, screens 068 caught, 069 seen, 070 not seen) are a plate per
## state, and the cursor's row the same plate in other colours. A touch on `button` emits `chosen`.

signal chosen(row: TBw2DexRow)

## Every label that shows the number ("001"), one per look or one for all.
@export var number_labels: Array[Label] = []
@export var name_label: Label
@export var picture: TPokemonPicture
@export var unknown_mark: CanvasItem
@export var known_mark: CanvasItem
## Shown for a caught species (one per look: the plate and the selected plate).
@export var caught_marks: Array[CanvasItem] = []
## Shown while the row is the selected one, and while it is not.
@export var selected_marks: Array[CanvasItem] = []
@export var normal_marks: Array[CanvasItem] = []
@export var button: BaseButton
## The icon's colour for a species seen and not caught (a dark silhouette); a caught one is shown in
## its own colours, one never seen has no icon.
@export var seen_icon_modulate: Color = Color(0.11, 0.14, 0.18, 1)
## Instead, a material for the icon of a species seen and not caught (a flat colour silhouette, as
## `res://addons/tessera_pokebw2/battle/scene/effects/silhouette.gdshader` makes, for a plate the dark
## one would not show on); with it `seen_icon_modulate` is not used.
@export var seen_icon_material: Material
## How the number is written.
@export var number_format: String = "%03d"

var species_id: String = ""


func _ready() -> void:
	if button != null and not button.pressed.is_connected(_on_pressed):
		button.pressed.connect(_on_pressed)


## Shows species `item` ({num, id, name}) as `state` says (`TBw2DexList.UNKNOWN`, `STATE_SEEN`,
## `STATE_CAUGHT`).
func show_species(item: Dictionary, state: int) -> void:
	species_id = str(item.get("id", ""))
	for label: Label in number_labels:
		if label != null:
			label.text = number_format % int(item.get("num", 0))
	var known: bool = state != TBw2DexList.UNKNOWN
	if name_label != null:
		name_label.text = str(item.get("name", "")) if known else ""
	if unknown_mark != null:
		unknown_mark.visible = not known
	if known_mark != null:
		known_mark.visible = known
	for mark: CanvasItem in caught_marks:
		if mark != null:
			mark.visible = state == TBw2DexList.STATE_CAUGHT
	if picture != null:
		picture.visible = known
		var seen: bool = state == TBw2DexList.STATE_SEEN
		picture.modulate = seen_icon_modulate if seen and seen_icon_material == null else Color.WHITE
		if picture.icon_rect != null:
			picture.icon_rect.material = seen_icon_material if seen else null
		if known:
			picture.show_species(species_id)
		else:
			picture.clear()


func set_selected(value: bool) -> void:
	for mark: CanvasItem in selected_marks:
		if mark != null:
			mark.visible = value
	for mark: CanvasItem in normal_marks:
		if mark != null:
			mark.visible = not value


func _on_pressed() -> void:
	chosen.emit(self)
