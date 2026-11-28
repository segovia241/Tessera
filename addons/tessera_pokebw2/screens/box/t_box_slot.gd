class_name TBoxSlot
extends Control
## One slot of the storage screen (a box slot or a party slot): the Pokémon's menu icon (its two
## frames alternate while the cursor is on it), a frame for the cursor (in the cursor's colour) and
## one for a multi-selection. Restyle it in `box_slot.tscn`. The icon is drawn 1:1, centred on the
## slot (32x32 icons overlap neighbours a little, as in the games).

const SPRITES: String = "res://addons/tessera_pokebw2/battle/scene/sprite_provider.tres"
const FRAME_TICKS: int = 12

@export var icon: TextureRect
## Shown while the cursor is on the slot; its `self_modulate` takes the cursor's colour.
@export var cursor_frame: Control
## Shown while the slot is in a multi-selection.
@export var selected_frame: Control

var pokemon: TPokemon = null
var _sheet: Texture2D = null
var _frame: int = 0
var _ticks: int = 0
var _hovered: bool = false

static var _provider: TBattleSpriteProvider = null


func show_pokemon(value: TPokemon) -> void:
	pokemon = value
	_sheet = null
	if pokemon != null:
		if _provider == null:
			_provider = load(SPRITES) as TBattleSpriteProvider
		if _provider != null:
			_sheet = _provider.icon_or_placeholder(pokemon.species, pokemon.shiny, pokemon.gender == "F")
			if _sheet is AtlasTexture:
				_sheet = (_sheet as AtlasTexture).atlas
	_frame = 0
	_paint()


func set_cursor(on: bool, color: Color) -> void:
	_hovered = on
	if cursor_frame != null:
		cursor_frame.visible = on
		cursor_frame.self_modulate = color
	set_process(on)
	_paint()


func set_selected(on: bool) -> void:
	if selected_frame != null:
		selected_frame.visible = on


func _process(_delta: float) -> void:
	_ticks += 1
	if _ticks % FRAME_TICKS == 0:
		_frame = 1 - _frame
		_paint()


func _paint() -> void:
	if icon == null:
		return
	if _sheet == null:
		icon.texture = null
		return
	var side: float = _sheet.get_height()
	var frames: int = maxi(1, int(_sheet.get_width() / side))
	var atlas: AtlasTexture = icon.texture as AtlasTexture
	if atlas == null or atlas.atlas != _sheet:
		atlas = AtlasTexture.new()
		atlas.atlas = _sheet
	atlas.region = Rect2(((_frame if _hovered else 0) % frames) * side, 0, side, side)
	icon.texture = atlas
	icon.modulate.a = 0.45 if pokemon != null and pokemon.egg else 1.0
