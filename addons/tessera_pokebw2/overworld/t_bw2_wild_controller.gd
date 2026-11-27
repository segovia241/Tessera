class_name TBw2WildController
extends TController
## How a wild Pokémon on the map moves on its own: now and then a step in a random direction,
## staying within `HOME_RADIUS` cells of where it came out (`FLY_RADIUS` for fliers) and where its
## locomotion lets it be (`TBw2WildProfile.fits`): walkers on encounter ground, swimmers and divers on
## water, floaters on either, fliers anywhere (over trees and water: they step past the map's
## collision, never into another character). A step into the player starts the battle.

const HOME_RADIUS: int = 3
const FLY_RADIUS: int = 5
const WAIT_MIN: int = 40
const WAIT_SPREAD: int = 90

var spawner: TBw2WildOverworld = null
var node: TBw2WildActor = null
var rng: TBw2EncounterRandom = null
var _wait: int = 0


func _init(p_spawner: TBw2WildOverworld = null, p_node: TBw2WildActor = null, p_seed: int = 0) -> void:
	spawner = p_spawner
	node = p_node
	rng = TBw2EncounterRandom.new(p_seed)
	_wait = WAIT_MIN + rng.lc(WAIT_SPREAD)


func update(world: TWorld, actor: TActor) -> void:
	if paused or actor.is_moving() or TBw2Encounters.is_busy() or TBw2WildBattle.is_running():
		return
	_wait -= 1
	if _wait > 0:
		return
	_wait = WAIT_MIN + rng.lc(WAIT_SPREAD)
	var dir: int = TDir.DOWN + rng.lc(4)
	var dest: Vector2i = actor.cell + TDir.vector(dir)
	if not fits(world, actor, dest):
		world.face(actor, dir)
		return
	if _free_mover() and world.actor_at(dest) == null:
		world.force_step(actor, dir, TMotion.WALK)
		return
	world.try_step(actor, dir, TMotion.WALK)


## Whether the Pokémon may step on `dest`: near home and where its locomotion lets it be.
func fits(world: TWorld, actor: TActor, dest: Vector2i) -> bool:
	var radius: int = FLY_RADIUS if _locomotion() == TBw2WildProfile.Locomotion.FLY else HOME_RADIUS
	if absi(dest.x - actor.home_cell.x) > radius or absi(dest.y - actor.home_cell.y) > radius:
		return false
	return TBw2WildProfile.fits(_locomotion(), world.grid, dest)


func _locomotion() -> TBw2WildProfile.Locomotion:
	return node.locomotion if node != null else TBw2WildProfile.Locomotion.WALK


## Fliers and floaters move past the map's collision and water (the profile says where they fit).
func _free_mover() -> bool:
	return _locomotion() == TBw2WildProfile.Locomotion.FLY or _locomotion() == TBw2WildProfile.Locomotion.FLOAT
