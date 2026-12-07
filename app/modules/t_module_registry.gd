class_name TModuleRegistry
extends RefCounted
## Discovers the optional modules present in this build: every folder under
## [member modules_dir] with a [code]module.gd[/code] extending [TAppModule], then every addon under
## [member addons_dir] that brings one as [code]app/module.gd[/code] (a game's own addon can add a
## project template this way, and the template goes when the addon is deleted). A build without a
## module folder shows no trace of it.

const DEFAULT_DIR: String = "res://app/modules"
const ADDONS_DIR: String = "res://addons"
const ENTRY_SCRIPT: String = "module.gd"
## Where an addon keeps its app module, inside its own folder.
const ADDON_ENTRY: String = "app/module.gd"

var modules_dir: String = DEFAULT_DIR
## Searched for addons' app modules; empty searches none.
var addons_dir: String = ADDONS_DIR
var modules: Array[TAppModule] = []


func _init(p_modules_dir: String = DEFAULT_DIR, p_addons_dir: String = ADDONS_DIR) -> void:
	modules_dir = p_modules_dir
	addons_dir = p_addons_dir
	scan()


func scan() -> void:
	modules.clear()
	_scan(modules_dir, ENTRY_SCRIPT)
	if not addons_dir.is_empty():
		_scan(addons_dir, ADDON_ENTRY)


func _scan(parent: String, entry: String) -> void:
	var dir: DirAccess = DirAccess.open(parent)
	if dir == null:
		return
	var names: Array = Array(dir.get_directories())
	names.sort()
	for folder: String in names:
		var path: String = parent.path_join(folder).path_join(entry)
		if not ResourceLoader.exists(path):
			continue
		var script: Script = load(path) as Script
		if script == null or not script.can_instantiate():
			continue
		var module: TAppModule = script.new() as TAppModule
		if module == null:
			continue
		if module.id == &"":
			module.id = StringName(folder)
		if module.display_name.is_empty():
			module.display_name = folder.capitalize()
		modules.append(module)


func get_module(module_id: StringName) -> TAppModule:
	for m: TAppModule in modules:
		if m.id == module_id:
			return m
	return null


## The modules a project uses (every module when `project_path` is empty).
func modules_for(project_path: String) -> Array[TAppModule]:
	var out: Array[TAppModule] = []
	for m: TAppModule in modules:
		if project_path.is_empty() or m.applies_to(project_path):
			out.append(m)
	return out


func editor_tabs(project_path: String = "") -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for m: TAppModule in modules_for(project_path):
		for tab: Dictionary in m.editor_tabs():
			var entry: Dictionary = tab.duplicate()
			entry["module"] = m.id
			result.append(entry)
	return result


## The rail entries every module adds (`TAppModule.editor_areas`), with their module.
func editor_areas(project_path: String = "") -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for m: TAppModule in modules_for(project_path):
		for area: Dictionary in m.editor_areas():
			var entry: Dictionary = area.duplicate()
			entry["module"] = m.id
			result.append(entry)
	return result


func event_components(project_path: String = "") -> Dictionary[String, String]:
	var result: Dictionary[String, String] = {}
	for m: TAppModule in modules_for(project_path):
		result.merge(m.event_components())
	return result


func new_events(project_path: String = "") -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for m: TAppModule in modules_for(project_path):
		result.append_array(m.new_events())
	return result


## The first module panel for an event's component, or null.
func create_event_panel(map: TEditorMap, event: TMapEvent, edit: Callable, project_path: String) -> Control:
	for m: TAppModule in modules_for(project_path):
		var panel: Control = m.create_event_panel(map, event, edit, project_path)
		if panel != null:
			return panel
	return null


## The map property fields every module adds to the map editor (`TAppModule.map_property_fields`).
func region_fields(project_path: String = "") -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for m: TAppModule in modules_for(project_path):
		result.append_array(m.region_fields())
	return result


func default_regions(project_path: String = "") -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for m: TAppModule in modules_for(project_path):
		result.append_array(m.default_regions())
	return result


func map_property_fields(project_path: String = "") -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for m: TAppModule in modules_for(project_path):
		result.append_array(m.map_property_fields())
	return result


func project_templates() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for m: TAppModule in modules:
		for t: Dictionary in m.project_templates():
			var entry: Dictionary = t.duplicate()
			entry["module"] = m.id
			if bool(entry.get("webrtc", false)):
				var overlays: Array = (entry.get("overlays", []) as Array).duplicate()
				overlays.append([TProjectService.WEBRTC_SOURCE, TProjectService.WEBRTC_DEST])
				entry["overlays"] = overlays
			result.append(entry)
	return result


func find_template(template_id: StringName) -> Dictionary:
	for t: Dictionary in project_templates():
		if StringName(t.get("id", "")) == template_id:
			return t
	return {}
