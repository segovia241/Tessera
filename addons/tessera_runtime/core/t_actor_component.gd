class_name TActorComponent
extends RefCounted
## Extra per-actor data and hooks, attached with TActor.add_component instead of subclassing TActor.


func on_added(_world: TWorld, _actor: TActor) -> void:
	pass


func tick(_world: TWorld, _actor: TActor) -> void:
	pass


func on_step_started(_world: TWorld, _actor: TActor, _from_cell: Vector2i, _dir: int, _speed: int) -> void:
	pass


func on_step_finished(_world: TWorld, _actor: TActor) -> void:
	pass
