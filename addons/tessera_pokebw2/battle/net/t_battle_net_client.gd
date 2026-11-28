class_name TBattleNetClient
extends TBattleClient
## A seat in a battle that runs on the multiplayer host. It receives only what its side may see and
## its own requests; choices travel to the host tagged with the request id. `side` is "" for a
## spectator, who gets the public events only and cannot choose. Made by `TBattleNet`. In a team
## battle against the computer `seat` is the partner seat ("p1a", "p1b"), `partner_peer` the other
## player of the side and `opponent_peer` 0 (the computer runs on the host).

@warning_ignore("unused_signal")
signal partner_left

var battle_id: int = 0
var opponent_peer: int = 0
var partner_peer: int = 0

var _net: WeakRef
var _active: bool = true


func _init(net: TBattleNet, p_battle_id: int, p_seat: String, p_format: String, p_opponent: int) -> void:
	_net = weakref(net)
	battle_id = p_battle_id
	seat = p_seat
	side = TBattleSetup.side_of(p_seat)
	if p_seat.length() == 3:
		slots.append(TBattleSetup.PARTNER_LETTERS.find(p_seat[2]))
	format = p_format
	opponent_peer = p_opponent


func choose(choice: String) -> void:
	var net: TBattleNet = _net.get_ref() as TBattleNet
	if net != null and _active and not side.is_empty():
		net.send_choice(self, choice)


func undo() -> void:
	var net: TBattleNet = _net.get_ref() as TBattleNet
	if net != null and _active and not side.is_empty():
		net.send_undo(self)


func forfeit() -> void:
	var net: TBattleNet = _net.get_ref() as TBattleNet
	if net != null and _active:
		net.send_forfeit(self)


func is_active() -> bool:
	return _active


func is_spectator() -> bool:
	return side.is_empty()


func finish(winner: String, reason: String) -> void:
	if not _active:
		return
	_active = false
	end_reason = reason
	ended.emit(winner)
