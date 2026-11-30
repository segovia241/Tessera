extends TTest

const POPUP: String = "res://addons/tessera_pokebw2/screens/place_name/bw2_place_name_popup.tscn"
const ART: String = "res://addons/tessera_pokebw2/art/bw2/ui/place_name/"


func run() -> void:
	TGameBoot.ensure()
	TSave.new_game()
	TBw2Season.reset()
	_test_registered()
	_test_bands()
	_test_interruptions()
	_test_version()
	_test_season_rules()
	_test_banner_timing()
	await _test_warp_arrival()
	TBw2Season.reset()
	TPlaceName.reset()
	TMapOverlay.clear(self)
	await process_frame


## B2W2's frames from the request to the bands coming in, which the timing checks below use; the
## scene sets 1.
const B2W2_PREPARE: int = 14
var _checked_prepare: bool = false


func _popup() -> TBw2PlaceNamePopup:
	var p: TBw2PlaceNamePopup = (load(POPUP) as PackedScene).instantiate() as TBw2PlaceNamePopup
	root.add_child(p)
	p.auto_advance = false
	if not _checked_prepare:
		_checked_prepare = true
		check_eq(p.frames_prepare, 1, "the scene skips B2W2's preparing pause (the DS loading the banner's graphics)")
	p.frames_prepare = B2W2_PREPARE
	return p


func _steps_until_visible(p: TBw2PlaceNamePopup, limit: int = 60) -> int:
	for i: int in limit:
		p.step()
		if p.band.visible:
			return i + 1
	return -1


func _test_registered() -> void:
	check_eq(TGameScreens.scene_path(TPlaceName.SCREEN_ID), POPUP, "with the module, the B2W2 banner replaces the plain one")
	check_eq(TGameScreens.scene_path(TBw2Season.SCREEN_ID), TBw2Season.SCENE, "and the season banner is registered")


func _test_bands() -> void:
	var p: TBw2PlaceNamePopup = _popup()
	var city: Texture2D = load(ART + "icon_city.png") as Texture2D
	check(not p.is_showing() and not p.band.visible and not p.bottom_band.visible, "at rest nothing shows")
	p.show_place("Aspertia City", city, {"season": 2})
	check(p.is_showing(), "a request already counts as showing")
	check_eq(_steps_until_visible(p), 16, "the bands come in on frame 16 (1 + 14 preparing + 1)")
	check(p.name_label.text == "Aspertia City" and p.icon_rect.texture == city, "with the name and the icon")
	check(p.season_icon.texture.resource_path.ends_with("season_autumn.png"), "and the season asked for (autumn)")
	check_eq(p.season_icon.position, Vector2(250, 172), "at its anchor (290, 188) plus its origin (-40, -16)")
	var top: Array[int] = [p.bands[0].y]
	var bottom: Array[int] = [p.bands[1].y]
	var plates: Array[Vector2] = [p.band_plate.global_position, p.bottom_plate.global_position]
	var still: bool = true
	for i: int in 12:
		p.step()
		top.append(p.bands[0].y)
		bottom.append(p.bands[1].y)
		still = still and p.band_plate.global_position.is_equal_approx(plates[0]) and p.bottom_plate.global_position.is_equal_approx(plates[1])
	check_eq(top, [-32, -22, -16, -11, -6, 0, 0, -3, -3, -3, -1, -1, -1] as Array[int], "the top band comes down and swings as in B2W2")
	check_eq(bottom, [32, 22, 16, 11, 6, 0, 0, 2, 3, 2, 0, 0, 0] as Array[int], "the bottom one comes up and swings")
	check(still, "the plates stay still: only the band shapes move")
	check(is_equal_approx(p.band.position.y, -1.0), "the top band node follows its offset")
	var waited: int = 0
	while p.mode != TPlaceNamePopup.Mode.LAND and waited < 100:
		p.step()
		waited += 1
	check_eq(waited, 35, "it stays 35 frames (end of the entry 2 + wait 31 + launch 2)")
	var out_top: Array[int] = []
	var out_bottom: Array[int] = []
	for i: int in 14:
		p.step()
		out_top.append(p.bands[0].y)
		out_bottom.append(p.bands[1].y)
	check(out_top.slice(0, 4) == [-1, -6, -11, -16] and out_top[12] == -64, "the top band leaves straight up to -64 in 12 %s" % [out_top])
	check(out_bottom.slice(0, 3) == [0, 2, 5] and out_bottom[12] == 32, "the bottom one down to +32 %s" % [out_bottom])
	var done: Array[bool] = [false]
	p.finished.connect(func() -> void: done[0] = true)
	var rest: int = 0
	while not done[0] and rest < 30:
		p.step()
		rest += 1
	check(done[0] and rest == 8 and not p.is_showing(), "and rests 8 frames later: 85 frames in all")
	TBw2Season.forced = 1
	p.show_place("Cave")
	_steps_until_visible(p)
	check(p.icon_rect.texture == p.default_icon, "a map without an icon gets B2W2's empty one")
	check(p.season == TBw2Season.current() and p.season_icon.texture.resource_path.ends_with("season_summer.png"), "without a season: the world's")
	TBw2Season.forced = -1
	p.free()


func _test_interruptions() -> void:
	var p: TBw2PlaceNamePopup = _popup()
	p.show_place("Cave")
	_steps_until_visible(p)
	for i: int in 25:
		p.step()
	check_eq(p.mode, TPlaceNamePopup.Mode.WAIT, "waiting")
	p.show_place("Route 19", null, {"season": 0})
	check(p.mode == TPlaceNamePopup.Mode.LAND and p.counter == 0, "another name: the shown one leaves at once")
	check_eq(p.name_label.text, "Cave", "still with the old name while it leaves")
	var n: int = 0
	var seen_hidden: bool = false
	while n < 60:
		p.step()
		n += 1
		seen_hidden = seen_hidden or not p.band.visible
		if seen_hidden and p.band.visible:
			break
	check(seen_hidden and p.name_label.text == "Route 19" and p.bands[0].y == -32, "then the new one comes in from the top")
	p.step()
	p.step()
	var y_before: int = p.bands[0].y
	var count: int = p.counter
	p.show_place("Route 20")
	check(p.mode == TPlaceNamePopup.Mode.LAND and p.counter == int(12.0 * (1.0 - count / 10.0)), "coming in: it leaves with the counter at 12 (1 - t / 10)")
	p.step()
	p.step()
	check(p.bands[0].y < y_before, "from where it was")
	p.hide_now()
	p.show_place("One")
	p.step()
	p.step()
	p.show_place("Two")
	check_eq(p.mode, TPlaceNamePopup.Mode.REST, "a name still being prepared is dropped")
	check_eq(_steps_until_visible(p), 16, "and the new one comes in as usual")
	check_eq(p.name_label.text, "Two", "with its name")
	p.show_place("")
	var empty: int = 0
	while p.is_showing() and empty < 100:
		p.step()
		empty += 1
	check(not p.band.visible, "an empty name shows nothing")
	p.free()


func _test_version() -> void:
	var p: TBw2PlaceNamePopup = _popup()
	var b2: Texture2D = (p.band_plate as TextureRect).texture
	check(b2 == p.plate_top_b2 and p.name_label.label_settings.font_color == Color.WHITE, "Black 2: dark plates, white letters")
	p.version = TBw2PlaceNamePopup.Version.W2
	check((p.band_plate as TextureRect).texture == p.plate_top_w2 and p.bottom_plate.texture == p.plate_bottom_w2, "White 2: light plates")
	check_eq(p.name_label.label_settings.font_color, Color.BLACK, "and black letters")
	p.free()


func _test_season_rules() -> void:
	check_eq([1, 2, 3, 4, 5, 9, 12].map(TBw2Season.of_month_b2w2), [0, 1, 2, 3, 0, 0, 3], "B2W2 changes season every month")
	check_eq([12, 1, 3, 5, 6, 9, 11].map(TBw2Season.of_month_meteorological), [3, 3, 0, 0, 1, 2, 2], "meteorological seasons of the north")
	TBw2Season.month_override = 7
	check_eq(TBw2Season.target(), 2, "July is autumn in B2W2")
	TSave.new_game()
	check_eq(TBw2Season.current(), 2, "a new game starts in the clock's season")
	TBw2Season.set_current(0)
	check(TBw2Season.current() == 0 and TBw2Season.has_pending(), "the world keeps its own season until it changes")
	check_eq(int(TBw2MapProperties.season), 0, "and the map music follows it")
	TBw2Season.forced = 3
	check_eq(TBw2Season.target(), 3, "a forced season wins over the clock")
	TBw2Season.reset()


func _banner(first: int, last: int, banner_type: TBw2SeasonBanner.Type = TBw2SeasonBanner.Type.FIELD) -> TBw2SeasonBanner:
	var b: TBw2SeasonBanner = (load(TBw2Season.SCENE) as PackedScene).instantiate() as TBw2SeasonBanner
	root.add_child(b)
	b.auto_advance = false
	b.setup(first, last, banner_type)
	return b


func _run_banner(b: TBw2SeasonBanner) -> int:
	var n: int = 0
	while not b.done and n < 2000:
		b.step()
		n += 1
	return n


func _test_banner_timing() -> void:
	var b: TBw2SeasonBanner = _banner(1, 1)
	check_eq(b.brightness(), 0.0, "the banner starts black")
	var states: Array[int] = []
	b.state_changed.connect(func(s: int, _season: int) -> void: states.append(s))
	var mid_stay: float = -1.0
	var n: int = 0
	while not b.done and n < 2000:
		b.step()
		n += 1
		if b.state == TBw2SeasonBanner.State.STAY and mid_stay < 0.0:
			mid_stay = b.brightness()
	check_eq(n, 96, "one season: 96 banner frames (3.2 s at 30 fps)")
	check_eq(b.picture.texture.resource_path.get_file(), "summer.png", "showing its picture")
	check(is_equal_approx(mid_stay, 1.0), "fully bright while it stays")
	check_eq(states, [TBw2SeasonBanner.State.LOAD, TBw2SeasonBanner.State.FADE_IN, TBw2SeasonBanner.State.STAY, TBw2SeasonBanner.State.FADE_OUT, TBw2SeasonBanner.State.END] as Array[int], "load, fade in, stay, fade out, end")
	check(b.opacity() < 0.1, "the last season blends into the map")
	b.free()
	b = _banner(1, 2)
	check_eq(_run_banner(b), 150, "spring to autumn shows summer and autumn: 150 frames (5 s)")
	var seasons: Array[int] = []
	for h: PackedInt32Array in b.history:
		if h[0] == TBw2SeasonBanner.State.LOAD:
			seasons.append(h[1])
	check_eq(seasons, [1, 2] as Array[int], "each season in turn")
	b.free()
	b = _banner(1, 1)
	for i: int in 30:
		b.step()
	b.skip()
	var rest: int = _run_banner(b)
	check(rest < 96 - 30 and b.done, "A skips the stay (%d frames left)" % rest)
	b.free()
	b = _banner(0, 0, TBw2SeasonBanner.Type.STANDALONE)
	check_eq(_run_banner(b), 216, "the standalone banner (game start): 30 + 120 + 60 + 6")
	b.free()
	b = _banner(0, 0)
	b.auto_advance = false
	var ticks: int = 0
	while not b.done and ticks < 1000:
		b.tick()
		ticks += 1
	check_eq(ticks, 192, "on a map the banner runs at 30 fps: one frame every two physics ticks")
	b.free()


func _seasonal_map(kind: TMapProperties.Kind) -> TesseraMap:
	var map: TesseraMap = TesseraMap.new()
	map.auto_tick = false
	var props: TBw2MapProperties = TBw2MapProperties.new()
	props.place_name_key = &"PLACE_ROUTE"
	props.kind = kind
	map.properties = props
	var player: TesseraPlayer = TesseraPlayer.new()
	player.camera_follow = false
	player.position = Vector2(8, 16)
	map.add_child(player)
	return map


func _test_warp_arrival() -> void:
	TPlaceName.reset()
	TSave.new_game()
	TBw2Season.month_override = 3
	TBw2Season.set_current(0)
	var indoor: TesseraMap = _seasonal_map(TMapProperties.Kind.INDOOR)
	root.add_child(indoor)
	await process_frame
	TBw2Season.on_map_entered(indoor, TMapTravel.Entry.WARP)
	check(TBw2Season.current() == 0 and TBw2Season.banner() == null, "indoors the season does not change")
	indoor.queue_free()
	await process_frame
	var route: TesseraMap = _seasonal_map(TMapProperties.Kind.ROUTE)
	root.add_child(route)
	await process_frame
	TPlaceName.reset()
	TBw2Season.on_map_entered(route, TMapTravel.Entry.CONNECTION)
	check_eq(TBw2Season.current(), 0, "walking in from a connected map does not change it either")
	TPlaceName.on_map_entered(route, TMapTravel.Entry.WARP)
	TBw2Season.on_map_entered(route, TMapTravel.Entry.WARP)
	check_eq(TBw2Season.current(), 2, "arriving through a warp at a seasonal route moves the world to the clock's season")
	var player: TesseraPlayer = route.get_players()[0]
	check(player.player_controller.is_locked(), "the player waits for the banner")
	check(TPlaceName.is_held(), "and so does the place name")
	await process_frame
	await process_frame
	var b: TBw2SeasonBanner = TBw2Season.banner()
	check(b != null and b.get_parent() == TMapOverlay.viewport(self, TMapOverlay.SEASON_LAYER), "the banner shows on the season overlay, over the warp fade")
	check(b != null and b.first_season == 1 and b.last_season == 2, "from summer to autumn")
	check(TPlaceName.popup() == null or not TPlaceName.popup().is_showing(), "no place name under it yet")
	b.skip()
	while TBw2Season.banner() != null:
		await physics_frame
	await process_frame
	check(not player.player_controller.is_locked(), "when it ends the player moves again")
	var p: TPlaceNamePopup = TPlaceName.popup()
	check(p != null and p.is_showing() and p is TBw2PlaceNamePopup, "and the B2W2 place name comes in")
	check(p is TBw2PlaceNamePopup and (p as TBw2PlaceNamePopup).season_icon != null, "with its season band")
	route.queue_free()
	await process_frame
