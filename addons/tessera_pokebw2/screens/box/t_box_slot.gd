class_name TBoxSlot
extends Control
## One slot of the storage screen (a box slot or a party slot): the Pokémon's menu icon (its two
## frames alternate while the cursor is on it), a frame for the cursor (in the cursor's colour) and
## one for a multi-selection. Restyle it in `box_slot.tscn`. The icon is drawn 1:1, centred on the
## slot (32x32 icons overlap neighbours a little, as in the games). A slot can also show the
## Pokémon's name and level (a party card) and take its icons from its own `provider`.

const SPRITES: String = "res://addons/tessera_pokebw2/battle/scene/sprite_provider.tres"
const FRAME_TICKS: int = 12

@export var icon: TextureRect
## Shown while the cursor is on the slot; its `self_modulate` takes the cursor's colour.
@export var cursor_frame: Control
## Shown while the slot is in a multi-selection.
@export var selected_frame: Control
## Where the icons come from; empty takes the module's (`SPRITES`).
@export var provider: TBattleSpriteProvider
## The Pokémon's name, left empty on an empty slot.
@export var name_label: Label
## The Pokémon's level, written with `level_format` (`{level}`).
@export var level_label: Label
@export var level_format: StringName = &"BOX_INFO_LEVEL"

var pokemon: TPokemon = null
var _sheet: Texture2D = null
var _frames: int = 1
var _frame: int = 0
var _ticks: int = 0
var _hovered: bool = false

static var _module_provider: TBattleSpriteProvider = null


func _ready() -> void:
	set_process(false)


## The provider the slot's icons come from.
func sprites() -> TBattleSpriteProvider:
	if provider != null:
		return provider
	if _module_provider == null:
		_module_provider = load(SPRITES) as TBattleSpriteProvider
	return _module_provider


func show_pokemon(value: TPokemon) -> void:
	pokemon = value
	_sheet = null
	_frames = 1
	var source: TBattleSpriteProvider = sprites()
	if pokemon != null and source != null:
		_sheet = source.icon_or_placeholder(pokemon.species, pokemon.shiny, pokemon.gender == "F")
		if _sheet is AtlasTexture:
			_sheet = (_sheet as AtlasTexture).atlas
		_frames = source.icon_frame_count(_sheet)
	if name_label != null:
		name_label.text = pokemon.display_name() if pokemon != null else ""
	if level_label != null:
		level_label.text = tr(level_format).format({"level": pokemon.level}) if pokemon != null and not pokemon.egg else ""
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
	var width: float = float(_sheet.get_width()) / float(maxi(1, _frames))
	var atlas: AtlasTexture = icon.texture as AtlasTexture
	if atlas == null or atlas.atlas != _sheet:
		atlas = AtlasTexture.new()
		atlas.atlas = _sheet
	atlas.region = Rect2(((_frame if _hovered else 0) % maxi(1, _frames)) * width, 0, width, _sheet.get_height())
	icon.texture = atlas
	icon.modulate.a = 0.45 if pokemon != null and pokemon.egg else 1.0
