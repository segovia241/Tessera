extends SceneTree
## godot --headless --path . -s res://tests/app/make_project.gd -- <parent folder> <name>
## Makes a project from the Pokémon template, as the app's New Project does.


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var service: TProjectService = TProjectService.new(args[0].path_join("projects.json"))
	var registry: TModuleRegistry = TModuleRegistry.new()
	registry.scan()
	var template: Dictionary = registry.find_template(&"pokebw2")
	var info: Dictionary = service.create_project(args[1], args[0], template.get("overlays", []), Vector2i.ZERO,
		template.get("screens", {}) as Dictionary, PackedStringArray(template.get("art", [])), template.get("settings", {}) as Dictionary,
		PackedStringArray(template.get("remove", [])))
	print("MADE ", info.get("path", service.last_error))
	quit()
