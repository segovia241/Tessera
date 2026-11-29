class_name TBattleDigits
extends Control
## Digits and "/" in Black 2 / White 2's gauge figures (the HP numbers of the HP box): `glyphs` holds
## 8x8 glyphs in the order of GLYPHS (tools/pokebw2/import_battle_ui.py writes hp_digits.png). The
## text is drawn right-aligned, at 1:1.

const GLYPHS: String = "0123456789/"
const GLYPH_SIZE: Vector2 = Vector2(8, 8)
## Each figure takes a whole tile, as the gauge lays them out.
const ADVANCE: float = 8.0

@export var glyphs: Texture2D
@export var text: String = "":
	set(value):
		text = value
		update_minimum_size()
		queue_redraw()


func _get_minimum_size() -> Vector2:
	return Vector2(ADVANCE * text.length() + GLYPH_SIZE.x - ADVANCE, GLYPH_SIZE.y)


func _draw() -> void:
	if glyphs == null:
		return
	var x: float = size.x - _get_minimum_size().x
	for character: String in text:
		var index: int = GLYPHS.find(character)
		if index >= 0:
			draw_texture_rect_region(glyphs, Rect2(Vector2(x, 0.0), GLYPH_SIZE), Rect2(Vector2(index * GLYPH_SIZE.x, 0.0), GLYPH_SIZE))
		x += ADVANCE
