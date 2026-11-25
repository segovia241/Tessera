extends SceneTree


func _initialize() -> void:
	var status := 0
	for entry: Array in [[TTokens.THEME_LIGHT_PATH, TPalette.light()], [TTokens.THEME_DARK_PATH, TPalette.dark()]]:
		var path: String = entry[0]
		var t := TThemeBuilder.new(entry[1] as TPalette).build()
		var err := ResourceSaver.save(t, path)
		print("Tessera theme saved to %s (%s)" % [path, error_string(err)])
		if err != OK:
			status = 1
	quit(status)
