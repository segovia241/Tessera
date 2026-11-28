class_name TSurf
extends RefCounted
## Field Surf. A player who presses interact facing water it can hop onto is handed to the asker a
## module registers (`set_asker`), which asks and calls `start`. `start` shows the mount on the water,
## waits `WAIT_TICKS` and hops the player onto it; landing is the core's `LEAVE_WATER` hop. The
## surfing state is `TActor.swimming`, which the network already replicates, and every
## `TesseraActor` draws it (surf sheet, mount, bobbing) and reports it with `set_surfing`.

const WAIT_TICKS: int = 15
const SEARCH_RADIUS: int = 24

static var _asker: Callable = Callable()
static var _busy: Dictionary[int, bool] = {}


## `asker.call(player: TesseraPlayer)` runs when the player presses interact facing water it can
## surf on; it decides (and asks) and calls `TSurf.start(player)`. An empty Callable removes it.
static func set_asker(p_asker: Callable) -> void:
	_asker = p_asker


static func asker() -> Callable:
	return _asker


## The water cell `actor` would hop onto, or `Vector2i(-1, -1)` when it cannot start surfing there.
static func water_ahead(world: TWorld, actor: TActor) -> Vector2i:
	var none: Vector2i = Vector2i(-1, -1)
	if world == null or actor == null or actor.swimming or actor.is_moving():
		return none
	var front: Vector2i = actor.cell + TDir.vector(actor.facing)
	if not world.grid.is_inside(front) or not world.grid.is_water(front) or world.grid.is_blocked(actor.cell):
		return none
	if world.check_step(actor, actor.facing, TMotion.HOP) != TCollision.NONE:
		return none
	return front


static func faces_water(world: TWorld, actor: TActor) -> bool:
	return water_ahead(world, actor) != Vector2i(-1, -1)


static func is_busy(player: TesseraActor) -> bool:
	return player != null and _busy.has(player.get_instance_id())


## Interact found nobody: hands the player to the asker when it faces surfable water. True when it did.
static func on_interact(player: TesseraPlayer) -> bool:
	if not _asker.is_valid() or player == null or player.map == null or is_busy(player):
		return false
	if not faces_water(player.map.world, player.actor):
		return false
	_asker.call(player)
	return true


## Starts surfing: the mount appears on the water, and after `WAIT_TICKS` the player hops onto it.
## Locks the player's controller until the hop ends. Returns false when it could not start.
static func start(player: TesseraActor) -> bool:
	if player == null or player.map == null or player.actor == null or is_busy(player):
		return false
	var map: TesseraMap = player.map
	var actor: TActor = player.actor
	var cell: Vector2i = water_ahead(map.world, actor)
	if cell == Vector2i(-1, -1):
		return false
	var id: int = player.get_instance_id()
	_busy[id] = true
	var owner: TSurf = TSurf.new()
	var controller: TPlayerController = actor.controller as TPlayerController
	if controller != null:
		controller.lock(owner)
	var dir: int = actor.facing
	player.show_surf_mount_at(cell)
	for i: int in WAIT_TICKS:
		await player.get_tree().physics_frame
		if not is_instance_valid(player) or player.actor != actor:
			_busy.erase(id)
			return false
	player.clear_surf_mount()
	var result: int = map.world.try_step(actor, dir, TMotion.HOP)
	while result == TCollision.NONE and is_instance_valid(player) and actor.is_moving():
		await player.get_tree().physics_frame
	if controller != null:
		controller.unlock(owner)
	_busy.erase(id)
	return result == TCollision.NONE


## Puts the actor on the nearest free water cell, already surfing (for the debug menu and tests).
static func place_on_water(player: TesseraActor) -> bool:
	return _place(player, true)


## Puts a surfing actor on the nearest free land cell, on foot.
static func place_on_land(player: TesseraActor) -> bool:
	return _place(player, false)


static func nearest(world: TWorld, actor: TActor, water: bool) -> Vector2i:
	var g: TMapGrid = world.grid
	for radius: int in range(0, SEARCH_RADIUS + 1):
		for dy: int in range(-radius, radius + 1):
			for dx: int in range(-radius, radius + 1):
				if maxi(absi(dx), absi(dy)) != radius:
					continue
				var c: Vector2i = actor.cell + Vector2i(dx, dy)
				if not g.is_inside(c) or g.is_blocked(c) or g.is_water(c) != water:
					continue
				if TBehavior.flags(g.behavior_at(c)) & (TBehavior.F_LEDGE | TBehavior.F_COUNTER):
					continue
				var other: TActor = world.actor_at(c)
				if other != null and other != actor:
					continue
				return c
	return Vector2i(-1, -1)


static func _place(player: TesseraActor, water: bool) -> bool:
	if player == null or player.map == null or player.actor == null:
		return false
	var world: TWorld = player.map.world
	var actor: TActor = player.actor
	var cell: Vector2i = nearest(world, actor, water)
	if cell == Vector2i(-1, -1):
		return false
	world.place_actor(actor, cell, actor.facing)
	actor.swimming = water
	player.clear_surf_mount()
	return true
