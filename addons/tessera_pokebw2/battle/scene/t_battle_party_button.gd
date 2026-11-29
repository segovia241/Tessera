class_name TBattlePartyButton
extends Button
## One team member in the party menu: icon, name, level, HP bar and numbers, status.

@export var icon_rect: TextureRect
@export var name_label: Label
@export var level_label: Label
@export var hp_bar: ProgressBar
@export var hp_text: Label
@export var status_badge: Control
@export var status_label: Label
## The status condition's icon; with one for the status it is shown in place of `status_badge`.
@export var status_icon: TextureRect
@export var status_icons: TPartyTextureSet
@export var tag_label: Label
## What the level label says, `{level}` replaced (a translation key or the text itself).
@export var level_text: String = "BATTLE_LEVEL"
## The gender mark next to the name (empty for a genderless Pokémon).
@export var gender_icon: TextureRect
@export var male_texture: Texture2D
@export var female_texture: Texture2D


func _ready() -> void:
	for label: Label in [name_label, level_label, hp_text, status_label, tag_label]:
		if label != null:
			label.text = tr(StringName(label.text))
			label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED


func show_member(member: TBattleRequest.TeamMember, texture: Texture2D, tint: Color, style: TBattleStyle, tag: String) -> void:
	visible = true
	if icon_rect != null:
		icon_rect.texture = texture
		icon_rect.self_modulate = tint
		icon_rect.modulate = Color(1, 1, 1, 0.4) if member.fainted else Color.WHITE
	if name_label != null:
		name_label.text = member.name
	if gender_icon != null:
		gender_icon.texture = male_texture if member.gender == "M" else (female_texture if member.gender == "F" else null)
		gender_icon.visible = gender_icon.texture != null
	if level_label != null:
		level_label.text = tr(level_text).format({"level": member.level})
	var hp: int = 0 if member.fainted else member.hp
	if hp_bar != null:
		hp_bar.max_value = float(maxi(member.max_hp, 1))
		hp_bar.value = float(hp)
		if style != null:
			hp_bar.theme_type_variation = style.hp_variation(float(hp) / float(maxi(member.max_hp, 1)))
	if hp_text != null:
		hp_text.visible = not member.fainted
		hp_text.text = "%d/%d" % [hp, member.max_hp]
	var status: String = "fnt" if member.fainted else member.status
	var drawn: bool = status_icon != null and status_icons != null and status_icons.has(status)
	if status_icon != null:
		status_icon.visible = drawn
		if drawn:
			status_icon.texture = status_icons.find(status)
	if status_badge != null:
		status_badge.visible = not status.is_empty() and not drawn
		if status_badge.visible and style != null:
			status_badge.self_modulate = style.status_color(status)
	if status_label != null and not status.is_empty():
		status_label.text = tr(StringName("BATTLE_STATUS_SHORT_" + status.to_upper()))
	if tag_label != null:
		tag_label.visible = not tag.is_empty()
		tag_label.text = tag
		if hp_text != null and not tag.is_empty():
			hp_text.visible = false
		if level_label != null:
			var level_row: HBoxContainer = level_label.get_parent() as HBoxContainer
			if level_row != null:
				level_row.visible = tag.is_empty()
			else:
				level_label.visible = tag.is_empty()
