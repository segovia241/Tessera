extends TTest

var map: TesseraMap = null


func run() -> void:
	TSettings.user_path = OS.get_environment("HOME").path_join(".cache/tessera_tests/debug_screens/settings.cfg")
	TGameBoot.ensure()
	TSave.new_game()
	map = TScriptFixtures.town()
	root.add_child(map)
	current_scene = map
	await _frames(3)
	await _settle()
	var entries: Array[TDebugMenu.Entry] = TDebugBuiltin.screen_entries()
	var titles: PackedStringArray = PackedStringArray()
	for entry: TDebugMenu.Entry in entries:
		titles.append(entry.text())
	for id: StringName in TGameScreens.ids():
		if id == TDebugMenu.SCREEN_ID:
			continue
		var listed: bool = false
		for title: String in titles:
			if title == String(id) or title.begins_with(String(id) + " ·") or title == String(id):
				listed = true
		check(listed, "'Open screen' lists %s (%s)" % [id, ", ".join(titles)])
	for entry: TDebugMenu.Entry in entries:
		var said: Variant = entry.action.call()
		await _frames(6)
		var shown: bool = TGameScreens.any_open() or TPlaceName.popup() != null or TBw2Season.banner() != null or TBw2FieldMove.cut_in() != null or TBw2EncounterTransition.current() != null
		check(shown, "%s shows something (%s)" % [entry.text(), str(said)])
		await _settle()
	map.queue_free()
	await _frames(2)


func _settle() -> void:
	TGameScreens.close_all()
	var waited: int = 0
	while (TPlaceName.popup() != null or TBw2Season.banner() != null or TBw2FieldMove.cut_in() != null or TBw2EncounterTransition.current() != null) and waited < 400:
		await _frames(1)
		waited += 1
	await _frames(3)


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame
