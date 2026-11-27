class_name TAnimationPreview
extends Control
## Plays a row of frames from a sprite sheet at a whole zoom, for the animated tile and step effect
## dialogs: `frame_size` pixels per frame, `frames` of them, `seconds` each.

var texture: Texture2D = null
var frame_size: Vector2i = Vector2i(16, 16)
var frames: int = 1
var seconds: float = 0.25
var time: float = 0.0
var _shown: int = -1


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	custom_minimum_size = Vector2(160, 160)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if texture == null or frames <= 1:
		return
	time += delta
	var frame: int = int(time / maxf(0.01, seconds)) % frames
	if frame != _shown:
		_shown = frame
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), get_theme_color(&"sunken", TTokens.COLORS_TYPE))
	if texture == null or frame_size.x <= 0 or frame_size.y <= 0:
		return
	var frame: int = maxi(0, _shown)
	var region: Rect2 = Rect2(Vector2(frame * frame_size.x, 0), Vector2(frame_size))
	var zoom: float = maxf(1.0, floorf(minf(size.x / frame_size.x, size.y / frame_size.y)))
	var drawn: Vector2 = Vector2(frame_size) * zoom
	draw_texture_rect_region(texture, Rect2((size - drawn) / 2.0, drawn), region)
