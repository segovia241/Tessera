class_name TPartySavePreview
extends Control
## The party of a save as a row of pictures, for the title menu and the save screen
## (`TSavePreviews`). It reads the summary the party section stores next to its data, so nothing is
## loaded. One `picture_scene` is added to `row` per member; with `per_row` set, `row` takes that many
## and `more_rows` the next ones, in order (a party split around the player).

## The picture of each member (a `TPokemonPicture`).
@export var picture_scene: PackedScene
## Where the pictures are added.
@export var row: Container
## How many pictures each row takes before the next of `more_rows`. 0 puts them all in `row`.
@export var per_row: int = 0
## The rows after `row`, filled in order once `row` has `per_row` pictures.
@export var more_rows: Array[Container] = []
## Shares the party evenly between `row` and `more_rows` instead of filling each with `per_row`:
## the first rows take one more when it does not divide (3 and 2 for five Pokémon).
@export var balance_rows: bool = false
## For a party split around the player: how many pixels higher each picture stands, by its place
## counting from the player (the first is the nearest: the last of `row`, the first of `more_rows`),
## so the group rises to both sides. Places past the list keep its last height.
@export var rise: PackedFloat32Array = PackedFloat32Array()
## With `rise`: the `z_index` of the picture nearest the player; each place farther is one lower, so
## the raised ones stand behind (a group photo).
@export var rise_front_z: int = 4
## Other previews inside this one, shown the same save (the player standing with the party).
@export var inner_previews: Array[Node] = []
## Shown when the save has no Pokémon.
@export var empty_label: Label
## Pictures placed by hand, one per party place (a row of six slots): the first members show on
## them in order and the rest are cleared. When set, `picture_scene` and the rows are not used.
@export var slot_pictures: Array[TPokemonPicture] = []
## The widest each row may be, in order (`row`, then `more_rows`), counted from the player's side:
## a row that would be wider draws its Pokémon nearer each other, the one beside the player staying
## in its place. Each gap closes by its share of the room it has, every Pokémon keeping
## `keep_share` of itself in view beside the one in front (so a big one gives up more than a small
## one); when that is not enough, all the gaps close further by the same share until the row fits.
## The pictures keep their size and the other rows are not touched. 0 or missing: no limit.
@export var row_widths: PackedFloat32Array = PackedFloat32Array()
## The least share of its width a Pokémon keeps in view when its row is packed.
@export var keep_share: float = 0.35
## Each Pokémon of a row overlaps its neighbour by this share of the narrower of the two (0.3: a
## third of a small one, more of a big pair), on top of the rows' own gap. 0: only the gap.
@export var overlap_share: float = 0.0

var shown: Array[TPokemonPicture] = []
var _row_size: int = 0


func _ready() -> void:
	fit_rows()


func show_save(slot_info: Dictionary) -> void:
	for inner: Node in inner_previews:
		if inner != null and inner.has_method(&"show_save"):
			inner.call(&"show_save", slot_info)
	for picture: TPokemonPicture in shown:
		picture.queue_free()
	shown.clear()
	var members: Array[Dictionary] = members_of(slot_info)
	if not slot_pictures.is_empty():
		_show_slots(members)
		return
	_row_size = per_row
	if balance_rows and not more_rows.is_empty():
		_row_size = maxi(1, ceili(float(members.size()) / float(more_rows.size() + 1)))
	for member: Dictionary in members:
		var holder: Container = row_for(shown.size())
		if picture_scene == null or holder == null:
			break
		var picture: TPokemonPicture = picture_scene.instantiate() as TPokemonPicture
		if picture == null:
			break
		holder.add_child(picture)
		picture.show_species(species_name_of(member), member.get("shiny", false) == true, member.get("female", false) == true)
		shown.append(picture)
	for holder: Container in _rows():
		_raise(holder)
	if empty_label != null:
		empty_label.visible = shown.is_empty()
	fit_rows()


func _show_slots(members: Array[Dictionary]) -> void:
	for index: int in slot_pictures.size():
		var picture: TPokemonPicture = slot_pictures[index]
		if picture == null:
			continue
		if index < members.size():
			var member: Dictionary = members[index]
			picture.show_species(species_name_of(member), member.get("shiny", false) == true, member.get("female", false) == true)
		else:
			picture.clear()
	if empty_label != null:
		empty_label.visible = members.is_empty()


## Places the Pokémon of each row: `overlap_share` over their neighbours, then within `row_widths`.
## Called after `show_save` and again on entering the tree, when the pictures know their size.
func fit_rows() -> void:
	if not is_inside_tree():
		return
	var rows: Array[Container] = _rows()
	for index: int in rows.size():
		var box: BoxContainer = rows[index] as BoxContainer
		if box == null:
			continue
		var pictures: Array[TPokemonPicture] = _from_player(box)
		var widths: Array[float] = []
		for picture: TPokemonPicture in pictures:
			picture.set_shift(0.0)
			widths.append(picture.natural_width())
		var count: int = pictures.size()
		if count < 2:
			continue
		var limit: float = row_widths[index] if index < row_widths.size() else 0.0
		var gap: float = float(box.get_theme_constant(&"separation"))
		var laid: Array[float] = [0.0]
		var wanted: Array[float] = [0.0]
		var span: float = 0.0
		for i: int in range(1, count):
			laid.append((widths[i - 1] + widths[i]) / 2.0 + gap)
			wanted.append(laid[i] - overlap_share * minf(widths[i - 1], widths[i]))
			span += wanted[i]
		var over: float = widths[0] / 2.0 + span + widths[count - 1] / 2.0 - limit
		if limit > 0.0 and over > 0.0:
			var rooms: Array[float] = [0.0]
			var room: float = 0.0
			for i: int in range(1, count):
				var least: float = widths[i - 1] / 2.0 - (0.5 - keep_share) * widths[i]
				rooms.append(maxf(wanted[i] - least, 0.0))
				room += rooms[i]
			var left_over: float = over - room
			var rest: float = 0.0
			for i: int in range(1, count):
				wanted[i] -= minf(over, room) * rooms[i] / maxf(room, 0.001)
				rest += maxf(wanted[i], 0.0)
			if left_over > 0.0 and rest > 0.0:
				var keep: float = maxf(1.0 - left_over / rest, 0.0)
				for i: int in range(1, count):
					wanted[i] = maxf(wanted[i], 0.0) * keep
		var outward: float = -1.0 if box == row and not more_rows.is_empty() else 1.0
		var at_laid: float = 0.0
		var at_wanted: float = 0.0
		for i: int in range(1, count):
			at_laid += laid[i]
			at_wanted += wanted[i]
			pictures[i].set_shift(outward * (at_wanted - at_laid))


## The pictures of `box`, the nearest to the player first (the end of `row` when the party is split
## around the player, else the start).
func _from_player(box: Container) -> Array[TPokemonPicture]:
	var pictures: Array[TPokemonPicture] = []
	for child: Node in box.get_children():
		var picture: TPokemonPicture = child as TPokemonPicture
		if picture != null and shown.has(picture):
			pictures.append(picture)
	if box == row and not more_rows.is_empty():
		pictures.reverse()
	return pictures


func _rows() -> Array[Container]:
	var list: Array[Container] = [row]
	list.append_array(more_rows)
	return list


func _raise(holder: Container) -> void:
	if holder == null or rise.is_empty():
		return
	var pictures: Array[TPokemonPicture] = _from_player(holder)
	for place: int in pictures.size():
		var height: float = rise[mini(place, rise.size() - 1)]
		pictures[place].z_index = maxi(0, rise_front_z - place)
		if pictures[place].sprite != null:
			pictures[place].sprite.position.y = -height
		if pictures[place].icon_rect != null:
			pictures[place].icon_rect.position.y = -height


## The row the picture number `index` goes in: `row`, or one of `more_rows` after `per_row` each
## (or the even share of `balance_rows`; the last one takes what is left). Null without `row`.
func row_for(index: int) -> Container:
	var each: int = _row_size if _row_size > 0 else per_row
	if each <= 0 or more_rows.is_empty():
		return row
	@warning_ignore("integer_division")
	var which: int = mini(index / each, more_rows.size())
	return row if which == 0 else more_rows[which - 1]


## The species name (with its form) of a member entry, as the sprite provider takes it.
static func species_name_of(member: Dictionary) -> String:
	var form: String = str(member.get("form", ""))
	var base: String = str(member.get("species", ""))
	return base if form.is_empty() else base + "-" + form


## The member entries of the party summary in a `TSave.slot_info()` (empty when there is none).
static func members_of(slot_info: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var sections: Variant = slot_info.get("sections")
	if not sections is Dictionary:
		return result
	var summary: Variant = (sections as Dictionary).get(TPartySection.ID, (sections as Dictionary).get(String(TPartySection.ID)))
	if not summary is Dictionary:
		return result
	var members: Variant = (summary as Dictionary).get("members")
	if members is Array:
		for entry: Variant in members as Array:
			if entry is Dictionary and not str((entry as Dictionary).get("species", "")).is_empty():
				result.append(entry as Dictionary)
	return result
