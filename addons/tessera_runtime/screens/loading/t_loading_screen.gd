class_name TLoadingScreen
extends TGameScreen
## The screen `loading` (`TGameLoading.run`): shown while the boot scripts finish, the screens'
## scenes are warmed (`warm_budget_msec` of each frame) and the loading tasks run; then it calls
## the `then` it was opened with (Continue, New Game), which closes it with the rest of the
## screens, and it closes itself when `then` leaves it open. What it shows is in the scene (a
## module's, such as the Pokémon module's wait icon); it takes no input.


## Milliseconds of each frame spent loading the scenes of screens still being warmed.
@export var warm_budget_msec: int = 8


func _opened() -> void:
	_load.call_deferred()


func _action(_action_name: StringName) -> bool:
	return true


func _load() -> void:
	var tree: SceneTree = get_tree()
	TGameBoot.begin()
	await tree.process_frame
	while not TGameBoot.is_complete():
		await tree.process_frame
	while TGameScreens.is_warming():
		TGameScreens.warm_for(warm_budget_msec)
		await tree.process_frame
	while TGameLoading.run_next_task():
		await tree.process_frame
	var then: Callable = args.get("then", Callable()) as Callable
	if then.is_valid():
		then.call()
	if is_instance_valid(self) and is_inside_tree() and not is_queued_for_deletion():
		close()
