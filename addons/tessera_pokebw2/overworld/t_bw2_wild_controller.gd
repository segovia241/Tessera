class_name TBw2WildController
extends TController
## How a wild Pokémon on the map moves on its own and reacts to the player.
##
## Wandering: now and then a step in a random direction, within `HOME_RADIUS` cells of where it came
## out (`FLY_RADIUS` for fliers) and where its locomotion lets it be (`TBw2WildProfile.fits`). Fliers
## and floaters step past the map's collision, never into another character.
##
## Noticing (every `LOOK_TICKS`): it sees the player straight ahead, up to `SIGHT` cells in a line
## three cells wide (`STEALTH_SIGHT` while the player walks in tall grass, as Legends: Arceus' cover),
## and hears them `HEAR_RUN` cells around when they run (`HEAR_WALK` walking). A player who sneaks
## (`TPlayerController.is_sneaking`, the `sneak` button) is neither seen nor heard. Then, by its
## behavior (`TBw2WildProfile.Behavior`): ignores them; flees (a worried balloon, walking away for
## `FLEE_TICKS` or `FLEE_DISTANCE` cells, then it calms down there, still to be caught: Kuronia's
## owner asked for shy Pokémon that can be reached); comes closer walking ("?"); or charges running
## (angry). A
## chaser next to the player starts the battle; one left `GIVE_UP_DISTANCE` behind wanders again
## from there. After calming down or giving up it does not notice the player again for
## `CALM_TICKS`, so a shy Pokémon that cannot get away does not react over and over. Asleep (at night): it stays, "…" over it, until the player touches it.

enum Mode { WANDER, CHASE, FLEE, ASLEEP }

const HOME_RADIUS: int = 3
const FLY_RADIUS: int = 5
const WAIT_MIN: int = 40
const WAIT_SPREAD: int = 90
const LOOK_TICKS: int = 8
const SIGHT: int = 4
const STEALTH_SIGHT: int = 2
const HEAR_WALK: int = 1
const HEAR_RUN: int = 4
const FLEE_TICKS: int = 90
const FLEE_DISTANCE: int = 4
const GIVE_UP_DISTANCE: int = 10
const CALM_TICKS: int = 240

var spawner: TBw2WildOverworld = null
var node: TBw2WildActor = null
var rng: TBw2EncounterRandom = null
var behavior: TBw2WildProfile.Behavior = TBw2WildProfile.Behavior.IGNORE
var mode: Mode = Mode.WANDER
var _wait: int = 0
var _ticks: int = 0
var _fled_ticks: int = 0
var _calm: int = 0


func _init(p_spawner: TBw2WildOverworld = null, p_node: TBw2WildActor = null, p_seed: int = 0) -> void:
	spawner = p_spawner
	node = p_node
	rng = TBw2EncounterRandom.new(p_seed)
	_wait = WAIT_MIN + rng.lc(WAIT_SPREAD)
	if node != null and node.pokemon != null:
		behavior = TBw2WildProfile.behavior(node.pokemon.species)


## Puts it to sleep (it stays until touched).
func fall_asleep() -> void:
	mode = Mode.ASLEEP
	if node != null:
		node.show_emote(TBw2WildEmote.Kind.SLEEP)


func update(world: TWorld, actor: TActor) -> void:
	if paused or TBw2Encounters.is_busy() or TBw2WildBattle.is_running() or mode == Mode.ASLEEP:
		return
	_ticks += 1
	if _calm > 0:
		_calm -= 1
	var player: TActor = _player()
	if mode == Mode.WANDER and _calm == 0 and player != null and _ticks % LOOK_TICKS == 0 and notices(world, actor, player):
		react(world, actor, player)
	if actor.is_moving():
		return
	match mode:
		Mode.CHASE:
			_chase(world, actor, player)
		Mode.FLEE:
			_flee(world, actor, player)
		_:
			_wander(world, actor)


## Whether it notices `player` now: seen ahead or heard around.
func notices(world: TWorld, actor: TActor, player: TActor) -> bool:
	var steering: TPlayerController = player.controller as TPlayerController
	if steering != null and steering.is_sneaking(player):
		return false
	var offset: Vector2i = player.cell - actor.cell
	var running: bool = player.is_moving() and player.motion == TMotion.RUN
	if _distance(Vector2i.ZERO, offset) <= (HEAR_RUN if running else HEAR_WALK):
		return true
	var ahead: Vector2i = TDir.vector(actor.facing)
	var along: int = offset.x * ahead.x + offset.y * ahead.y
	var across: int = absi(offset.x * ahead.y - offset.y * ahead.x)
	var hidden: bool = world.grid.is_tall_grass(player.cell) and not running
	return along >= 1 and along <= (STEALTH_SIGHT if hidden else SIGHT) and across <= 1


## What it does on noticing the player, by its behavior.
func react(world: TWorld, actor: TActor, player: TActor) -> void:
	if behavior == TBw2WildProfile.Behavior.IGNORE:
		return
	world.face(actor, _toward(actor.cell, player.cell))
	match behavior:
		TBw2WildProfile.Behavior.FLEE:
			node.show_emote(TBw2WildEmote.Kind.WORRIED)
		TBw2WildProfile.Behavior.APPROACH:
			node.show_emote(TBw2WildEmote.Kind.CURIOUS)
		_:
			node.show_emote(TBw2WildEmote.Kind.ANGRY)
	if behavior == TBw2WildProfile.Behavior.FLEE:
		mode = Mode.FLEE
		_fled_ticks = 0
	else:
		mode = Mode.CHASE
		_wait = LOOK_TICKS


func _wander(world: TWorld, actor: TActor) -> void:
	_wait -= 1
	if _wait > 0:
		return
	_wait = WAIT_MIN + rng.lc(WAIT_SPREAD)
	var dir: int = TDir.DOWN + rng.lc(4)
	if not fits(world, actor, actor.cell + TDir.vector(dir)):
		world.face(actor, dir)
		return
	_step(world, actor, dir, TMotion.WALK)


func _chase(world: TWorld, actor: TActor, player: TActor) -> void:
	if player == null or _distance(actor.cell, player.cell) > GIVE_UP_DISTANCE:
		_calm_down(actor)
		return
	var offset: Vector2i = player.cell - actor.cell
	if absi(offset.x) + absi(offset.y) == 1:
		world.face(actor, _toward(actor.cell, player.cell))
		spawner.encounter(node)
		return
	_wait -= 1
	if _wait > 0:
		return
	_wait = 0 if behavior == TBw2WildProfile.Behavior.AGGRESSIVE else LOOK_TICKS
	var speed: int = TMotion.RUN if behavior == TBw2WildProfile.Behavior.AGGRESSIVE else TMotion.WALK
	for dir: int in _dirs_toward(actor.cell, player.cell):
		if _may_chase_on(world, actor.cell + TDir.vector(dir)) and _step(world, actor, dir, speed):
			return


func _flee(world: TWorld, actor: TActor, player: TActor) -> void:
	_fled_ticks += 1
	if player == null or _fled_ticks > FLEE_TICKS or _distance(actor.cell, player.cell) >= FLEE_DISTANCE:
		_calm_down(actor)
		return
	var dirs: Array[int] = []
	for dir: int in _dirs_toward(actor.cell, player.cell):
		dirs.append(TDir.opposite(dir))
	for dir: int in [TDir.DOWN, TDir.UP, TDir.LEFT, TDir.RIGHT]:
		if not dirs.has(dir) and not _dirs_toward(actor.cell, player.cell).has(dir):
			dirs.append(dir)
	for dir: int in dirs:
		if _may_chase_on(world, actor.cell + TDir.vector(dir)) and _step(world, actor, dir, TMotion.WALK):
			return


func _calm_down(actor: TActor) -> void:
	mode = Mode.WANDER
	actor.home_cell = actor.cell
	_calm = CALM_TICKS
	_wait = WAIT_MIN + rng.lc(WAIT_SPREAD)


## A step `dir`; fliers and floaters past the map's collision. True when it moved.
func _step(world: TWorld, actor: TActor, dir: int, speed: int) -> bool:
	var dest: Vector2i = actor.cell + TDir.vector(dir)
	if _free_mover():
		if world.actor_at(dest) != null:
			return false
		world.force_step(actor, dir, speed)
		return true
	return world.try_step(actor, dir, speed) == TCollision.NONE


## Whether the Pokémon may step on `dest` while wandering: near home and where it fits.
func fits(world: TWorld, actor: TActor, dest: Vector2i) -> bool:
	var radius: int = FLY_RADIUS if _locomotion() == TBw2WildProfile.Locomotion.FLY else HOME_RADIUS
	if absi(dest.x - actor.home_cell.x) > radius or absi(dest.y - actor.home_cell.y) > radius:
		return false
	return TBw2WildProfile.fits(_locomotion(), world.grid, dest)


## Chasing or fleeing it may leave its home and its grass, but surfers stay in water and walkers
## out of it.
func _may_chase_on(world: TWorld, dest: Vector2i) -> bool:
	var grid: TMapGrid = world.grid
	match _locomotion():
		TBw2WildProfile.Locomotion.FLY:
			return grid.is_inside(dest)
		TBw2WildProfile.Locomotion.SURF:
			return grid.is_water(dest)
		TBw2WildProfile.Locomotion.FLOAT:
			return grid.is_inside(dest) and not grid.is_blocked(dest)
	return grid.is_inside(dest) and not grid.is_water(dest)


func _locomotion() -> TBw2WildProfile.Locomotion:
	return node.locomotion if node != null else TBw2WildProfile.Locomotion.WALK


func _free_mover() -> bool:
	return _locomotion() == TBw2WildProfile.Locomotion.FLY or _locomotion() == TBw2WildProfile.Locomotion.FLOAT


func _player() -> TActor:
	var player: TesseraPlayer = TBw2Encounters.local_player(spawner.map) if spawner != null else null
	return player.actor if player != null else null


## The directions toward `to`, the longer axis first.
static func _dirs_toward(from: Vector2i, to: Vector2i) -> Array[int]:
	var offset: Vector2i = to - from
	var horizontal: int = TDir.RIGHT if offset.x > 0 else TDir.LEFT
	var vertical: int = TDir.DOWN if offset.y > 0 else TDir.UP
	var out: Array[int] = []
	if absi(offset.x) >= absi(offset.y):
		out.append(horizontal)
		if offset.y != 0:
			out.append(vertical)
	else:
		out.append(vertical)
		if offset.x != 0:
			out.append(horizontal)
	return out


static func _toward(from: Vector2i, to: Vector2i) -> int:
	var dirs: Array[int] = _dirs_toward(from, to)
	return dirs[0] if not dirs.is_empty() else TDir.DOWN


static func _distance(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))
