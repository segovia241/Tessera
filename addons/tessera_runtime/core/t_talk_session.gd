class_name TTalkSession
extends RefCounted
## One conversation, from the moment the talker presses interact to TTalk.end. `state` is WAITING
## while the target finishes the step it was taking (or, on a network client, until the authority
## confirms), ACTIVE once TTalk.started has fired, and ENDED after TTalk.ended. `peer` is 0 for a
## talker on this peer and the peer id for remote players' talks run by the authority.

const WAITING: int = 0
const ACTIVE: int = 1
const ENDED: int = 2

var talker: TActor
var target: TActor
var cell: Vector2i
var peer: int = 0
var state: int = WAITING
var refused: bool = false
var remote: bool = false
var held: Array[TActor] = []


func _init(p_talker: TActor, p_target: TActor, p_cell: Vector2i, p_peer: int = 0) -> void:
	talker = p_talker
	target = p_target
	cell = p_cell
	peer = p_peer


func is_waiting() -> bool:
	return state == WAITING


func is_active() -> bool:
	return state == ACTIVE


func is_ended() -> bool:
	return state == ENDED
