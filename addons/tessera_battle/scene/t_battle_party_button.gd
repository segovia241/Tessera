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
@export var tag_label: Label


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
	if level_label != null:
		level_label.text = tr(&"BATTLE_LEVEL").format({"level": member.level})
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
	if status_badge != null:
		status_badge.visible = not status.is_empty()
		if status_badge.visible and style != null:
			status_badge.self_modulate = style.status_color(status)
	if status_label != null and not status.is_empty():
		status_label.text = tr(StringName("BATTLE_STATUS_SHORT_" + status.to_upper()))
	if tag_label != null:
		tag_label.visible = not tag.is_empty()
		tag_label.text = tag
