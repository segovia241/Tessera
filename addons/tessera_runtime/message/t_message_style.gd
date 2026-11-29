class_name TMessageStyle
extends Resource
## How the message box looks and sounds: window frames, font, colours, the waiting arrow, the
## choice cursor, the speed tables and the sounds. The message screen applies one to its nodes;
## `TMessage.set_style` chooses the default one and `TMessage.register_style` names others.

@export_group("Frame")
## Tile sheet of the dialogue window: corners and edges around a centre tile. Empty draws a flat
## box with `fill_color` and `border_color`.
@export var frame: Texture2D
## Size in texture pixels of the left, top, right and bottom parts of `frame` that are not repeated.
@export var frame_margins: Vector4i = Vector4i(8, 8, 8, 8)
## Tile sheet of the window around the choices. Empty draws a flat box.
@export var choice_frame: Texture2D
## Left, top, right and bottom margins of `choice_frame`, in texture pixels.
@export var choice_margins: Vector4i = Vector4i(8, 8, 8, 8)
## Whole-number scale of the frames, the arrow and the cursor, and of the scroll speed.
@export_range(1, 8) var pixel_scale: int = 2
## Fill of a window without a frame texture.
@export var fill_color: Color = Color(0.97, 0.97, 0.97)
## Border of a window without a frame texture.
@export var border_color: Color = Color(0.16, 0.19, 0.26)
## Border thickness of a window without a frame texture, in texture pixels.
@export_range(0, 8) var border_width: int = 1

@export_group("Text")
## Font of the text. Empty uses the theme's font.
@export var font: Font
@export_range(1, 128) var font_size: int = 16
## Distance between two lines of text, in screen pixels. The box shows as many lines as fit.
@export_range(1, 256) var line_height: int = 20
## Extra pixels after each letter.
@export var letter_spacing: int = 0
## Where the first line starts inside the text area.
@export var text_offset: Vector2i = Vector2i.ZERO
@export var text_color: Color = Color(0.16, 0.19, 0.26)
@export var shadow_color: Color = Color(0.82, 0.82, 0.78)
## Offset of the shadow drawn under each letter. Zero draws no shadow.
@export var shadow_offset: Vector2i = Vector2i(1, 1)
## Colours a text can switch to with {COLOR NAME} and {SHADOW NAME}.
@export var colors: Dictionary[String, Color] = {
	"DARK_GRAY": Color8(96, 96, 96),
	"LIGHT_GRAY": Color8(208, 208, 200),
	"WHITE": Color8(248, 248, 248),
	"RED": Color8(224, 8, 8),
	"LIGHT_RED": Color8(248, 184, 112),
	"GREEN": Color8(32, 152, 8),
	"LIGHT_GREEN": Color8(144, 240, 144),
	"BLUE": Color8(48, 80, 200),
	"LIGHT_BLUE": Color8(160, 192, 240),
}

@export_group("Arrow and cursor")
## Arrow shown while the box waits for a press to go on.
@export var arrow: Texture2D
## Pixels the arrow is raised at each step of its bounce, in texture pixels.
@export var arrow_offsets: PackedInt32Array = PackedInt32Array([0, 1, 2, 1])
## Frames each step of the bounce lasts.
@export_range(1, 120) var arrow_step_frames: int = 9
## Cursor beside the selected choice.
@export var cursor: Texture2D

@export_group("Speed")
## Frames waited after each letter, by text speed option (slow, medium, fast); a negative number
## prints that many letters each frame instead, as Black 2 / White 2's text speeds do. The instant speed
## prints everything up to the next wait at once whatever this says.
@export var char_frames: PackedInt32Array = PackedInt32Array([8, 4, 1])
## Texture pixels a line scrolls per frame, by text speed option.
@export var scroll_pixels: PackedInt32Array = PackedInt32Array([1, 2, 4])

@export_group("Sounds")
## Played when a press moves the text on or closes the box.
@export var advance_sound: AudioStream
## Played when the choice cursor moves.
@export var cursor_sound: AudioStream
## Played when a choice is picked.
@export var select_sound: AudioStream
## Played for each letter printed.
@export var letter_sound: AudioStream


func color_named(color_name: String, fallback: Color) -> Color:
	return colors.get(color_name, fallback)


func frames_per_char(speed: int) -> int:
	return maxi(0, _char_step(speed))


## Letters printed in one frame at `speed`: 1, or more for a negative `char_frames` entry.
func letters_per_frame(speed: int) -> int:
	return maxi(1, -_char_step(speed))


func _char_step(speed: int) -> int:
	if char_frames.is_empty():
		return 0
	return char_frames[clampi(speed, 0, char_frames.size() - 1)]


func scroll_step(speed: int) -> int:
	if scroll_pixels.is_empty():
		return pixel_scale
	return maxi(1, scroll_pixels[clampi(speed, 0, scroll_pixels.size() - 1)]) * pixel_scale
