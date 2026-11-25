class_name TAppModule
extends RefCounted
## Base class of an optional app module. A module lives in [code]app/modules/<id>/[/code] and is
## discovered by [TModuleRegistry] through its [code]module.gd[/code], which extends this class.
## Override the methods to add editor tabs and project templates. See docs/dev/UI.md.

var id: StringName = &""
var display_name: String = ""
var description: String = ""


func editor_tabs() -> Array[Dictionary]:
	return []


func create_editor_panel(_tab_id: StringName, _project_path: String) -> Control:
	return null


func project_templates() -> Array[Dictionary]:
	return []


func export_exclude_filters() -> PackedStringArray:
	return PackedStringArray()
