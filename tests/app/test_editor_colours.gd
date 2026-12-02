extends TTest
## The map editor's game colours (`TMapScreenColours` in `TMapView`): the screen effects' values and
## the map's light from its properties (outdoors, a cave, indoors), the hour's tint and night, the
## part of the view drawn after them (grid and cursor only), off with its button.

var project: String = ""


func run() -> void:
	project = ProjectSettings.globalize_path("res://templates/pokebw2")
	check_eq(TMapScreenColours.light_of("", "3"), TMapProperties.Light.OUTDOORS, "a route is lit outdoors")
	check_eq(TMapScreenColours.light_of("", "4"), TMapProperties.Light.CAVE, "underground is a cave")
	check_eq(TMapScreenColours.light_of("", "7"), TMapProperties.Light.INDOORS, "indoors by kind")
	check_eq(TMapScreenColours.light_of("1", "7"), TMapProperties.Light.OUTDOORS, "the light property wins over the kind")

	var route: TEditorMap = TEditorMap.load_from(project, "res://maps/route_104.tscn")
	var colours: TMapScreenColours = TMapScreenColours.make(route, 12.0)
	check(colours != null and colours.light == TMapProperties.Light.OUTDOORS, "Route 104: outdoors")
	if colours == null:
		return
	var m: ShaderMaterial = colours.screen_material
	check(m.shader == (colours.look.screen.material as ShaderMaterial).shader and m != colours.look.screen.material, "the game's shader, its own material")
	check(float(m.get_shader_parameter(&"cloud_strength")) > 0.0 and float(m.get_shader_parameter(&"night")) == 0.0, "midday: cloud shadows, no night")
	check(is_equal_approx(float(m.get_shader_parameter(&"saturation")), colours.look.saturation), "the scene's colour at full day")
	colours.set_hour(22.0)
	var tint: Vector3 = m.get_shader_parameter(&"day_tint")
	check(float(m.get_shader_parameter(&"night")) > 0.5 and tint.z > tint.x, "at night: dark and blue (%s)" % tint)
	check(float(m.get_shader_parameter(&"cloud_strength")) < colours.look.cloud_strength, "fewer cloud shadows at night")
	check(int(m.get_shader_parameter(&"light_count")) == 0 and int(m.get_shader_parameter(&"window_count")) == 0 and float(m.get_shader_parameter(&"sun")) == 0.0, "no lamps, windows or weather")
	colours.free()

	var cave: TMapScreenColours = TMapScreenColours.make(TEditorMap.load_from(project, "res://maps/granite_cave_1f.tscn"), 12.0)
	check(cave != null and cave.light == TMapProperties.Light.CAVE, "Granite Cave: a cave")
	if cave != null:
		var cave_tint: Vector3 = cave.screen_material.get_shader_parameter(&"day_tint")
		check(cave_tint.is_equal_approx(Vector3(cave.look.underground_tint.r, cave.look.underground_tint.g, cave.look.underground_tint.b))
			and float(cave.screen_material.get_shader_parameter(&"cloud_strength")) == 0.0
			and float(cave.screen_material.get_shader_parameter(&"vignette")) > cave.look.vignette_strength, "its tint at any hour, no clouds, darker corners")
		cave.free()
	var house: TMapScreenColours = TMapScreenColours.make(TEditorMap.load_from(project, "res://maps/littleroot_town_brendans_house_1f.tscn"), 22.0)
	check(house != null and house.light == TMapProperties.Light.INDOORS and Vector3(house.screen_material.get_shader_parameter(&"day_tint")) == Vector3.ONE, "indoors: no hour's tint")
	if house != null:
		house.free()

	var view: TMapView = TMapView.new()
	view.size = Vector2(640, 360)
	root.add_child(view)
	view.show_map(route)
	check(view.colours == null, "off by default")
	view.set_colours_shown(true)
	await process_frame
	await process_frame
	var children: Array[Node] = view.get_children(true)
	var parts: Array[Node] = children.filter(func(node: Node) -> bool: return node is TMapView.Pass)
	check(view.colours != null and children.find(view.colours) > children.find(view.liquids[0]), "over the map and its water")
	var last: TMapView.Pass = parts[parts.size() - 1] as TMapView.Pass if not parts.is_empty() else null
	check(last != null and last.top and not last.map_overlay and last.to < last.from and children.find(last) > children.find(view.colours), "the grid and the cursor after them; the events under them")
	var area: Vector4 = view.colours.screen_material.get_shader_parameter(&"area")
	check(area.z > 0.0 and area.w > 0.0 and view.colours.screen.size == view.size, "covering the view")
	view.set_colours_hour(18.0)
	check(view.colours.hour == 18.0, "the hour picked")
	view.set_colours_shown(false)
	check(view.colours == null and view.get_children(true).filter(func(node: Node) -> bool: return node is TMapView.Pass).size() == 1, "off: only the water's part stays")
	view.queue_free()
	await process_frame
