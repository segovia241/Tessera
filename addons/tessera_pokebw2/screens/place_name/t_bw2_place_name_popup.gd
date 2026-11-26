class_name TBw2PlaceNamePopup
extends TPlaceNamePopup
## The place name banner of Black 2 / White 2 (`src/ov036/place_name_letter.c`): two bands, the top
## one with the place icon and the name, the bottom one with the season. The plate of each band is a
## still background seen through the band's shape ([member band_plate], [member bottom_plate]): when
## the bands move, their shape moves and the plate stays. Everything is laid out in DS pixels on a
## 320x180 stage drawn at 2x; the bands are B2W2's lengthened along their diagonal to 320.

enum Version { B2, W2 }

## B2 draws dark plates and white letters, W2 light plates and black letters.
@export var version: Version = Version.B2:
	set(value):
		version = value
		if is_node_ready():
			_apply_version()

@export_group("Bottom band")
## The bottom band, the season's.
@export var bottom_band: Control
## Its still plate.
@export var bottom_plate: TextureRect
## The season icon.
@export var season_icon: TextureRect
## Offset the bottom band comes in from, its swing and where it leaves to.
@export var bottom_from: int = 32
@export var bottom_swing: int = 3
@export var bottom_to: int = 32

@export_group("Art")
@export var plate_top_b2: Texture2D
@export var plate_top_w2: Texture2D
@export var plate_bottom_b2: Texture2D
@export var plate_bottom_w2: Texture2D
## Season icons: spring, summer, autumn, winter.
@export var season_textures: Array[Texture2D] = []
## Corner of each season icon from its anchor (the origin of its cell in B2W2).
@export var season_origins: PackedVector2Array = PackedVector2Array([Vector2(-32, -16), Vector2(-40, -16), Vector2(-40, -16), Vector2(-32, -16)])
## Anchor of the season icon in the bottom band (B2W2: 226, 188; 64 more here, the stage is 64 wider).
@export var season_anchor: Vector2 = Vector2(290, 188)

@export_group("Letters")
@export var letter_b2: Color = Color8(255, 255, 255)
@export var shadow_b2: Color = Color8(115, 115, 115)
@export var letter_w2: Color = Color8(0, 0, 0)
@export var shadow_w2: Color = Color8(115, 115, 115)

## Season shown by the last banner (0 spring .. 3 winter).
var season: int = 0


func _ready() -> void:
	if name_label != null and name_label.label_settings != null:
		name_label.label_settings = name_label.label_settings.duplicate() as LabelSettings
	super._ready()
	_apply_version()


func _make_bands() -> Array[Band]:
	var out: Array[Band] = super._make_bands()
	if bottom_band != null:
		out.append(Band.new(bottom_band, bottom_plate, bottom_from, bottom_swing, bottom_to))
	return out


func _fill(text: String, icon: Texture2D, info: Dictionary) -> void:
	super._fill(text, icon, info)
	season = posmod(int(info.get("season", TBw2Season.current())), 4)
	if season_icon != null:
		season_icon.texture = season_textures[season] if season < season_textures.size() else null
		var origin: Vector2 = season_origins[season] if season < season_origins.size() else Vector2.ZERO
		season_icon.position = season_anchor + origin
		if season_icon.texture != null:
			season_icon.size = season_icon.texture.get_size()


func _apply_version() -> void:
	var w2: bool = version == Version.W2
	var top: TextureRect = band_plate as TextureRect
	var top_texture: Texture2D = plate_top_w2 if w2 else plate_top_b2
	if top != null and top_texture != null:
		top.texture = top_texture
	var bottom_texture: Texture2D = plate_bottom_w2 if w2 else plate_bottom_b2
	if bottom_plate != null and bottom_texture != null:
		bottom_plate.texture = bottom_texture
	if name_label != null and name_label.label_settings != null:
		name_label.label_settings.font_color = letter_w2 if w2 else letter_b2
		name_label.label_settings.shadow_color = shadow_w2 if w2 else shadow_b2
