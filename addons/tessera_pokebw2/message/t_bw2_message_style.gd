class_name TBw2MessageStyle
extends RefCounted
## The message box of the Pokémon module: the dialogue frame, window frame, arrow and cursor of
## Pokémon Emerald with the Power Green font (Emerald's text), at twice their size. The graphics come from
## the game's `assets/emerald/message` folder (the template's, inside the Tessera repository).

## pokebw2's waits between letters for slow, mid and fast text (src/system/text_speed.c): frames
## after each letter, or for a negative number that many letters each frame.
const CHAR_FRAMES: PackedInt32Array = [3, 1, -2]
const FONT: String = "res://addons/tessera_pokebw2/fonts/power_green.ttf"
const ASSET_DIRS: PackedStringArray = ["res://assets/emerald/message", "res://templates/pokebw2/assets/emerald/message"]
const DARK_GRAY: Color = Color8(96, 96, 96)
const LIGHT_GRAY: Color = Color8(208, 208, 200)


static func build() -> TMessageStyle:
	var style: TMessageStyle = TMessageStyle.new()
	style.pixel_scale = 2
	style.frame = _texture("dialog_frame.png")
	style.frame_margins = Vector4i(16, 8, 16, 8)
	style.choice_frame = _texture("window_frame.png")
	style.choice_margins = Vector4i(8, 8, 8, 8)
	style.fill_color = Color8(248, 248, 248)
	style.border_color = Color8(72, 112, 160)
	style.arrow = _texture("down_arrow.png")
	style.cursor = _texture("cursor.png")
	if ResourceLoader.exists(FONT):
		style.font = load(FONT) as Font
	style.font_size = 24
	style.line_height = 32
	style.text_offset = Vector2i(0, 2)
	style.text_color = DARK_GRAY
	style.shadow_color = LIGHT_GRAY
	style.shadow_offset = Vector2i(2, 2)
	style.char_frames = CHAR_FRAMES
	style.scroll_pixels = PackedInt32Array([1, 2, 4])
	return style


static func asset_dir() -> String:
	for dir: String in ASSET_DIRS:
		if ResourceLoader.exists(dir.path_join("dialog_frame.png")):
			return dir
	return ""


static func _texture(file: String) -> Texture2D:
	var dir: String = asset_dir()
	if dir.is_empty():
		return null
	return load(dir.path_join(file)) as Texture2D
