class_name TAppModule
extends RefCounted
## Base class of an optional app module. A module lives in [code]app/modules/<id>/[/code] (or, for
## an addon's own, in [code]addons/<addon>/app/[/code]) and is discovered by [TModuleRegistry]
## through its [code]module.gd[/code], which extends this class.
## Override the methods to add editor tabs and project templates. See docs/dev/UI.md.

var id: StringName = &""
var display_name: String = ""
var description: String = ""


## Whether the project at `project_path` uses this module (its tabs, map fields and events show
## only then). By default every project.
func applies_to(_project_path: String) -> bool:
	return true


## Entries this module adds to the editor's rail of modules, besides Maps and Data: `id`, `title`,
## `icon`. Its tabs name it as their `area`.
func editor_areas() -> Array[Dictionary]:
	return []


## The editor tabs this module adds: `id`, `title`, `icon`, and `area`: `&"maps"` (default) for a tab
## of the Maps module, shown again for each map (`create_map_editor_panel`), or `&"data"` for one
## of the Data module, about the whole project (`create_editor_panel`), or the id of an area of
## `editor_areas` (`create_editor_panel` too).
func editor_tabs() -> Array[Dictionary]:
	return []


func create_editor_panel(_tab_id: StringName, _project_path: String) -> Control:
	return null


## A tab's panel in the map editor, which shows it again whenever another map opens (`map` null when
## none is open). By default [method create_editor_panel].
func create_map_editor_panel(tab_id: StringName, project_path: String, _map: TEditorMap) -> Control:
	return create_editor_panel(tab_id, project_path)


## Fields this module adds to each region of the Regions module (`TRegionsPanel`), kept on the region
## in `data/regions.json` (`TRegions`): `key`, `label`, `type` (`&"enum"`), `options` ([value, label
## key] each; the first is the default) and `hint` (a text under the field).
func region_fields() -> Array[Dictionary]:
	return []


## Regions this module needs in every project, with their fields set (`id`, `name` and the keys of
## `region_fields`): the Regions module adds them when missing and does not let them be deleted or
## their fields changed (`TRegionsPanel.ensure_defaults`, `fixed`).
func default_regions() -> Array[Dictionary]:
	return []


## Fields this module adds to the map editor's map properties, in `TMapPropertiesPanel`'s format
## (with `script`, the module's properties class, which extends `TMapProperties`).
func map_property_fields() -> Array[Dictionary]:
	return []


## Components this module gives map events: child node name to its script path.
func event_components() -> Dictionary[String, String]:
	return {}


## Events this module adds to the map editor's "Add event": {`id`, `label`, `base` (the name),
## `sheet` (a character sheet's base name, "" for none), `solid`, `turns`, `flag` (true: give it a
## hide flag), `component` (the child name) and `values` (its raw properties)}.
func new_events() -> Array[Dictionary]:
	return []


## The fields of an event's component in the Events tab (null when the event has none of this
## module's). `edit` applies a change as one undo step: `edit.call(func() -> void: ...)`.
func create_event_panel(_map: TEditorMap, _event: TMapEvent, _edit: Callable, _project_path: String) -> Control:
	return null


## The project templates this module offers: {`id`, `name`, `description`, `overlays` ([source,
## folder] pairs), `screens`, `art`, `settings`, `remove`, `webrtc`}. `webrtc: true` gives the game
## the WebRTC plugin (internet rooms and codes): `TModuleRegistry` adds `TProjectService.WEBRTC_SOURCE`
## to its overlays when the app has it.
func project_templates() -> Array[Dictionary]:
	return []


func export_exclude_filters() -> PackedStringArray:
	return PackedStringArray()
