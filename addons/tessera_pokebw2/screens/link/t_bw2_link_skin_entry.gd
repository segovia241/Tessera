class_name TBw2LinkSkinEntry
extends TBw2LinkRow
## One look in the connection screen's skin picker (`TBw2LinkScreen.skin_picker`): `picture` shows
## the skin's preview and `name_label` its name.

@export var picture: TextureRect


func show_skin(skin: TBw2LinkSkin) -> void:
	if picture != null:
		picture.texture = skin.preview
	set_texts(tr(skin.name_key), "")
