class_name TMapPropertiesText
extends RefCounted
## The properties resource of a map open in the editor (`TMapProperties`, or a module's subclass),
## read and written in the map's text. A map without one gets it when a field is set; plain rpg
## properties become a module's subclass when one of its fields is set (the subclass extends them).
## Every change is written to the map file at once, without its unsaved tile and event changes.

const BASE_SCRIPT: String = "res://addons/tessera_runtime/maps/t_map_properties.gd"

var map: TEditorMap = null


func _init(p_map: TEditorMap) -> void:
	map = p_map


## The properties section, or null when the map has none.
func section() -> TGodotText.Section:
	if map == null or map.text == null:
		return null
	var nodes: Array[TGodotText.Section] = map.text.of_kind("node")
	if nodes.is_empty():
		return null
	return map.text.sub_resource(TGodotText.reference_id(nodes[0].property("properties")))


## A property's raw value ("" when it is not set).
func raw(key: String) -> String:
	var found: TGodotText.Section = section()
	return found.property(key) if found != null else ""


## The path of the script the properties run ("" without properties).
func script_path() -> String:
	var found: TGodotText.Section = section()
	if found == null:
		return ""
	var script: TGodotText.Section = map.text.ext_resource(TGodotText.reference_id(found.property("script")))
	return script.attribute("path") if script != null else ""


## Sets a property (an empty `raw_value` removes it) and writes the map file. `script` is the
## properties class the field belongs to ("" for the base class).
func set_raw(key: String, raw_value: String, script: String = "") -> Error:
	ensure(script if not script.is_empty() else BASE_SCRIPT)
	var found: TGodotText.Section = section()
	if found == null:
		return ERR_DOES_NOT_EXIST
	if raw_value.is_empty():
		_erase(found, key)
	else:
		map.text.set_property(found, key, raw_value)
	return map.text.save()


## Gives the map properties running `script`: new ones when it has none, or the subclass in place
## of the base class.
func ensure(script: String) -> void:
	var found: TGodotText.Section = section()
	if found == null:
		_create(script)
		return
	var current: TGodotText.Section = map.text.ext_resource(TGodotText.reference_id(found.property("script")))
	if current == null or current.attribute("path") == script or script == BASE_SCRIPT:
		return
	if not current.attribute("path").ends_with(BASE_SCRIPT.get_file()):
		return
	var id: String = map.ext_id("Script", script)
	map.text.set_property(section(), "script", "ExtResource(\"%s\")" % id)


func _create(script: String) -> void:
	var id: String = map.ext_id("Script", script)
	var sub_id: String = "Resource_%s" % str(randi()).md5_text().substr(0, 5)
	var first_node: int = map.text.of_kind("node")[0].start
	var lines: PackedStringArray = PackedStringArray(["[sub_resource type=\"Resource\" id=\"%s\"]" % sub_id, "script = ExtResource(\"%s\")" % id, ""])
	map.insert_text_lines(first_node, lines)
	var root: TGodotText.Section = map.text.of_kind("node")[0]
	map.text.set_property(root, "properties", "SubResource(\"%s\")" % sub_id)


func _erase(found: TGodotText.Section, key: String) -> void:
	for i: int in range(found.start + 1, found.end):
		if map.text.lines[i].begins_with(key + " = "):
			var lines: PackedStringArray = map.text.lines
			lines.remove_at(i)
			map.text.lines = lines
			map.reparse()
			return
