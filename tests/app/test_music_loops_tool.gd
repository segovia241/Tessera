extends TTest
## The Tools module's music loop tool (`TMusicLoops`, `TMusicLoopsPanel`): the work folder (ignored
## by Godot), a file with its loop in its tags decoded and made into a WAV that ends at the loop's end
## (imported looping forward), a file whose loop ends at its end kept as it is with its loop offset,
## making one again replacing it, a music of the project's own never overwritten; the panel.

const TAGGED: String = "res://tests/fixtures/audio/loop_tagged.ogg"
const ENDS_AT_LOOP: String = "res://addons/tessera_pokebw2/art/evolution/evolution.ogg"

var project: String = ""


func run() -> void:
	project = OS.get_environment("HOME").path_join(".cache/tessera_tests/music_loops_tool")
	TProjectService.delete_dir(project)
	DirAccess.make_dir_recursive_absolute(project)
	var work: String = TMusicLoops.work_dir(project)
	check(FileAccess.file_exists(work.path_join(".gdignore")), "the work folder, which the game never imports")
	check(TMusicLoops.files(project).is_empty(), "empty at first")
	check_eq(TMusicLoops.add_file(project, ProjectSettings.globalize_path(TAGGED)), "loop_tagged.ogg", "a file added")
	check_eq(TMusicLoops.add_file(project, ProjectSettings.globalize_path("res://README.md")), "", "not an audio file")
	var tagged: TMusicLoops.Decoded = TMusicLoops.decode(project, "loop_tagged.ogg")
	check(tagged != null and absf(tagged.length - 3.0) < 0.01 and tagged.frames.size() > 0, "decoded by Godot (%.3f s)" % (tagged.length if tagged != null else -1.0))
	check(is_equal_approx(tagged.source_rate, 32000.0) and is_equal_approx(tagged.tag_start, 1.0) and is_equal_approx(tagged.tag_end, 2.5), "its loop read from its tags")
	check_eq(TMusicLoops.default_loop(tagged), Vector2(1.0, 2.5), "the loop to start from")
	check(not TMusicLoops.ends_at_file_end(tagged, 2.5), "the file goes on after the loop")
	check_eq(TMusicLoops.make(project, tagged, 2.0, 1.0), "", "a start after the end is refused")
	var made: String = TMusicLoops.make(project, tagged, 1.0, 2.5)
	check_eq(made, "res://assets/audio/music/loop_tagged.wav", "made as a WAV in the music folder")
	var wav: AudioStreamWAV = AudioStreamWAV.load_from_file(project.path_join("assets/audio/music/loop_tagged.wav"))
	var rate: float = tagged.rate
	check(wav != null and absf(wav.get_length() - 2.5) < 0.002, "ending where the loop ends (%.4f s)" % (wav.get_length() if wav != null else -1.0))
	var import_text: String = FileAccess.get_file_as_string(project.path_join("assets/audio/music/loop_tagged.wav.import"))
	check(import_text.contains("edit/loop_mode=2") and import_text.contains("edit/loop_begin=%d" % int(round(rate))) and import_text.contains("edit/loop_end=%d" % int(round(2.5 * rate)))
		and import_text.contains("compress/mode=2"), "imported looping forward from 1 s, compressed")
	var preview: AudioStreamWAV = TMusicLoops.preview(tagged, 1.0, 2.5)
	check(preview.loop_mode == AudioStreamWAV.LOOP_FORWARD and preview.loop_begin == int(round(rate)) and preview.loop_end == int(round(2.5 * rate)), "the preview loops the same")
	check_eq(TMusicLoops.make(project, tagged, 1.5, 2.5), made, "made again: the same music")
	check(FileAccess.get_file_as_string(made.replace("res://", project + "/") + ".import").contains("edit/loop_begin=%d" % int(round(1.5 * rate))), "with its new loop")
	check_eq(TMusicLoops.output_of(project, "loop_tagged.ogg"), made, "the tool knows what it made from the file")
	TMusicLoops.add_file(project, ProjectSettings.globalize_path(ENDS_AT_LOOP))
	var whole: TMusicLoops.Decoded = TMusicLoops.decode(project, "evolution.ogg")
	var loop: Vector2 = TMusicLoops.default_loop(whole)
	check(absf(loop.x - 15.492) < 0.001 and TMusicLoops.ends_at_file_end(whole, loop.y), "a file that ends at its loop's end (%.3f → %.3f of %.3f)" % [loop.x, loop.y, whole.length])
	var kept: String = TMusicLoops.make(project, whole, loop.x, loop.y)
	var kept_import: String = FileAccess.get_file_as_string(project.path_join("assets/audio/music/evolution.ogg.import"))
	check(kept == "res://assets/audio/music/evolution.ogg" and FileAccess.get_file_as_bytes(project.path_join("assets/audio/music/evolution.ogg")) == FileAccess.get_file_as_bytes(ProjectSettings.globalize_path(ENDS_AT_LOOP)),
		"kept as it is")
	check(kept_import.contains("loop=true") and kept_import.contains("loop_offset=15.49"), "set to loop from its start")
	var own: FileAccess = FileAccess.open(project.path_join("assets/audio/music/loop_tagged.ogg"), FileAccess.WRITE)
	own.store_string("not the tool's")
	own.close()
	var tail_end: float = tagged.length
	check_eq(TMusicLoops.make(project, tagged, 0.5, tail_end), "res://assets/audio/music/loop_tagged_2.ogg", "a music of the project's own is never overwritten")
	check(not FileAccess.file_exists(project.path_join("assets/audio/music/loop_tagged.wav")), "the tool's older music of that file went")
	await _panel()
	TProjectService.delete_dir(project)


func _panel() -> void:
	var panel: TMusicLoopsPanel = TMusicLoopsPanel.new(project)
	root.add_child(panel)
	await process_frame
	check(panel.picker.item_count == 2 and panel.decoded != null, "the folder's files in the picker, the first shown")
	panel.show_file("loop_tagged.ogg")
	check(absf(panel.start_field.value - 0.5) < 0.001, "a file already made shows the loop it was made with")
	panel.waveform.marker_moved.emit("start", 1.0)
	panel.waveform.marker_moved.emit("end", 2.5)
	check(is_equal_approx(panel.start_field.value, 1.0) and is_equal_approx(panel.end_field.value, 2.5), "the loop set from the waveform")
	panel.waveform.marker_moved.emit("start", 2.9)
	check(panel.start_field.value < panel.end_field.value, "the start stays before the end")
	panel.set_loop(1.0, 2.5)
	panel.listen_join()
	await process_frame
	var heard: AudioStreamWAV = panel.player.stream as AudioStreamWAV
	check(panel.player.playing and heard != null and heard.loop_mode == AudioStreamWAV.LOOP_FORWARD and heard.loop_begin == int(round(1.0 * panel.decoded.rate)),
		"listening to the join: the loop playing")
	panel.stop()
	check_eq(panel.make_music(), "res://assets/audio/music/loop_tagged.wav", "Make music")
	panel.queue_free()
	await process_frame
