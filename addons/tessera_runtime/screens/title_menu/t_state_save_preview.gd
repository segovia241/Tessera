class_name TStateSavePreview
extends Control
## What every save shows before it is loaded (`TSavePreviews`, id `tessera.state`): the player's
## name, the place, the play time and the player's sprite, read from the summary of `TGameState`.
## Every node is optional.
@warning_ignore_start("integer_division")

const PREVIEW_ID: StringName = &"tessera.state"
const SHEET_COLUMNS: int = 3

## Shows the player's name.
@export var name_label: Label
## Shows the name of the place the game was saved in. Hidden when the save has none.
@export var place_label: Label
## Shows the play time as hours and minutes.
@export var time_label: Label
## Shows the standing frame of the player's character sheet.
@export var picture: TextureRect
## The name shown when the save has no player name (a translation key).
@export var unnamed_key: String = "SAVE_PREVIEW_UNNAMED"
## Other previews inside this one, shown the same save (the money and the Pokédex in one row with
## the play time).
@export var inner_previews: Array[Node] = []

var summary: Dictionary = {}


func show_save(slot_info: Dictionary) -> void:
	for inner: Node in inner_previews:
		if inner != null and inner.has_method(&"show_save"):
			inner.call(&"show_save", slot_info)
	summary = summary_of(slot_info)
	var player_name: String = str(summary.get("name", ""))
	if name_label != null:
		name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED if not player_name.is_empty() else Node.AUTO_TRANSLATE_MODE_INHERIT
		name_label.text = player_name if not player_name.is_empty() else unnamed_key
	var place: String = str(summary.get("place", ""))
	if place_label != null:
		place_label.text = place
		place_label.visible = not place.is_empty()
	if time_label != null:
		time_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		time_label.text = time_text(int(summary.get("playtime_ms", 0)))
	if picture != null:
		picture.texture = standing_frame(str(summary.get("sheet", "")))


## The summary of the game state in a `TSave.slot_info()` (empty when there is none).
static func summary_of(slot_info: Dictionary) -> Dictionary:
	var sections: Variant = slot_info.get("sections")
	if not sections is Dictionary:
		return {}
	var found: Variant = (sections as Dictionary).get(TGameState.ID, (sections as Dictionary).get(String(TGameState.ID)))
	return found as Dictionary if found is Dictionary else {}


## Play time as `H:MM`.
static func time_text(ms: int) -> String:
	var minutes: int = maxi(ms, 0) / 60000
	return "%d:%02d" % [minutes / 60, minutes % 60]


## The frame of a character sheet that faces down standing still; null when the sheet is missing.
static func standing_frame(sheet_path: String) -> Texture2D:
	if sheet_path.is_empty() or not ResourceLoader.exists(sheet_path):
		return null
	var sheet: Texture2D = load(sheet_path) as Texture2D
	if sheet == null:
		return null
	var side: int = sheet.get_width() / SHEET_COLUMNS
	var frame: AtlasTexture = AtlasTexture.new()
	frame.atlas = sheet
	frame.region = Rect2(0, 0, side, side)
	return frame
