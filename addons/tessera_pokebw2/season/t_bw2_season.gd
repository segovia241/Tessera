class_name TBw2Season
extends RefCounted
## The season of the world, as Black 2 / White 2 keeps it (`src/system/season.c`). The clock gives a
## target season: by default B2W2's, which changes every month (`(month - 1) % 4`: January, May and
## September are spring); the project setting `tessera/pokebw2/season/mode` can pick the
## meteorological seasons of the northern hemisphere or a fixed one. The world's season is saved
## with the game (a game var) and only moves to the target when the player arrives through a warp
## at a seasonal exterior map ([method TBw2MapProperties.is_seasonal]), as `EventMapChange_LoadSeasons`
## does; then the season banner shows every season that went by, and the place name waits for it.
@warning_ignore_start("integer_division")

enum Mode { MONTH_B2W2, METEOROLOGICAL, FIXED }

const COUNT: int = 4
const SETTING_MODE: String = "tessera/pokebw2/season/mode"
const SETTING_FIXED: String = "tessera/pokebw2/season/fixed"
const SETTING_BANNER: String = "tessera/pokebw2/season/banner"
const SAVE_VAR: StringName = &"pokebw2_season"
const SCREEN_ID: StringName = &"season_banner"
const SCENE: String = "res://addons/tessera_pokebw2/season/bw2_season_banner.tscn"


class Events:
	extends RefCounted
	signal changed(previous: int, season: int)


## A season forced over the clock (-1: the clock's).
static var forced: int = -1
## A month used instead of the system date (0: the date). For tests and the debug menu.
static var month_override: int = 0
static var _events: Events = Events.new()
static var _banner: TBw2SeasonBanner
static var _locked: Array[TPlayerController] = []
static var _pending: bool = false


static func events() -> Events:
	return _events


static func next(s: int) -> int:
	return posmod(s + 1, COUNT)


static func previous(s: int) -> int:
	return posmod(s - 1, COUNT)


static func of_month_b2w2(m: int) -> int:
	return posmod(m - 1, COUNT)


static func of_month_meteorological(m: int) -> int:
	return posmod(posmod(m, 12) / 3 + 3, COUNT)


static func mode() -> Mode:
	return int(ProjectSettings.get_setting(SETTING_MODE, Mode.MONTH_B2W2)) as Mode


static func month() -> int:
	if month_override > 0:
		return month_override
	return int(Time.get_date_dict_from_system().get("month", 1))


## The season the clock (or the setting, or [member forced]) asks for.
static func target() -> int:
	if forced >= 0:
		return posmod(forced, COUNT)
	match mode():
		Mode.METEOROLOGICAL:
			return of_month_meteorological(month())
		Mode.FIXED:
			return posmod(int(ProjectSettings.get_setting(SETTING_FIXED, 0)), COUNT)
	return of_month_b2w2(month())


## The world's season: the saved one, or the target in a game that has none yet.
static func current() -> int:
	var saved: int = TSave.state().get_var(SAVE_VAR, 0)
	if saved <= 0:
		return target()
	return posmod(saved - 1, COUNT)


static func set_current(s: int) -> void:
	var before: int = current()
	var value: int = posmod(s, COUNT)
	TSave.state().set_var(SAVE_VAR, value + 1)
	TBw2MapProperties.season = value as TBw2MapProperties.Season
	if before != value:
		_events.changed.emit(before, value)


static func has_pending() -> bool:
	return current() != target()


static func banner_enabled() -> bool:
	return bool(ProjectSettings.get_setting(SETTING_BANNER, true))


## Connected to [signal TMapTravel.Events.map_entered] by the module's boot.
static func on_map_entered(map: TesseraMap, entry: int) -> void:
	TBw2MapProperties.season = current() as TBw2MapProperties.Season
	if entry != TMapTravel.Entry.WARP:
		return
	var props: TBw2MapProperties = TBw2MapProperties.of(map)
	if props == null or not props.is_seasonal() or not has_pending():
		return
	var first: int = next(current())
	var last: int = target()
	set_current(last)
	TMapMusic.play_for(map)
	if banner_enabled():
		show_banner(map, first, last)


## Shows the banner of the seasons from `first` to `last` over `map`; the players wait and the place
## name waits until it ends.
static func show_banner(map: TesseraMap, first: int, last: int) -> void:
	TPlaceName.hold(_events)
	if is_instance_valid(_banner):
		_banner.queue_free()
	_banner = null
	_unlock()
	for player: TesseraPlayer in map.get_players():
		if player.player_controller != null:
			player.player_controller.lock(_events)
			_locked.append(player.player_controller)
	var tree: SceneTree = map.get_tree()
	var create: Callable = _create_banner.bind(tree, first, last)
	_pending = true
	if not tree.process_frame.is_connected(create):
		tree.process_frame.connect(create, CONNECT_ONE_SHOT)


static func banner() -> TBw2SeasonBanner:
	return _banner if is_instance_valid(_banner) and not _banner.done else null


## Whether no season banner is showing or about to show.
static func banner_done() -> bool:
	return not _pending and banner() == null


static func _create_banner(tree: SceneTree, first: int, last: int) -> void:
	_pending = false
	var path: String = TGameScreens.scene_path(SCREEN_ID)
	var packed: PackedScene = load(path if not path.is_empty() else SCENE) as PackedScene
	var node: TBw2SeasonBanner = packed.instantiate() as TBw2SeasonBanner if packed != null else null
	if node == null:
		push_error("TBw2Season: the season banner scene does not load")
		_release()
		return
	_banner = node
	node.setup(first, last, TBw2SeasonBanner.Type.FIELD)
	node.finished.connect(_on_banner_finished.bind(node), CONNECT_ONE_SHOT)
	TMapOverlay.viewport(tree, TMapOverlay.SEASON_LAYER).add_child(node)


static func _on_banner_finished(node: TBw2SeasonBanner) -> void:
	if node == _banner:
		_banner = null
	node.queue_free()
	_release()


static func _end_banner() -> void:
	_pending = false
	if is_instance_valid(_banner):
		_banner.queue_free()
	_banner = null
	_release()


static func _release() -> void:
	_unlock()
	TPlaceName.release(_events)


static func _unlock() -> void:
	for controller: TPlayerController in _locked:
		if controller != null:
			controller.unlock(_events)
	_locked.clear()


## Forgets the forced season, the month override and any banner (tests, new game).
static func reset() -> void:
	forced = -1
	month_override = 0
	_end_banner()
