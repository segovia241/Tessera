class_name TTypeSet
extends Resource
## Every type's sprite, icon and colour (type_set.tres, built by tools/pokebw2/import_type_icons.py).
## Lookups ignore case; an unknown type gives null textures and `unknown_color`.

@export var types: Array[TTypeInfo] = []
@export var unknown_color: Color = Color(0.55, 0.55, 0.55, 1)

var _by_key: Dictionary[String, TTypeInfo] = {}


func get_info(type_name: String) -> TTypeInfo:
	if _by_key.size() != types.size():
		_by_key.clear()
		for info: TTypeInfo in types:
			if info != null:
				_by_key[info.id.to_lower()] = info
	return _by_key.get(type_name.to_lower(), null)


func sprite(type_name: String) -> Texture2D:
	var info: TTypeInfo = get_info(type_name)
	return info.sprite if info != null else null


func icon(type_name: String) -> Texture2D:
	var info: TTypeInfo = get_info(type_name)
	return info.icon if info != null else null


func color(type_name: String) -> Color:
	var info: TTypeInfo = get_info(type_name)
	return info.color if info != null else unknown_color
