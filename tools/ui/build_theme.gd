extends SceneTree


func _initialize() -> void:
	var status: int = 0
	for entry: Array in [[TTokens.THEME_LIGHT_PATH, TPalette.light()], [TTokens.THEME_DARK_PATH, TPalette.dark()]]:
		var path: String = entry[0]
		var t: Theme = TThemeBuilder.new(entry[1] as TPalette).build()
		var err: Error = ResourceSaver.save(t, path)
		print("Tessera theme saved to %s (%s)" % [path, error_string(err)])
		if err != OK:
			status = 1
	for entry: Array in [[TTokens.DENSE_THEME_LIGHT_PATH, TPalette.light()], [TTokens.DENSE_THEME_DARK_PATH, TPalette.dark()]]:
		var dense: Theme = TThemeBuilder.new(entry[1] as TPalette).build_dense()
		var dense_err: Error = ResourceSaver.save(dense, entry[0])
		print("Tessera dense theme saved to %s (%s)" % [entry[0], error_string(dense_err)])
		if dense_err != OK:
			status = 1
	quit(status)
