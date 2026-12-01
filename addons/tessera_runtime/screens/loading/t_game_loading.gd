class_name TGameLoading
extends RefCounted
## What the game finishes loading when the player leaves the title (Continue, New Game) and before
## the first map: the late boot scripts, which start compiling then (`TGameBoot.load_late`), the scenes
## of the screens still being warmed (`TGameScreens.warm`, the battle screen among them) and the
## tasks the modules register (the Pokémon module warms the battle simulator up). `run` opens the
## screen `loading` while it waits, when a module registered one, and then calls what the player
## chose. Each task runs once per run of the game, on the main thread, one after each drawn frame.

const SCREEN_ID: StringName = &"loading"

static var _tasks: Array[Callable] = []
static var _next: int = 0


## Adds a task (a named static function without arguments) to run once before the game starts.
static func register_task(task: Callable) -> void:
	if not _tasks.has(task):
		_tasks.append(task)


## Whether something is still to load: boot scripts, screens being warmed or tasks.
static func is_pending() -> bool:
	return not TGameBoot.is_complete() or TGameScreens.is_warming() or _next < _tasks.size()


## Runs the next task not yet run. False when none was left.
static func run_next_task() -> bool:
	if _next >= _tasks.size():
		return false
	var task: Callable = _tasks[_next]
	_next += 1
	if task.is_valid():
		task.call()
	return true


## Finishes loading behind the screen `loading` (or at once without one) and then calls `then`.
static func run(tree: SceneTree, then: Callable) -> void:
	if TGameScreens.has(SCREEN_ID) and TGameScreens.open(tree, SCREEN_ID, {"then": then}) != null:
		return
	finish_now()
	if then.is_valid():
		then.call()


## Finishes loading at once, without a screen.
static func finish_now() -> void:
	TGameBoot.ensure()
	TGameScreens.warm_now()
	while run_next_task():
		pass


## Forgets the tasks and what ran (tests).
static func reset() -> void:
	_tasks.clear()
	_next = 0
