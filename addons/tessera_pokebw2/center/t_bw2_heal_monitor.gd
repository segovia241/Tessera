@tool
class_name TBw2HealMonitor
extends Node2D
## The screen of a Pokémon Center that shows the Pokémon being healed (B2W2's): a rectangle of
## `cells` map cells placed on the wall tiles. While a `TBw2HealMachine` heals, it shows each party
## Pokémon's menu icon (both frames, as the party screen) in a grid over the screen's glow; idle it
## shows the monitor (Emerald's two-frame screen) when `idle_screen` is set.
@warning_ignore_start("integer_division")

const GROUP: StringName = &"bw2_heal_monitor"
const MONITOR: Texture2D = preload("res://addons/tessera_pokebw2/art/center/monitor.png")
const SPRITES: String = "res://addons/tessera_pokebw2/battle/scene/sprite_provider.tres"
const ICON_FRAMES: int = 12
const COLUMNS: int = 3
const GLOW: Color = Color(0.55, 0.95, 0.85, 0.85)

@export var cells: Vector2i = Vector2i(2, 1):
	set(value):
		cells = value.max(Vector2i.ONE)
		queue_redraw()
@export var idle_screen: bool = true

var icons: Array[Texture2D] = []
var _frame: int = 0
var _ticks: int = 0


func _ready() -> void:
	add_to_group(GROUP)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func show_party(party: TParty) -> void:
	icons.clear()
	var provider: TBattleSpriteProvider = load(SPRITES) as TBattleSpriteProvider
	if provider != null and party != null:
		for pokemon: TPokemon in party.members:
			if pokemon != null and not pokemon.egg:
				var icon: Texture2D = provider.icon_or_placeholder(pokemon.species, pokemon.shiny, pokemon.gender == "F")
				if icon != null:
					icons.append(icon)
	set_process(true)
	queue_redraw()


func hide_party() -> void:
	icons.clear()
	queue_redraw()


func _process(_delta: float) -> void:
	if icons.is_empty():
		return
	_ticks += 1
	if _ticks % ICON_FRAMES == 0:
		_frame = 1 - _frame
		queue_redraw()


func area() -> Rect2:
	return Rect2(Vector2(-8, -8), Vector2(cells) * 16.0)


func _draw() -> void:
	var rect: Rect2 = area()
	if icons.is_empty():
		if idle_screen and not Engine.is_editor_hint():
			draw_texture_rect_region(MONITOR, Rect2(rect.get_center() - Vector2(12, 8), Vector2(24, 16)), Rect2(0, 0, 24, 16))
		if Engine.is_editor_hint():
			draw_rect(rect, Color(0.4, 0.9, 1, 0.5), false)
		return
	draw_rect(rect.grow(-1), GLOW)
	var rows: int = int(ceil(float(icons.size()) / COLUMNS))
	var cell_size: Vector2 = Vector2(rect.size.x / COLUMNS, rect.size.y / maxi(1, rows))
	for i: int in icons.size():
		var icon: Texture2D = icons[i]
		var side: float = icon.get_height()
		var frames: int = maxi(1, int(icon.get_width() / side))
		var source: Rect2 = Rect2((_frame % frames) * side, 0, side, side)
		var scale_by: float = minf(cell_size.x, cell_size.y) / side
		var shown: Vector2 = Vector2(side, side) * scale_by
		var origin: Vector2 = rect.position + Vector2((i % COLUMNS) * cell_size.x, (i / COLUMNS) * cell_size.y) + (cell_size - shown) / 2.0
		draw_texture_rect_region(icon, Rect2(origin, shown), source)
