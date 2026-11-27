class_name TBw2WildController
extends TController
## How a wild Pokémon on the map moves on its own: now and then a step in a random direction,
## staying within `HOME_RADIUS` cells of where it came out and on its kind of ground (walking ones on
## encounter ground, swimming ones on water). A step into the player starts the battle.

const HOME_RADIUS: int = 3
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
	world.try_step(actor, dir, TMotion.WALK)


## Whether the Pokémon may step on `dest`: near home and on its ground.
func fits(world: TWorld, actor: TActor, dest: Vector2i) -> bool:
	if absi(dest.x - actor.home_cell.x) > HOME_RADIUS or absi(dest.y - actor.home_cell.y) > HOME_RADIUS:
		return false
	var grid: TMapGrid = world.grid
	if not grid.is_inside(dest):
		return false
	if node != null and node.state == TBw2OverworldArt.State.SWIM:
		return grid.is_water(dest)
	return TBw2Encounters.has_encounters(grid.behavior_at(dest)) and not grid.is_water(dest)
