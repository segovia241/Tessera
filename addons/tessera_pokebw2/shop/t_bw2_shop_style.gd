class_name TBw2ShopStyle
extends RefCounted
## The colors and layout of B2W2's shop menu (`scrcmd_shop.c`'s BGs) on the DS top screen
## (256x192), scaled to the game screen's height and centred: the money window at the top left,
## the light blue list on the right, the dark panel at the bottom with the item's icon and
## description.

const STAGE: Vector2 = Vector2(256.0, 192.0)
## The game's menu font (the bag's and the menus'), with its shadow, at the bag's size on a 360-pixel
## high screen.
const FONT: String = "res://addons/tessera_pokebw2/fonts/power_clear.ttf"
const FONT_SIZE: float = 26.0
const BASE_HEIGHT: float = 360.0
const SHADOW_LIGHT: Color = Color(0.29, 0.29, 0.33, 1)
const SHADOW_DARK: Color = Color(0.72, 0.74, 0.76, 1)
const PANEL: Color = Color8(88, 88, 112)
const PANEL_EDGE: Color = Color8(48, 136, 208)
const LIST: Color = Color8(200, 238, 255)
const LIST_EDGE: Color = Color8(64, 152, 224)
const ROW_LINE: Color = Color8(150, 208, 240)
const CURSOR: Color = Color8(248, 160, 48)
const TEXT_DARK: Color = Color8(64, 64, 72)
const TEXT_LIGHT: Color = Color.WHITE
const MONEY_RECT: Rect2 = Rect2(2, 2, 84, 40)
const LIST_RECT: Rect2 = Rect2(92, 4, 160, 128)
const BOTTOM_RECT: Rect2 = Rect2(0, 136, 256, 56)
const ICON_RECT: Rect2 = Rect2(6, 144, 32, 32)
const ROW_HEIGHT: float = 16.0
const ROWS: int = 8


## The scale and the top-left of the 256x192 stage on a control of `size`.
static func zoom_of(size: Vector2) -> float:
	return size.y / STAGE.y


static func origin_of(size: Vector2) -> Vector2:
	return Vector2((size.x - STAGE.x * zoom_of(size)) / 2.0, 0.0)


## A stage rectangle on the control.
static func on_screen(rect: Rect2, size: Vector2) -> Rect2:
	var zoom: float = zoom_of(size)
	return Rect2(origin_of(size) + rect.position * zoom, rect.size * zoom)


## A panel with a two-pixel edge, as the shop's windows.
static func draw_panel(canvas: CanvasItem, rect: Rect2, fill: Color, edge: Color, zoom: float) -> void:
	canvas.draw_rect(rect, edge)
	canvas.draw_rect(rect.grow(-2.0 * zoom), fill)


static func font_size(zoom: float) -> int:
	return int(round(FONT_SIZE * zoom * STAGE.y / BASE_HEIGHT))


static func font() -> Font:
	return load(FONT) as Font


## Text with the menus' shadow (one pixel right and down, at the screen's scale).
static func text(canvas: CanvasItem, at: Vector2, value: String, align: HorizontalAlignment, width: float, size: int, color: Color) -> void:
	var shadow: Color = SHADOW_DARK if color.get_luminance() < 0.5 else SHADOW_LIGHT
	var step: float = maxf(1.0, size / 13.0)
	canvas.draw_string(font(), at + Vector2(step, step), value, align, width, size, shadow)
	canvas.draw_string(font(), at, value, align, width, size, color)


## Wrapped text with the shadow.
static func paragraph(canvas: CanvasItem, at: Vector2, value: String, width: float, size: int, lines: int, color: Color) -> void:
	var shadow: Color = SHADOW_DARK if color.get_luminance() < 0.5 else SHADOW_LIGHT
	var step: float = maxf(1.0, size / 13.0)
	canvas.draw_multiline_string(font(), at + Vector2(step, step), value, HORIZONTAL_ALIGNMENT_LEFT, width, size, lines, shadow)
	canvas.draw_multiline_string(font(), at, value, HORIZONTAL_ALIGNMENT_LEFT, width, size, lines, color)
