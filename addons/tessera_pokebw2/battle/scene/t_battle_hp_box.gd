class_name TBattleHpBox
extends PanelContainer
## The HP box of one slot: name, gender, level, HP bar, status and mechanic badges, and the exact HP
## numbers when `hp_text` is set (the player's own side). Every part is a node of the box's scene;
## the script only fills them. Parts left empty are skipped, so a box can drop any of them. Each
## time the box itself is shown (not when a parent is) it slides to its place from `slide_from`.

const EXP_SOUND_MIN: float = 16.0 / 60.0

@export var name_label: Label
@export var gender_label: Label
@export var level_label: Label
@export var hp_bar: ProgressBar
@export var hp_text: Label
@export var status_badge: Control
@export var status_label: Label
## The status condition's icon (B2W2's, 32x8) on the plate; with one for the status, it is shown
## in place of `status_badge`.
@export var status_icon: TextureRect
@export var status_icons: TPartyTextureSet
@export var mega_badge: Control
@export var tera_badge: Control
@export var tera_label: Label
@export var dynamax_badge: Control
## The box's plate and the picture it shows while the Pokémon is Dynamaxed (a red plate of the same
## size). Either empty: the plate never changes. B2W2 has no Dynamax.
@export var plate: TextureRect
@export var dynamax_plate_texture: Texture2D
## A raid's foe box (`raid`, the battle's `raid` context): while Dynamaxed it shows
## `raid_plate_texture` and every one of `raid_stretch` (the plate, the HP bar) and the box itself
## grow `raid_extra_width` pixels to the right. Empty texture: a raid box looks like any other.
@export var raid_plate_texture: Texture2D
@export var raid_stretch: Array[Control] = []
@export var raid_extra_width: float = 96.0
## The raid foe's barrier (`TBattleRaidShield`), shown while it stands; empty shows none.
@export var raid_shield: TBattleRaidShield
@export var style: TBattleStyle
## The exact HP in B2W2's gauge figures, like `hp_text` (the player's box).
@export var hp_digits: TBattleDigits
## The experience bar (the player's box only): how far the Pokémon is from its next level.
@export var exp_bar: ProgressBar
## The bar's sounds, as B2W2's gauge plays them (`btlv_gauge.c`): `exp_sound` (SEQ_SE_EXP) while
## the bar fills, cut when it stops but never before `EXP_SOUND_MIN`, and `exp_full_sound`
## (SEQ_SE_EXPMAX) when it reaches the next level.
@export var exp_sound: AudioStream
@export var exp_full_sound: AudioStream
## What the level label says, `{level}` replaced (a translation key or the text itself): the
## Black 2 / White 2 boxes draw "Lv" in their plate and write only the number.
@export var level_text: String = "BATTLE_LEVEL"
## A picture for the gender instead of `gender_label`'s symbol: `male_texture` or `female_texture`.
@export var gender_icon: TextureRect
@export var male_texture: Texture2D
@export var female_texture: Texture2D
## The Pokémon's menu icon beside the box. B2W2's boxes have none.
@export var picture: TPokemonPicture
## One picture per type of the Pokémon, filled from `type_textures` by type id; a slot past its
## types, or a type without a texture, is hidden. B2W2's boxes have none.
@export var type_icons: Array[TextureRect] = []
@export var type_textures: TPartyTextureSet
## Behind each of `type_icons`, in the same order: painted with the type's colour (`style`,
## `TBattleStyle.type_color`) and shown with its icon.
@export var type_backs: Array[CanvasItem] = []
## A Terastallized Pokémon shows its Tera type alone instead of its species' types.
@export var tera_type_shown: bool = false
## Shows the type of a Pokémon that has only one, in place of the first of `type_icons`: a picture
## placed for a lone type. Empty: the first of `type_icons` shows it.
@export var lone_type_icon: TextureRect
## Shown only while the Pokémon has one type, and `multi_type_parts` only while it has more.
@export var lone_type_parts: Array[CanvasItem] = []
@export var multi_type_parts: Array[CanvasItem] = []
## What shows the types as a whole. When the types of the Pokémon in the box change (a Mega
## Evolution, a form), these slide by `type_hide_offset` (behind the plate), the types are set and
## they slide back, each way in `type_change_time` seconds. Zero or empty: the types change at once.
@export var type_group: Array[Control] = []
@export var type_hide_offset: Vector2 = Vector2.ZERO
@export var type_change_time: float = 0.0
## Seconds the Mega badge takes to appear when the Pokémon Mega Evolves: it grows from nothing past
## its size, lit, and settles. Zero: it just shows, as in the base box.
@export var mega_appear_time: float = 0.0
## When `mega_badge` is a picture: the one to show for a species instead of the scene's, by the
## base species' id (a Primal Reversion's symbol for `groudon`).
@export var mega_badge_species: Dictionary[String, Texture2D] = {}
## Where the box comes from when it appears, as an offset from its place in the parent's pixels
## (zero: it just shows).
@export var slide_from: Vector2 = Vector2.ZERO
@export var slide_time: float = 0.3

var hp: float = 0.0
var max_hp: int = 0
var _tween: Tween = null
var _slide: Tween = null
var _rest: Vector2 = Vector2.ZERO
var _was_shown: bool = false
var _exp_player: AudioStreamPlayer = null
var _exp_fill: Tween = null
var _shown_types: PackedStringArray = PackedStringArray()
var _types_known: bool = false
var _type_rest: Array[Vector2] = []
var _type_change: Tween = null
var _mega_shown: bool = false
var _mega_texture: Texture2D = null
var _mega_texture_known: bool = false
var _mega_known: bool = false
var _mega_scale: Vector2 = Vector2.ONE
var _mega_place: Vector2 = Vector2.ZERO
var _mega_pop: Tween = null
var _plate_texture: Texture2D = null
## Set by the scene for the foe's boxes in a raid (see `raid_plate_texture`).
var raid: bool = false
var _raid_long: bool = false


func _ready() -> void:
	visibility_changed.connect(_on_visibility_changed)
	for label: Label in [name_label, gender_label, level_label, hp_text, status_label, tera_label]:
		if label != null:
			label.text = tr(StringName(label.text))
			label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED


func show_mon(mon: TBattleState.Mon) -> void:
	if name_label != null:
		name_label.text = mon.name
	if gender_label != null:
		gender_label.text = "♂" if mon.gender == "M" else ("♀" if mon.gender == "F" else "")
		gender_label.visible = not mon.gender.is_empty()
	if gender_icon != null:
		gender_icon.texture = male_texture if mon.gender == "M" else (female_texture if mon.gender == "F" else null)
		gender_icon.visible = gender_icon.texture != null
	if level_label != null:
		level_label.text = tr(level_text).format({"level": mon.level})
	_stop_tween()
	max_hp = mon.max_hp
	_show_hp(float(mon.hp))
	refresh(mon)
	visible = true


func refresh(mon: TBattleState.Mon) -> void:
	if level_label != null:
		level_label.text = tr(level_text).format({"level": mon.level})
	_show_species(mon)
	var drawn: bool = status_icon != null and status_icons != null and status_icons.has(mon.status)
	if status_icon != null:
		status_icon.visible = drawn
		if drawn:
			status_icon.texture = status_icons.find(mon.status)
	if status_badge != null:
		status_badge.visible = not mon.status.is_empty() and not drawn
		if status_badge.visible:
			status_badge.self_modulate = style.status_color(mon.status) if style != null else Color.WHITE
			if status_label != null:
				status_label.text = tr(StringName("BATTLE_STATUS_SHORT_" + mon.status.to_upper()))
	if mega_badge != null:
		_fit_mega_badge(mon)
		_show_mega(mon.mega)
	if dynamax_badge != null:
		dynamax_badge.visible = mon.dynamaxed
	if plate != null and dynamax_plate_texture != null:
		if _plate_texture == null:
			_plate_texture = plate.texture
		plate.texture = dynamax_plate_texture if mon.dynamaxed else _plate_texture
	_show_raid(raid and mon.dynamaxed and raid_plate_texture != null)
	if _raid_long and plate != null:
		plate.texture = raid_plate_texture
	if tera_badge != null:
		tera_badge.visible = not mon.tera_type.is_empty()
		if tera_badge.visible:
			tera_badge.self_modulate = style.type_color(mon.tera_type) if style != null else Color.WHITE
			if tera_label != null:
				tera_label.text = tr(StringName("BATTLE_TYPE_" + mon.tera_type.to_upper()))


func _show_raid(on: bool) -> void:
	if on == _raid_long:
		return
	_raid_long = on
	if not on and raid_shield != null:
		raid_shield.clear()
	var grow: float = raid_extra_width if on else -raid_extra_width
	for part: Control in raid_stretch:
		if part != null:
			part.offset_right += grow
	custom_minimum_size.x += grow
	size.x += grow


func is_raid_long() -> bool:
	return _raid_long


func _show_species(mon: TBattleState.Mon) -> void:
	var shown: String = mon.display_species if not mon.display_species.is_empty() else mon.species
	if picture != null:
		picture.show_species(shown, mon.shiny, mon.gender == "F")
	if type_icons.is_empty():
		return
	var entry: BattleSpecies = BattleDex.get_species(shown)
	var types: PackedStringArray = PackedStringArray()
	if entry != null:
		for type_name: String in entry.resolved().get_type_names():
			types.append(type_name)
	if tera_type_shown and not mon.tera_type.is_empty():
		types = PackedStringArray([mon.tera_type.to_lower()])
	var changed: bool = _types_known and types != _shown_types
	_types_known = true
	_shown_types = types
	if not changed or type_group.is_empty() or type_change_time <= 0.0 or not is_visible_in_tree():
		if _type_change == null or not _type_change.is_valid():
			_apply_types(types)
		return
	if _type_change != null and _type_change.is_valid():
		return
	if _type_rest.is_empty():
		for part: Control in type_group:
			_type_rest.append(part.position if part != null else Vector2.ZERO)
	_type_change = create_tween()
	_type_change.set_parallel(true)
	for i: int in type_group.size():
		if type_group[i] != null:
			_type_change.tween_property(type_group[i], ^"position", _type_rest[i] + type_hide_offset, type_change_time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_type_change.chain().tween_callback(func() -> void: _apply_types(_shown_types))
	for i: int in type_group.size():
		if type_group[i] != null:
			_type_change.tween_property(type_group[i], ^"position", _type_rest[i], type_change_time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _apply_types(types: PackedStringArray) -> void:
	for i: int in type_icons.size():
		var icon: TextureRect = type_icons[i]
		if icon == null:
			continue
		var found: Texture2D = type_textures.find(types[i]) if type_textures != null and i < types.size() and type_textures.has(types[i]) else null
		var alone: bool = i == 0 and types.size() == 1 and lone_type_icon != null
		icon.texture = found
		icon.visible = found != null and not alone
		if i == 0 and lone_type_icon != null:
			lone_type_icon.texture = found
			lone_type_icon.visible = found != null and alone
		if i < type_backs.size() and type_backs[i] != null:
			type_backs[i].visible = found != null
			if found != null and style != null:
				type_backs[i].self_modulate = style.type_color(types[i])
	for part: CanvasItem in lone_type_parts:
		if part != null:
			part.visible = types.size() == 1
	for part: CanvasItem in multi_type_parts:
		if part != null:
			part.visible = types.size() > 1


## The badge's own picture for the Pokémon's species (`mega_badge_species`), or the scene's.
func _fit_mega_badge(mon: TBattleState.Mon) -> void:
	var badge: TextureRect = mega_badge as TextureRect
	if badge == null or mega_badge_species.is_empty():
		return
	if not _mega_texture_known:
		_mega_texture = badge.texture
		_mega_texture_known = true
	var own: Texture2D = mega_badge_species.get(TBattleSpriteProvider.to_id(mon.species.get_slice("-", 0)))
	badge.texture = own if own != null else _mega_texture


func _show_mega(on: bool) -> void:
	var appears: bool = on and _mega_known and not _mega_shown and mega_appear_time > 0.0 and is_visible_in_tree()
	if not _mega_known:
		_mega_scale = mega_badge.scale
		_mega_place = mega_badge.position
	_mega_known = true
	_mega_shown = on
	if _mega_pop != null and _mega_pop.is_valid():
		if on:
			return
		_mega_pop.kill()
	mega_badge.visible = on
	_size_mega(1.0)
	mega_badge.modulate = Color.WHITE
	if not appears:
		return
	_size_mega(0.0)
	mega_badge.modulate = Color(4.0, 4.0, 4.0, 1.0)
	_mega_pop = create_tween()
	_mega_pop.tween_method(_size_mega, 0.0, 1.6, mega_appear_time * 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_mega_pop.tween_method(_size_mega, 1.6, 1.0, mega_appear_time * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_mega_pop.parallel().tween_property(mega_badge, ^"modulate", Color.WHITE, mega_appear_time * 0.5)


## The Mega badge at `factor` times its size, around its centre.
func _size_mega(factor: float) -> void:
	mega_badge.scale = _mega_scale * factor
	mega_badge.position = _mega_place + mega_badge.size * _mega_scale * (1.0 - factor) * 0.5


## Sets the experience bar to `fraction` (0 to 1 of the way to the next level), filling it over
## `duration` seconds. Returns the filling tween (null when it is set at once or there is no bar),
## so a message can show while it fills.
func set_exp(fraction: float, duration: float) -> Tween:
	if exp_bar == null:
		return null
	var target: float = clampf(fraction, 0.0, 1.0)
	if duration <= 0.0 or is_equal_approx(exp_bar.value, target):
		exp_bar.value = target
		return null
	var fill: Tween = create_tween()
	fill.tween_property(exp_bar, "value", target, duration)
	_exp_fill = fill
	_start_exp_sound()
	fill.finished.connect(_on_exp_filled.bind(fill, target >= 1.0, maxf(0.0, EXP_SOUND_MIN - duration)))
	return fill


func _start_exp_sound() -> void:
	if exp_sound == null:
		return
	if _exp_player == null:
		TAudio.ensure_buses()
		_exp_player = AudioStreamPlayer.new()
		_exp_player.bus = TAudio.UI
		add_child(_exp_player)
	_exp_player.stream = exp_sound
	_exp_player.play()


func _on_exp_filled(fill: Tween, full: bool, hold: float) -> void:
	if full:
		TAudio.play_ui(exp_full_sound)
	if hold > 0.0:
		await get_tree().create_timer(hold).timeout
	if _exp_fill == fill and _exp_player != null:
		_exp_player.stop()


func set_hp(value: int, new_max: int, duration: float) -> void:
	_stop_tween()
	if new_max > 0:
		max_hp = new_max
	if duration <= 0.0 or is_equal_approx(hp, float(value)):
		_show_hp(float(value))
		return
	_tween = create_tween()
	_tween.tween_method(_show_hp, hp, float(value), duration)
	await _tween.finished
	_tween = null


func _show_hp(value: float) -> void:
	hp = value
	if hp_bar != null:
		hp_bar.max_value = float(maxi(max_hp, 1))
		hp_bar.value = value
		var variation: StringName = style.hp_variation(value / float(maxi(max_hp, 1))) if style != null else &""
		if hp_bar.theme_type_variation != variation:
			hp_bar.theme_type_variation = variation
	if hp_text != null:
		hp_text.text = "%d/%d" % [roundi(value), max_hp]
	if hp_digits != null:
		hp_digits.text = "%d/%d" % [roundi(value), max_hp]


func _stop_tween() -> void:
	if _tween != null:
		var running: Tween = _tween
		_tween = null
		running.custom_step(3600.0)
		running.kill()


func _on_visibility_changed() -> void:
	var shown: bool = visible
	if shown and not _was_shown and is_visible_in_tree() and slide_from != Vector2.ZERO:
		slide_in()
	_was_shown = shown


## Puts the box at `slide_from` and moves it to its place.
func slide_in() -> void:
	if _slide != null and _slide.is_valid():
		_slide.kill()
		position = _rest
	_rest = position
	position = _rest + slide_from
	_slide = create_tween()
	_slide.tween_property(self, ^"position", _rest, slide_time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
