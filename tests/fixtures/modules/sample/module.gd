extends TAppModule


func _init() -> void:
	id = &"sample"
	display_name = "Sample module"
	description = "Fixture used by the tests."


func editor_tabs() -> Array[Dictionary]:
	return [{"id": &"sample_tab", "title": "Sample", "icon": &"layers"}]


func create_editor_panel(_tab_id: StringName, _project_path: String) -> Control:
	return Label.new()


func project_templates() -> Array[Dictionary]:
	return [{
		"id": &"sample_template",
		"name": "Sample game",
		"description": "Basic RPG plus the sample files.",
		"overlays": [["res://tests/fixtures/template_overlay", "."]],
	}]


func demos() -> Array[Dictionary]:
	return [{"id": &"sample_demo", "name": "Sample demo", "description": "Fixture demo.", "template": &"sample_template",
		"scenes": [{"name": "Start", "scene": "res://maps/start_map.tscn"}]}]
