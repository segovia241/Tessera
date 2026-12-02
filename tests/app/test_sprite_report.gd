extends TTest
## The missing sprites report (`TSpriteReport`, `TSpeciesArt.has`): each kind on its own (front, back,
## icon, overworld, each normal and shiny), own / inherited / missing, the filters, a file the
## project adds, and the Creatures module opening a chosen form's Graphics page.

const FRONT: int = 0
const BACK: int = 2
const ICON: int = 4

var project: String = ""


func run() -> void:
	project = OS.get_environment("HOME").path_join(".cache/tessera_tests/sprite_report")
	TProjectService.delete_dir(project)
	DirAccess.make_dir_recursive_absolute(project)
	var report: TSpriteReport = TSpriteReport.new(project)
	root.add_child(report)
	var started: int = Time.get_ticks_msec()
	report.scan()
	var took: int = Time.get_ticks_msec() - started
	check(report.rows.size() > 1400, "every species and form looked at (%d in %d ms)" % [report.rows.size(), took])
	var raichu: Dictionary = _row(report, "Raichu")
	var alolan: Dictionary = _row(report, "Raichu-Alola")
	var zubat: Dictionary = _row(report, "Zubat")
	var hisui: Dictionary = _row(report, "Zoroark-Hisui")
	var original: Dictionary = _row(report, "Pikachu-Original")
	check(_has(raichu, FRONT) == TSpeciesArt.Has.OWN and _has(raichu, FRONT + 1) == TSpeciesArt.Has.OWN and _has(raichu, ICON) == TSpeciesArt.Has.MISSING,
		"Raichu: its own front and shiny front (Tessera's), no icon (the template ships four species' icons)")
	check(_has(alolan, FRONT) == TSpeciesArt.Has.OWN and _has(alolan, ICON) == TSpeciesArt.Has.MISSING, "Raichu of Alola: its own front, no icon")
	check(_has(hisui, FRONT) == TSpeciesArt.Has.OWN and _has(hisui, BACK) == TSpeciesArt.Has.INHERITED, "Zoroark of Hisui: its own front, Zoroark's back (inherited)")
	check(_has(original, ICON) == TSpeciesArt.Has.INHERITED and _has(_row(report, "Pikachu"), ICON) == TSpeciesArt.Has.OWN, "a Pikachu form inherits Pikachu's icon")
	check(_has(zubat, FRONT) == TSpeciesArt.Has.MISSING and _has(zubat, ICON) == TSpeciesArt.Has.MISSING, "Zubat: nothing")
	report.filter.select(TSpriteReport.SHOW_ALL)
	report.refresh()
	check_eq(report.shown.size(), report.rows.size(), "All shows every row")
	report.filter.select(2 + FRONT)
	report.refresh()
	check(report.shown.has("Zubat") and not report.shown.has("Raichu") and not report.shown.has("Raichu-Alola"), "Missing: Front")
	report.filter.select(2 + BACK)
	report.refresh()
	check(not report.shown.has("Zoroark-Hisui"), "inherited is not missing by default")
	report.inherited_missing.button_pressed = true
	report.refresh()
	check(report.shown.has("Zoroark-Hisui"), "unless the box says so")
	report.filter.select(2 + ICON)
	report.refresh()
	check(report.shown.has("Raichu-Alola"), "Missing: Icon")
	var icon: Image = Image.create(64, 32, false, Image.FORMAT_RGBA8)
	DirAccess.make_dir_recursive_absolute(project.path_join(TSpeciesArt.ICON_DIR))
	icon.save_png(project.path_join(TSpeciesArt.ICON_DIR).path_join("raichualola.png"))
	report.scan()
	report.refresh()
	check(_has(_row(report, "Raichu-Alola"), ICON) == TSpeciesArt.Has.OWN and not report.shown.has("Raichu-Alola"), "an icon the project adds counts as its own")
	check(report.summary.text.contains(str(report.rows.size())), "the summary says how many")
	report.queue_free()
	var panel: TCreaturesPanel = TCreaturesPanel.new(project)
	root.add_child(panel)
	panel.show_sprite_report()
	await process_frame
	check(panel.report != null and panel.report.visible and not panel._scroll.visible, "the Creatures module shows the report in place of the sheet")
	panel.report.form_chosen.emit("Zubat")
	await process_frame
	check(panel.species_name == "Zubat" and panel.page == TCreaturesPanel.PAGE_GRAPHICS and not panel.report.visible, "choosing a row opens its Graphics page")
	panel.queue_free()
	await process_frame
	TProjectService.delete_dir(project)


func _row(report: TSpriteReport, row_name: String) -> Dictionary:
	for row: Dictionary in report.rows:
		if row["name"] == row_name:
			return row
	return {"has": PackedInt32Array([-1, -1, -1, -1, -1, -1, -1, -1])}


func _has(row: Dictionary, column: int) -> int:
	return (row["has"] as PackedInt32Array)[column]
