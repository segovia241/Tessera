class_name TAppModule
extends RefCounted
## Base class of an optional app module. A module lives in [code]app/modules/<id>/[/code] and is
## discovered by [TModuleRegistry] through its [code]module.gd[/code], which extends this class.
## Override the methods to add editor tabs, project templates and demos. See docs/dev/UI.md.

var id: StringName = &""
var display_name: String = ""
var description: String = ""


func editor_tabs() -> Array[Dictionary]:
	return []


func create_editor_panel(_tab_id: StringName, _project_path: String) -> Control:
	return null


## A tab's panel in the map editor, which shows it again whenever another map opens (`map` null when
## none is open). By default [method create_editor_panel].
func create_map_editor_panel(tab_id: StringName, project_path: String, _map: TEditorMap) -> Control:
	return create_editor_panel(tab_id, project_path)


## Fields this module adds to the map editor's map properties, in `TMapPropertiesPanel`'s format
## (with `script`, the module's properties class, which extends `TMapProperties`).
func map_property_fields() -> Array[Dictionary]:
	return []


func project_templates() -> Array[Dictionary]:
	return []


## Playable demos offered on the main screen: {`id`, `name`, `description`, `template` (the id of one of
## this module's project templates) and `scenes` ([{`name`, `scene`}], each a scene of that template)}.
func demos() -> Array[Dictionary]:
	return []


func export_exclude_filters() -> PackedStringArray:
	return PackedStringArray()
