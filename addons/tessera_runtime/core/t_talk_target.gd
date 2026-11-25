class_name TTalkTarget
extends TActorComponent
## Talk settings of one actor, attached as the component named NAME. Without it an actor turns to
## face whoever talks to it, as BW2's talk scripts do with ActorSetEyeToEye; `turns_to_talker = false`
## keeps its facing (BW2 scripts that skip that command, or actors with a locked facing).

const NAME: StringName = &"talk"

var turns_to_talker: bool = true


func _init(p_turns_to_talker: bool = true) -> void:
	turns_to_talker = p_turns_to_talker


static func of(actor: TActor) -> TTalkTarget:
	return actor.get_component(NAME) as TTalkTarget


static func turns(actor: TActor) -> bool:
	var t: TTalkTarget = of(actor)
	return t == null or t.turns_to_talker
