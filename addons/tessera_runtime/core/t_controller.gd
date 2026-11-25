class_name TController
extends RefCounted
## Decides an actor's next motion each tick. Actors without a controller only move when something
## calls TWorld.try_step or TWorld.force_step (scripts, network replication).

var paused: bool = false


func update(_world: TWorld, _actor: TActor) -> void:
	pass


func on_step_finished(_world: TWorld, _actor: TActor) -> void:
	pass
