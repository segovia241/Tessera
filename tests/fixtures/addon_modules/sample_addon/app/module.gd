extends TAppModule
## Fixture: an addon that brings its own app module in `app/module.gd`.


func _init() -> void:
	id = &"sample_addon"
	display_name = "Sample addon"
	description = "Fixture used by the tests."


func project_templates() -> Array[Dictionary]:
	return [{"id": &"sample_addon_template", "name": "Sample addon game", "description": "Fixture.",
		"overlays": [["res://tests/fixtures/template_overlay", "."]]}]
