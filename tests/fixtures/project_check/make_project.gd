extends SceneTree


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var parent: String = args[0] if not args.is_empty() else OS.get_environment("HOME").path_join(".cache/tessera_tests/project_check")
	var service: TProjectService = TProjectService.new()
	service.prefer_bundles = false
	var overlays: Array = [["res://templates/pokebw2", "."], ["res://addons/tessera_pokebw2", "addons/tessera_pokebw2"]]
	var module: TAppModule = load("res://app/modules/pokebw2/module.gd").new() as TAppModule
	var template: Dictionary = module.project_templates()[0]
	var made: Dictionary = service.create_project("Screen Check", parent, template["overlays"], Vector2i.ZERO, template["screens"], PackedStringArray(template["art"]),
		template.get("settings", {}) as Dictionary, PackedStringArray(template.get("remove", [])))
	if not made.is_empty():
		TTestMapFixture.install(String(made["path"]))
	print("PROJECT ", made.get("path", ""), " ", service.last_error)
	quit(0 if not made.is_empty() else 1)
