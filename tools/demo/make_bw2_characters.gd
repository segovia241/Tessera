extends SceneTree
@warning_ignore_start("integer_division")

const OUT_DIR: String = "assets/bw2/characters"
const FRAME: int = 32
const COLUMNS: int = 3
const SOURCES: Array[String] = ["andar_correr.png", "andar.png"]
const SOURCE_ROWS: Array[int] = [1, 0, 2, 3, 5, 4, 6, 7]
const SURF_SOURCE: String = "surf.png"
const SURF_SUFFIX: String = "_surf"
const ITEM_BALL: String = "item_ball.png"
const POSES: Dictionary[String, String] = {"pose_mo.png": "_field_move", "pose_objeto.png": "_item_use"}


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("usage: -- <NoomEngine graphics/characters folder> [<assets root>]")
		quit(1)
		return
	var source: String = args[0]
	var scene_root: String = args[1] if args.size() > 1 else "res://"
	var out: String = ProjectSettings.globalize_path(scene_root.path_join(OUT_DIR))
	DirAccess.make_dir_recursive_absolute(out)
	var bw2: String = source.path_join("bw2")
	for name: String in DirAccess.get_directories_at(bw2):
		for file: String in SOURCES:
			var path: String = bw2.path_join(name).path_join(file)
			if FileAccess.file_exists(path):
				_save(_walk_sheet(Image.load_from_file(path)), out.path_join(name + ".png"))
				break
		var surf: String = bw2.path_join(name).path_join(SURF_SOURCE)
		if FileAccess.file_exists(surf):
			_save(_surf_sheet(Image.load_from_file(surf)), out.path_join(name + SURF_SUFFIX + ".png"))
		for pose: String in POSES:
			var pose_path: String = bw2.path_join(name).path_join(pose)
			if FileAccess.file_exists(pose_path):
				var strip: Image = Image.load_from_file(pose_path)
				strip.convert(Image.FORMAT_RGBA8)
				_save(strip, out.path_join(name + POSES[pose] + ".png"))
	var ball: Image = Image.load_from_file(source.path_join(ITEM_BALL))
	ball.convert(Image.FORMAT_RGBA8)
	_clear(ball, _palette_zero(source.path_join(ITEM_BALL)))
	_save(_still_sheet(ball), out.path_join(ITEM_BALL))
	quit()


func _walk_sheet(img: Image) -> Image:
	img.convert(Image.FORMAT_RGBA8)
	var rows: int = img.get_height() / FRAME
	var out_rows: int = 8 if rows >= 8 else 4
	var sheet: Image = Image.create(FRAME * COLUMNS, FRAME * out_rows, false, Image.FORMAT_RGBA8)
	for row: int in out_rows:
		sheet.blit_rect(img, Rect2i(0, SOURCE_ROWS[row] * FRAME, FRAME * COLUMNS, FRAME), Vector2i(0, row * FRAME))
	return sheet


func _surf_sheet(img: Image) -> Image:
	img.convert(Image.FORMAT_RGBA8)
	var sheet: Image = Image.create(FRAME * COLUMNS, FRAME * 4, false, Image.FORMAT_RGBA8)
	for row: int in 4:
		for col: int in COLUMNS:
			sheet.blit_rect(img, Rect2i(0, SOURCE_ROWS[row] * FRAME, FRAME, FRAME), Vector2i(col * FRAME, row * FRAME))
	return sheet


func _still_sheet(img: Image) -> Image:
	var size: int = img.get_width()
	var sheet: Image = Image.create(size * COLUMNS, size * 4, false, Image.FORMAT_RGBA8)
	for row: int in 4:
		for col: int in COLUMNS:
			sheet.blit_rect(img, Rect2i(0, 0, size, size), Vector2i(col * size, row * size))
	return sheet


func _clear(img: Image, color: Color) -> void:
	if color.a == 0.0:
		return
	for y: int in img.get_height():
		for x: int in img.get_width():
			if img.get_pixel(x, y).is_equal_approx(color):
				img.set_pixel(x, y, Color(0, 0, 0, 0))


func _palette_zero(path: String) -> Color:
	var b: PackedByteArray = FileAccess.get_file_as_bytes(path)
	var i: int = 8
	var palette: Color = Color(0, 0, 0, 0)
	while i + 8 <= b.size():
		var n: int = (b[i] << 24) | (b[i + 1] << 16) | (b[i + 2] << 8) | b[i + 3]
		var kind: String = b.slice(i + 4, i + 8).get_string_from_ascii()
		if kind == "PLTE":
			palette = Color8(b[i + 8], b[i + 9], b[i + 10])
		elif kind == "tRNS":
			return Color(0, 0, 0, 0)
		i += 12 + n
	return palette


func _save(img: Image, path: String) -> void:
	print("saved ", path, " ", img.get_size(), " (", error_string(img.save_png(path)), ")")
