class_name TPokemonPicture
extends Control
## The picture of one Pokémon for menus. `kind` chooses what it shows: the menu icon (two frames
## that alternate, or a still one: `TBattleSpriteProvider.icon_frames`), or the animated front or
## back sprite of battles standing on the `sprite` node. Art comes from `provider`, the same
## resource battles use. An icon of another size than `icon_rect` is drawn at its own size, standing
## on the middle of the picture's bottom edge.
@warning_ignore_start("integer_division")

signal pressed

enum Kind { ICON, FRONT, BACK }

## What is shown.
@export var kind: Kind = Kind.ICON
## Where sprites and icons come from.
@export var provider: TBattleSpriteProvider
## Shows the icon. Its two frames are set on it as textures.
@export var icon_rect: TextureRect
## Shows the front or back sprite, with its feet on this node's origin.
@export var sprite: TAnimatedSpeciesSprite
## Size of one pixel of a B2W2 sheet in this node's coordinates: 1 inside a part drawn at 2x.
@export var pixel_scale: float = 1.0
## Alternate the icon frames and play the sprite animation.
@export var animated: bool = true
## Ticks (60 per second) each icon frame stays.
@export var icon_frame_ticks: int = 12
## A click on the picture emits `pressed`.
@export var clickable: bool = false
## With a front or back sprite: the picture is as wide as the Pokémon over its whole animation plus
## `fit_margin` (negative packs a row tighter), never narrower than the scene's minimum width, with
## the Pokémon centered in it; and a taller Pokémon is drawn behind shorter ones (`z_index` from
## `fit_front_z` down, one step each `fit_z_step` pixels of height), for a group standing together.
@export var fit_width: bool = false
@export var fit_margin: float = 0.0
@export var fit_front_z: int = 0
@export var fit_z_step: float = 0.0

var species: String = ""
var shiny: bool = false
var female: bool = false
var icon_frame: int = 0

var _frames: Array[Texture2D] = []
var _icon_rest: Rect2 = Rect2()
var _icon_rest_known: bool = false
var _ticks: int = 0
var _shown_key: String = ""
var _base_min_width: float = -1.0
## Pixels the Pokémon is drawn to the side of its place (a row packed tighter, `TPartySavePreview`).
var shift_x: float = 0.0


func _ready() -> void:
	set_physics_process(false)
	if not species.is_empty():
		_refresh(true)


func show_pokemon(pokemon: TPokemon) -> void:
	if pokemon == null:
		clear()
		return
	show_species(pokemon.species, pokemon.shiny, pokemon.gender == "F")


## Shows a species by Showdown name or id. The same picture again keeps its animation running.
func show_species(species_name: String, is_shiny: bool = false, is_female: bool = false) -> void:
	species = species_name
	shiny = is_shiny
	female = is_female
	_refresh(false)


func clear() -> void:
	species = ""
	_shown_key = ""
	_frames.clear()
	if icon_rect != null:
		icon_rect.texture = null
		icon_rect.visible = false
	if sprite != null:
		sprite.setup(null)
		sprite.visible = false
	set_physics_process(false)


## Shows the first icon frame and stops alternating until `animated` is set again.
func hold_first_frame() -> void:
	_ticks = 0
	_show_icon_frame(0)


func frame_count() -> int:
	return _frames.size()


func _refresh(force: bool) -> void:
	if not is_inside_tree():
		return
	var key: String = "%d|%s|%s|%s" % [kind, species, shiny, female]
	if key == _shown_key and not force:
		return
	_shown_key = key
	_frames.clear()
	_ticks = 0
	var show_icon: bool = kind == Kind.ICON
	if icon_rect != null:
		icon_rect.visible = show_icon
	if sprite != null:
		sprite.visible = not show_icon
	if provider == null or species.is_empty():
		return
	if show_icon:
		_load_icon()
	elif sprite != null:
		var sheet: TSpeciesSheet = provider.sheet(species, kind == Kind.BACK, shiny, female)
		sprite.setup(sheet)
		sprite.scale = Vector2.ONE * pixel_scale * sheet.display_scale / TSpeciesSheet.ANIMATED_SCALE
		sprite.self_modulate = provider.tint(TSpeciesSheets.sprite_id(species), sheet.texture)
		sprite.playing = animated
		if fit_width:
			_fit()
	set_physics_process(show_icon and _frames.size() > 1)


## The width `fit_width` gives the picture: the Pokémon's own width over its whole animation plus
## `fit_margin`, never under the scene's minimum width.
func natural_width() -> float:
	var base: float = _base_min_width if _base_min_width >= 0.0 else custom_minimum_size.x
	if sprite == null or sprite.sheet == null or not sprite.visible:
		return base
	return maxf(base, sprite.used_rect().size.x * absf(sprite.scale.x) + fit_margin)


## Draws the Pokémon `x` pixels to the side of its place, keeping the picture's size.
func set_shift(x: float) -> void:
	shift_x = x
	if fit_width and sprite != null and sprite.sheet != null:
		_fit()


func _fit() -> void:
	if _base_min_width < 0.0:
		_base_min_width = custom_minimum_size.x
	var box: Rect2 = sprite.used_rect()
	var width: float = box.size.x * absf(sprite.scale.x)
	custom_minimum_size.x = maxf(_base_min_width, width + fit_margin)
	sprite.position.x = -(box.position.x + box.size.x / 2.0) * sprite.scale.x + shift_x
	if fit_z_step > 0.0:
		z_index = fit_front_z - int(box.size.y * absf(sprite.scale.y) / fit_z_step)


func _load_icon() -> void:
	if icon_rect == null:
		return
	var first: Texture2D = provider.icon_or_placeholder(species, shiny, female)
	icon_rect.self_modulate = Color.WHITE
	if first == null:
		first = provider.still(species, false, shiny, female)
		icon_rect.self_modulate = provider.tint(TSpeciesSheets.sprite_id(species), first)
		_frames.append(first)
	else:
		_frames.append(first)
		var atlas: AtlasTexture = first as AtlasTexture
		if atlas != null and atlas.atlas != null and atlas.atlas.get_width() >= int(atlas.region.size.x) * 2 and provider.icon_frame_count(atlas.atlas) > 1:
			var second: AtlasTexture = AtlasTexture.new()
			second.atlas = atlas.atlas
			second.region = Rect2(atlas.region.position + Vector2(atlas.region.size.x, 0.0), atlas.region.size)
			_frames.append(second)
	_place_icon(first)
	_show_icon_frame(0)


func _place_icon(frame: Texture2D) -> void:
	if not _icon_rest_known:
		_icon_rest = Rect2(icon_rect.position, icon_rect.size)
		_icon_rest_known = true
	var frame_size: Vector2 = frame.get_size() if frame != null else _icon_rest.size
	if frame_size == _icon_rest.size:
		icon_rect.position = _icon_rest.position
		icon_rect.size = _icon_rest.size
		return
	icon_rect.size = frame_size
	icon_rect.position = Vector2(_icon_rest.position.x + (_icon_rest.size.x - frame_size.x) / 2.0, _icon_rest.end.y - frame_size.y)


func _show_icon_frame(index: int) -> void:
	icon_frame = index
	if icon_rect != null and index < _frames.size():
		icon_rect.texture = _frames[index]


func _physics_process(_delta: float) -> void:
	if not animated or _frames.size() < 2:
		return
	_ticks += 1
	var index: int = (_ticks / maxi(1, icon_frame_ticks)) % _frames.size()
	if index != icon_frame:
		_show_icon_frame(index)


func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if clickable and click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		pressed.emit()
		accept_event()
