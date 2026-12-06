class_name TBoxWallpaperEntry
extends Control
## One wallpaper in the storage screen's wallpaper picker (`TBoxScreen.wallpaper_entry`): a part of
## the wallpaper's picture (`region`, drawn 1:1) and a frame on the one under the picker's cursor.
## Every part is optional; restyle it in its scene.

@export var picture: TextureRect
## The part of the wallpaper's picture shown; an empty rect shows it whole.
@export var region: Rect2 = Rect2(56, 80, 56, 32)
## Shown on the wallpaper under the cursor.
@export var current_frame: CanvasItem


func show_wallpaper(texture: Texture2D) -> void:
	set_current(false)
	if picture == null:
		return
	if texture == null or region.size == Vector2.ZERO:
		picture.texture = texture
		return
	var atlas: AtlasTexture = AtlasTexture.new()
	atlas.atlas = texture
	atlas.region = region
	picture.texture = atlas


func set_current(on: bool) -> void:
	if current_frame != null:
		current_frame.visible = on
