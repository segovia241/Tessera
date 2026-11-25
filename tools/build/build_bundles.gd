extends SceneTree


func _initialize() -> void:
	var sources: Array = []
	for pair: Array in TProjectService.new(TProjectService.DEFAULT_REGISTRY).base_sources:
		sources.append(pair[0])
	for t: Dictionary in TModuleRegistry.new().project_templates():
		for pair: Array in t.get("overlays", []):
			if not sources.has(pair[0]):
				sources.append(pair[0])
	var existing: Array = sources.filter(func(s: String) -> bool: return DirAccess.dir_exists_absolute(s))
	var err: Error = TProjectService.write_bundles(existing, TProjectService.BUNDLES_DIR)
	print("Template bundles written to %s for %s (%s)" % [TProjectService.BUNDLES_DIR, existing, error_string(err)])
	quit(0 if err == OK else 1)
