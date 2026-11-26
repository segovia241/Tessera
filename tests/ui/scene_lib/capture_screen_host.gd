extends SceneTree
## Shows the battle scene through `TesseraScreenHost` in the window as it is (resize or maximize it,
## or pass `--resolution`) and saves one PNG, to check that nothing moves out of place (needs a
## display):
## godot --path . --resolution 1500x1000 -s res://tests/ui/scene_lib/capture_screen_host.gd -- <output png> [fit]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out: String = args[0] if not args.is_empty() else OS.get_environment("HOME").path_join(".cache/tessera_tests/screen_host.png")
	var host: TesseraScreenHost = TesseraScreenHost.new()
	if args.has("fit"):
		host.scale_mode = TesseraScreenHost.ScaleMode.FIT
	root.add_child(host)
	var scene: Node = (load("res://addons/tessera_pokebw2/battle/scene/battle_scene.tscn") as PackedScene).instantiate()
	host.viewport.add_child(scene)
	for i: int in 30:
		await process_frame
	print("window %s content %s scale %s" % [root.size, host.content_rect(), host.content_scale])
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	RenderingServer.force_draw()
	root.get_texture().get_image().save_png(out)
	quit()
