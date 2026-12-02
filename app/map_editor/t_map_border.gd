class_name TMapBorder
extends RefCounted
## The border drawn around a map where no neighbour is (pokeemerald's border block of 2 by 2 metatiles):
## the map's `Border` node, a `Sprite2D` that repeats a small picture (`texture_repeat`) over a region
## `margin` tiles wider than the map on each side (`TesseraMap` clears it where a neighbour map is
## drawn). The picture is kept in the map file itself, as an `Image` sub resource with its RGBA8
## bytes, so it needs no import. This reads and writes it in the map's text (`TEditorMap.text`) and
## saves the file at once, as the map properties do; the map editor's Tiles tab edits it
## (`TEditorScreen._border_card`).

const NODE_NAME: String = "Border"
## The margin a new border gets, in tiles (the template's maps use 12).
const DEFAULT_MARGIN: int = 12


## The border node's section, or null when the map has none.
static func node_of(map: TEditorMap) -> TGodotText.Section:
	for node: TGodotText.Section in map.text.of_kind("node"):
		if node.attribute("name") == NODE_NAME and node.attribute("type") == "Sprite2D" and node.attribute("parent") == ".":
			return node
	return null


## Whether the map has a border.
static func has_border(map: TEditorMap) -> bool:
	return node_of(map) != null and image_of(map) != null


## The border's picture (one repeat of it), or null when the map has none.
static func image_of(map: TEditorMap) -> Image:
	var node: TGodotText.Section = node_of(map)
	if node == null:
		return null
	var texture: String = node.property("texture", "")
	if texture.begins_with("ExtResource"):
		var ext: TGodotText.Section = map.text.ext_resource(TGodotText.reference_id(texture))
		return Image.load_from_file(TGodotText.project_file(map.project_dir, ext.attribute("path"))) if ext != null else null
	var holder: TGodotText.Section = map.text.sub_resource(TGodotText.reference_id(texture))
	if holder == null:
		return null
	var image_section: TGodotText.Section = map.text.sub_resource(TGodotText.reference_id(holder.property("image", "")))
	if image_section == null:
		return null
	return _decode(image_section.property("data", ""))


## How many tiles past the map the border reaches on each side.
static func margin_of(map: TEditorMap) -> int:
	var node: TGodotText.Section = node_of(map)
	if node == null:
		return DEFAULT_MARGIN
	var at: Vector2i = TGodotText.vector2i(node.property("position", "Vector2(0, 0)"))
	return maxi(0, int(floor(-float(at.x) / float(maxi(1, map.tile_size().x)))))


## The picture of one tile of the map's tile sets (`tile` of the tile set `tile_set`), or null.
static func tile_image(tile_set: TEditorTileSet, tile: TTileCells.Tile) -> Image:
	if tile_set == null or tile == null or not tile_set.sources.has(tile.source):
		return null
	var source: TEditorTileSet.Source = tile_set.sources[tile.source]
	if source.texture == null:
		return null
	var step: Vector2i = source.region_size + source.separation
	var at: Vector2i = source.margins + tile.atlas * step
	var sheet: Image = source.texture.get_image()
	if sheet == null or at.x + source.region_size.x > sheet.get_width() or at.y + source.region_size.y > sheet.get_height():
		return null
	var piece: Image = sheet.get_region(Rect2i(at, source.region_size))
	piece.convert(Image.FORMAT_RGBA8)
	return piece


## A border picture made of `tiles` (a block, `size` tiles wide and tall; a missing one is left clear).
static func compose(tile_set: TEditorTileSet, tiles: Dictionary[Vector2i, TTileCells.Tile], size: Vector2i, tile_size: Vector2i) -> Image:
	var out: Image = Image.create_empty(size.x * tile_size.x, size.y * tile_size.y, false, Image.FORMAT_RGBA8)
	for cell: Vector2i in tiles:
		var piece: Image = tile_image(tile_set, tiles[cell])
		if piece != null and cell.x < size.x and cell.y < size.y:
			out.blit_rect(piece, Rect2i(Vector2i.ZERO, piece.get_size()), cell * tile_size)
	return out


## Puts `tile`'s picture in one cell of the border block (`cell`, in tiles), keeping the rest.
static func paint_cell(map: TEditorMap, tile_set: TEditorTileSet, tile: TTileCells.Tile, cell: Vector2i) -> Error:
	var piece: Image = tile_image(tile_set, tile)
	if piece == null:
		return ERR_INVALID_DATA
	var size: Vector2i = map.tile_size()
	var current: Image = image_of(map)
	if current == null:
		current = Image.create_empty(size.x * 2, size.y * 2, false, Image.FORMAT_RGBA8)
		for y: int in 2:
			for x: int in 2:
				current.blit_rect(piece, Rect2i(Vector2i.ZERO, piece.get_size()), Vector2i(x, y) * size)
	current.convert(Image.FORMAT_RGBA8)
	current.blit_rect(piece, Rect2i(Vector2i.ZERO, piece.get_size()), cell * size)
	return set_image(map, current, margin_of(map))


## Writes the border: its picture and how many tiles past the map it reaches. Makes the `Border` node
## when the map has none; the old picture's sub resources go. Saves the map file.
static func set_image(map: TEditorMap, image: Image, margin: int) -> Error:
	if image == null or image.is_empty():
		return ERR_INVALID_PARAMETER
	var picture: Image = image.duplicate() as Image
	picture.convert(Image.FORMAT_RGBA8)
	_remove_pictures(map)
	var key: String = str(randi()).md5_text().substr(0, 5)
	var image_id: String = "Image_border_" + key
	var texture_id: String = "ImageTexture_border_" + key
	var data: String = "{\"data\": PackedByteArray(\"%s\"), \"format\": \"RGBA8\", \"height\": %d, \"mipmaps\": false, \"width\": %d}" % [
		Marshalls.raw_to_base64(picture.get_data()), picture.get_height(), picture.get_width()]
	var first_node: int = map.text.of_kind("node")[0].start
	map.insert_text_lines(first_node, PackedStringArray([
		"[sub_resource type=\"Image\" id=\"%s\"]" % image_id, "data = " + data, "",
		"[sub_resource type=\"ImageTexture\" id=\"%s\"]" % texture_id, "image = SubResource(\"%s\")" % image_id, ""]))
	var node: TGodotText.Section = node_of(map)
	if node == null:
		var root: TGodotText.Section = map.text.of_kind("node")[0]
		map.insert_text_lines(root.end, PackedStringArray(["[node name=\"%s\" type=\"Sprite2D\" parent=\".\"]" % NODE_NAME,
			"z_index = -1", "texture_repeat = 2", "centered = false", "region_enabled = true", ""]))
		node = node_of(map)
	var tile: Vector2i = map.tile_size()
	map.text.set_property(node, "texture", "SubResource(\"%s\")" % texture_id)
	map.text.set_property(node, "position", "Vector2(%d, %d)" % [-margin * tile.x, -margin * tile.y])
	var reach: Vector2i = map.bounds().end * tile + Vector2i(margin * tile.x, margin * tile.y) * 2
	map.text.set_property(node, "region_rect", "Rect2(0, 0, %d, %d)" % [reach.x, reach.y])
	map.reparse()
	return map.text.save()


## Changes only how far the border reaches.
static func set_margin(map: TEditorMap, margin: int) -> Error:
	var picture: Image = image_of(map)
	return set_image(map, picture, margin) if picture != null else ERR_DOES_NOT_EXIST


## Takes the border away (the node and its picture). Saves the map file.
static func remove(map: TEditorMap) -> Error:
	_remove_pictures(map)
	var node: TGodotText.Section = node_of(map)
	if node != null:
		_cut(map, node)
	map.reparse()
	return map.text.save()


## Removes the sub resources of the border's picture when nothing else uses them.
static func _remove_pictures(map: TEditorMap) -> void:
	var node: TGodotText.Section = node_of(map)
	if node == null:
		return
	var texture_id: String = TGodotText.reference_id(node.property("texture", ""))
	var holder: TGodotText.Section = map.text.sub_resource(texture_id)
	if holder == null:
		return
	var image_id: String = TGodotText.reference_id(holder.property("image", ""))
	for id: String in [texture_id, image_id]:
		if id.is_empty() or _uses(map, id) > 1:
			continue
		var found: TGodotText.Section = map.text.sub_resource(id)
		if found != null:
			_cut(map, found)


## How many times the map refers to the sub resource `id` (`SubResource("id")`).
static func _uses(map: TEditorMap, id: String) -> int:
	var count: int = 0
	var wanted: String = "SubResource(\"%s\")" % id
	for line: String in map.text.lines:
		count += line.count(wanted)
	return count


static func _cut(map: TEditorMap, section: TGodotText.Section) -> void:
	var lines: PackedStringArray = map.text.lines
	for i: int in range(section.end - 1, section.start - 1, -1):
		lines.remove_at(i)
	map.text.lines = lines
	map.text.parse("\n".join(lines))


static func _decode(data: String) -> Image:
	var bytes: RegExMatch = RegEx.create_from_string("\"data\": PackedByteArray\\(\"([^\"]*)\"\\)").search(data)
	var width: RegExMatch = RegEx.create_from_string("\"width\": (\\d+)").search(data)
	var height: RegExMatch = RegEx.create_from_string("\"height\": (\\d+)").search(data)
	var format: RegExMatch = RegEx.create_from_string("\"format\": \"(\\w+)\"").search(data)
	if bytes == null or width == null or height == null or (format != null and format.get_string(1) != "RGBA8"):
		return null
	var raw: PackedByteArray = Marshalls.base64_to_raw(bytes.get_string(1))
	var w: int = width.get_string(1).to_int()
	var h: int = height.get_string(1).to_int()
	if raw.size() != w * h * 4:
		return null
	return Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, raw)
