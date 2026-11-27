class_name TMapConnections
extends RefCounted
## The connections of a map open in the editor (`TMapConnection` resources in its properties'
## `connections`): which neighbour lies past which side, shifted how many tiles. Read from and
## written to the map's text (the file is written at once). `set_mirrored` also keeps the
## neighbours' connections back to this map, as porymap does.

const SCRIPT: String = "res://addons/tessera_runtime/maps/t_map_connection.gd"

## One connection.
class Link:
	extends RefCounted
	var side: int = TDir.DOWN
	var offset: int = 0
	var map: String = ""

	static func make(p_side: int, p_offset: int, p_map: String) -> Link:
		var link: Link = Link.new()
		link.side = p_side
		link.offset = p_offset
		link.map = p_map
		return link

	func copy() -> Link:
		return make(side, offset, map)

	func equals(other: Link) -> bool:
		return other != null and other.side == side and other.offset == offset and other.map == map


## The map's connections, in order.
static func read(map: TEditorMap) -> Array[Link]:
	var out: Array[Link] = []
	for id: String in _ids(map):
		var section: TGodotText.Section = map.text.sub_resource(id)
		if section == null:
			continue
		out.append(Link.make(section.property("side", "1").to_int(), section.property("offset", "0").to_int(), TMapEvent.value_text(section.property("map"))))
	return out


## Replaces the map's connections and writes its file. Returns an error.
static func write(map: TEditorMap, links: Array[Link]) -> Error:
	var props: TMapPropertiesText = TMapPropertiesText.new(map)
	props.ensure(TMapPropertiesText.BASE_SCRIPT)
	var old: PackedStringArray = _ids(map)
	var lines: PackedStringArray = map.text.lines
	var ranges: Array[Vector2i] = []
	for id: String in old:
		var section: TGodotText.Section = map.text.sub_resource(id)
		if section != null:
			ranges.append(Vector2i(section.start, section.end))
	ranges.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x > b.x)
	for range_lines: Vector2i in ranges:
		for line: int in range(range_lines.y - 1, range_lines.x - 1, -1):
			lines.remove_at(line)
	map.text.lines = lines
	map.reparse()
	if links.is_empty():
		return props.set_raw("connections", "")
	var script_id: String = map.ext_id("Script", SCRIPT)
	var new_lines: PackedStringArray = PackedStringArray()
	var refs: PackedStringArray = PackedStringArray()
	for link: Link in links:
		var id: String = "Resource_%s" % str(randi()).md5_text().substr(0, 5)
		refs.append("SubResource(\"%s\")" % id)
		new_lines.append_array(["[sub_resource type=\"Resource\" id=\"%s\"]" % id, "script = ExtResource(\"%s\")" % script_id,
			"side = %d" % link.side, "offset = %d" % link.offset, "map = %s" % TMapEvent.raw_string(link.map), ""])
	map.insert_text_lines(props.section().start, new_lines)
	return props.set_raw("connections", "Array[ExtResource(\"%s\")]([%s])" % [script_id, ", ".join(refs)])


## Sets the map's connections and mirrors the change on the neighbours: each neighbour this map
## stops pointing at loses its link back, each new one gets a link back (opposite side, opposite
## offset). Returns an error of this map's write.
static func set_mirrored(map: TEditorMap, links: Array[Link]) -> Error:
	var before: Array[Link] = read(map)
	var error: Error = write(map, links)
	if error != OK:
		return error
	var touched: Dictionary[String, bool] = {}
	for link: Link in before + links:
		if link.map != map.res_path and not link.map.is_empty():
			touched[link.map] = true
	for neighbour_path: String in touched:
		var neighbour: TEditorMap = TEditorMap.load_from(map.project_dir, neighbour_path)
		if neighbour == null:
			continue
		var theirs: Array[Link] = []
		for link: Link in read(neighbour):
			if link.map != map.res_path:
				theirs.append(link)
		for link: Link in links:
			if link.map == neighbour_path:
				theirs.append(Link.make(opposite(link.side), -link.offset, map.res_path))
		write(neighbour, theirs)
	return OK


static func opposite(side: int) -> int:
	match side:
		TDir.DOWN:
			return TDir.UP
		TDir.UP:
			return TDir.DOWN
		TDir.LEFT:
			return TDir.RIGHT
	return TDir.LEFT


## Where a neighbour of `map_rect` (its cells) lies, in this map's cells: its top-left cell.
static func origin(map_rect: Rect2i, link: Link, neighbour_size: Vector2i) -> Vector2i:
	match link.side:
		TDir.UP:
			return Vector2i(map_rect.position.x + link.offset, map_rect.position.y - neighbour_size.y)
		TDir.LEFT:
			return Vector2i(map_rect.position.x - neighbour_size.x, map_rect.position.y + link.offset)
		TDir.RIGHT:
			return Vector2i(map_rect.end.x, map_rect.position.y + link.offset)
	return Vector2i(map_rect.position.x + link.offset, map_rect.end.y)


static func _ids(map: TEditorMap) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var raw: String = TMapPropertiesText.new(map).raw("connections")
	var at: int = raw.find("SubResource(\"")
	while at >= 0:
		var close: int = raw.find("\")", at)
		out.append(raw.substr(at + 13, close - at - 13))
		at = raw.find("SubResource(\"", close)
	return out
