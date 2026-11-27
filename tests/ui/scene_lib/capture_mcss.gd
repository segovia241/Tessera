extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var holder: Node2D = Node2D.new()
	root.add_child(holder)
	var back: ColorRect = ColorRect.new()
	back.color = Color(0.3, 0.5, 0.4)
	back.size = Vector2(1280, 720)
	holder.add_child(back)
	var sprites: Array[TBw2McssSprite] = []
	for i: int in 3:
		var sprite: TBw2McssSprite = TBw2McssSprite.new()
		sprite.texture = load("res://addons/tessera_pokebw2/art/intro/professor.png")
		sprite.data_path = "res://addons/tessera_pokebw2/art/intro/professor.json"
		sprite.position = Vector2(200 + i * 400, 330)
		sprite.scale = Vector2(2.5, 2.5)
		holder.add_child(sprite)
		sprite.play(i, true)
		sprites.append(sprite)
	for f: int in 70:
		await process_frame
	root.get_texture().get_image().save_png(out.path_join("mcss.png"))
	quit()
