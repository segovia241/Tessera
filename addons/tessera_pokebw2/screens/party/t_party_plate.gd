class_name TPartyPlate
extends Control
## The plate of one Pokémon in the party menu, as in B2W2: its background by state, the picture
## that hops while selected, name and gender, level, HP bar and numbers, the held item mark and the
## status icon. Without status and with HP it shows the level; otherwise the status icon. A plate
## without a Pokémon shows the empty background. Sizes are DS pixels: the screen draws it at 2x.
## The backgrounds are Black / White's plates (`TPartyPlateSkin`).
@warning_ignore_start("integer_division")

signal pressed(plate: TPartyPlate)

enum State { NORMAL, SELECTED, MARKED, MARKED_SELECTED }

## Backgrounds of a regular plate.
@export var skin: TPartyPlateSkin
## Backgrounds of the first plate (the leader's shape).
@export var leader_skin: TPartyPlateSkin
@export_group("Nodes")
@export var background: TextureRect
## Everything that is hidden on an empty plate.
@export var content: Control
@export var picture: TPokemonPicture
@export var name_label: Label
@export var gender_label: Label
## Shows the gender as a picture (`male_texture`, `female_texture`) instead of, or as well as, the
## symbol of `gender_label`: for a font without the symbols.
@export var gender_icon: TextureRect
@export var level_label: Label
@export var hp_label: Label
@export var hp_bar: Control
## The two rows of the HP fill; their width is the HP left.
@export var hp_fill_top: ColorRect
@export var hp_fill_bottom: ColorRect
@export var item_mark: TextureRect
@export var status_icon: TextureRect
## Visible on a shiny Pokémon. B2W2 has no such mark on its plates.
@export var shiny_mark: CanvasItem
## Visible on a Pokémon marked dead by the Nuzlocke (`TPokemon.dead`); it stays when it is revived.
@export var dead_mark: CanvasItem
## Visible while the plate is selected (SELECTED or MARKED_SELECTED): a selected look drawn in the
## scene, for a plate without textures for each state (`skin`).
@export var selected_frame: CanvasItem
@export_group("Look")
## Status icons by key (`brn`, `par`, `slp`, `frz`, `psn`, `tox`, `fnt`).
@export var status_icons: TPartyTextureSet
@export var item_texture: Texture2D
@export var mail_texture: Texture2D
@export var male_texture: Texture2D
@export var female_texture: Texture2D
## Color of the gender symbol.
@export var male_color: Color = Color8(0, 204, 255)
@export var female_color: Color = Color8(255, 77, 90)
## Translation key of the level, with `{level}`.
@export var level_key: String = "PARTY_LEVEL"
## Shows the level also while the status icon shows. B2W2 shows one or the other.
@export var level_with_status: bool = false
## Translation key of the HP numbers, with `{hp}` and `{max}`.
@export var hp_key: String = "PARTY_HP"
## Width of a full HP fill. 0: the width of `hp_bar` less a pixel on each side, followed when the
## bar changes size (a bar that shares its row with the numbers).
@export var hp_fill_width: float = 48.0
@export var hp_colors_top: Dictionary[String, Color] = {"green": Color8(98, 255, 98), "yellow": Color8(255, 222, 0), "red": Color8(255, 156, 156)}
@export var hp_colors_bottom: Dictionary[String, Color] = {"green": Color8(24, 197, 32), "yellow": Color8(238, 172, 0), "red": Color8(255, 74, 57)}
@export_group("Picture motion")
## Where the picture sits, and where while the plate is selected.
@export var picture_position: Vector2 = Vector2(2, -2)
@export var picture_selected_position: Vector2 = Vector2(2, -2)
## While selected the picture hops this many pixels every `hop_ticks` ticks.
@export var hop_height: float = 3.0
@export var hop_ticks: int = 10
## Pixels every picture moves up and down, selected or not, in time with its icon frames
## (`icon_ticks`), unless it has fainted: for still icons, as pokeemerald bounces the selected icon
## (`SpriteCB_BouncePartyMonIcon`). 0: none, as in B2W2.
@export var bob_height: float = 0.0
## The picture blinks while the Pokémon has a status. Off: it stays shown.
@export var status_blink: bool = true
## Ticks of each icon frame by HP color: the healthier, the faster.
@export var icon_ticks: Dictionary[String, int] = {"green": 12, "yellow": 24, "red": 40}

var pokemon: TPokemon = null
var index: int = 0
var leader: bool = false
var state: State = State.NORMAL:
	set(value):
		state = value
		_update_background()
## How far the plate has slid out while two Pokémon switch places, in steps of 8 pixels: even
## plates leave to the left, odd ones to the right.
var slide_step: int = 0:
	set(value):
		slide_step = value
		_place_slide()

var _ticks: int = 0
var _hp_left: float = -1.0
var _hp_top: int = 0
var _rest: Vector2 = Vector2.ZERO
var _rest_known: bool = false


func _ready() -> void:
	if hp_fill_width <= 0.0 and hp_bar != null and not hp_bar.resized.is_connected(_on_hp_bar_resized):
		hp_bar.resized.connect(_on_hp_bar_resized)
	show_pokemon(pokemon, index)


## Shows `value` (null for an empty slot) as the plate number `at`.
func show_pokemon(value: TPokemon, at: int = index) -> void:
	pokemon = value
	index = at
	if not is_inside_tree():
		return
	_ticks = 0
	if content != null:
		content.visible = value != null
	if value != null:
		_fill(value)
	_update_background()


func is_fainted() -> bool:
	return pokemon != null and not pokemon.egg and pokemon.is_fainted()


func is_selected() -> bool:
	return state == State.SELECTED or state == State.MARKED_SELECTED


## The colour band of the Pokémon's HP (`TPokemon.hp_band`), "" without one.
func hp_color() -> String:
	return pokemon.hp_band() if pokemon != null else ""


## Fills the HP bar and the numbers from `from_hp` to `to_hp` over `seconds`, as the party list does
## when a medicine heals (`PokeListPlate_UpdateHpChange`), and returns when it is done.
func animate_hp(from_hp: int, to_hp: int, seconds: float) -> void:
	if pokemon == null or seconds <= 0.0 or from_hp == to_hp or not is_inside_tree():
		return
	var top: int = pokemon.max_hp()
	var fill: Tween = create_tween()
	fill.tween_method(_show_hp.bind(top), float(from_hp), float(to_hp), seconds)
	await fill.finished


## Draws `left` of `top` HP on the label and the bar (a negative `left`: no numbers, an egg).
func _show_hp(left: float, top: int) -> void:
	_hp_left = left
	_hp_top = top
	var shown: int = clampi(roundi(left), 0, top)
	if hp_label != null:
		hp_label.text = "" if left < 0.0 else tr(hp_key).format({"hp": shown, "max": top})
	var ratio: float = float(shown) / float(maxi(1, top))
	var color: String = TPokemon.hp_band_of(shown, top)
	var full: float = hp_fill_width
	if full <= 0.0:
		full = maxf(hp_bar.size.x - 2.0, 0.0) if hp_bar != null else 0.0
	var width: float = 0.0 if shown <= 0 else maxf(1.0, floorf(full * ratio))
	if hp_fill_top != null:
		hp_fill_top.color = hp_colors_top.get(color, Color.WHITE)
		hp_fill_top.size.x = width
	if hp_fill_bottom != null:
		hp_fill_bottom.color = hp_colors_bottom.get(color, Color.WHITE)
		hp_fill_bottom.size.x = width


func _on_hp_bar_resized() -> void:
	if pokemon != null:
		_show_hp(_hp_left, _hp_top)


## The status icon key shown (`TPokemon.status_key`, without Pokérus as B2W2's party list), "" for none.
func status_key() -> String:
	return pokemon.status_key(false) if pokemon != null else ""


func active_skin() -> TPartyPlateSkin:
	return leader_skin if leader and leader_skin != null else skin


func _fill(value: TPokemon) -> void:
	var key: String = status_key()
	var top: int = value.max_hp()
	var left: int = clampi(value.hp, 0, top)
	if name_label != null:
		name_label.text = "PARTY_EGG" if value.egg else value.display_name()
		name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_ALWAYS if value.egg else Node.AUTO_TRANSLATE_MODE_DISABLED
	if gender_label != null:
		var symbol: String = ""
		if not value.egg and value.gender == "M":
			symbol = "♂"
			gender_label.add_theme_color_override(&"font_color", male_color)
		elif not value.egg and value.gender == "F":
			symbol = "♀"
			gender_label.add_theme_color_override(&"font_color", female_color)
		gender_label.text = symbol
	if gender_icon != null:
		var shown: Texture2D = null
		if not value.egg and value.gender == "M":
			shown = male_texture
		elif not value.egg and value.gender == "F":
			shown = female_texture
		gender_icon.texture = shown
		gender_icon.visible = shown != null
	if level_label != null:
		level_label.text = "" if value.egg or (not key.is_empty() and not level_with_status) else tr(level_key).format({"level": value.level})
	if hp_bar != null:
		hp_bar.visible = not value.egg
	_show_hp(-1.0 if value.egg else float(left), top)
	if item_mark != null:
		item_mark.visible = not value.item.is_empty()
		item_mark.texture = mail_texture if value.item.ends_with("mail") and mail_texture != null else item_texture
	if shiny_mark != null:
		shiny_mark.visible = value.shiny and not value.egg
	if dead_mark != null:
		dead_mark.visible = value.dead and not value.egg
	if status_icon != null:
		var icon: Texture2D = status_icons.find(key) if status_icons != null and not key.is_empty() else null
		status_icon.texture = icon
		status_icon.visible = icon != null
	if picture != null:
		picture.visible = true
		picture.show_pokemon(value)
		picture.icon_frame_ticks = int(icon_ticks.get(hp_color(), 12))
		picture.animated = not is_fainted() and key.is_empty()
		if not picture.animated:
			picture.hold_first_frame()


func _update_background() -> void:
	if not is_inside_tree():
		return
	if selected_frame != null:
		selected_frame.visible = pokemon != null and is_selected()
	if background == null:
		return
	var look: TPartyPlateSkin = active_skin()
	if look == null:
		return
	if pokemon == null:
		background.texture = look.empty
	elif state == State.MARKED_SELECTED:
		background.texture = look.marked_selected
	elif state == State.SELECTED:
		background.texture = look.fainted_selected if is_fainted() else look.selected
	elif state == State.MARKED:
		background.texture = look.marked
	else:
		background.texture = look.fainted if is_fainted() else look.normal
	if picture != null:
		picture.position = picture_selected_position if is_selected() else picture_position


func _place_slide() -> void:
	if not _rest_known:
		_rest = position
		_rest_known = true
	position = _rest + Vector2(float(slide_step) * 8.0 * (-1.0 if index % 2 == 0 else 1.0), 0.0)


func _physics_process(_delta: float) -> void:
	if pokemon == null or picture == null:
		return
	_ticks += 1
	var place: Vector2 = picture_selected_position if is_selected() else picture_position
	if is_selected() and (_ticks / maxi(1, hop_ticks)) % 2 == 1:
		place.y -= hop_height
	elif bob_height > 0.0 and not is_fainted() and (_ticks / maxi(1, int(icon_ticks.get(hp_color(), 12)))) % 2 == 1:
		place.y -= bob_height
	picture.position = place
	if status_blink and not status_key().is_empty() and not is_fainted():
		picture.visible = (_ticks % 94) < 90 or (_ticks % 94) >= 92
	else:
		picture.visible = true


func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		pressed.emit(self)
		accept_event()
