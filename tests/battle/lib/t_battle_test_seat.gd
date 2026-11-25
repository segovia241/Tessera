class_name TBattleTestSeat
extends RefCounted
## A test player on a TBattleClient: keeps what it received and, with `autoplay`, answers every
## request with a seeded TBattleRandomAI.

var client: TBattleClient
var bot: TBattleRandomAI
var events: Array[TBattleEvent] = []
var requests: Array[TBattleRequest] = []
var rejections: PackedStringArray = PackedStringArray()
var winner: String = ""
var ended: int = 0
var autoplay: bool = true


func _init(p_client: TBattleClient, bot_seed: String) -> void:
	client = p_client
	bot = TBattleRandomAI.new(bot_seed)
	client.events_received.connect(_on_events)
	client.request_received.connect(_on_request)
	client.choice_rejected.connect(_on_rejected)
	client.ended.connect(_on_ended)


func _on_events(list: Array[TBattleEvent]) -> void:
	events.append_array(list)


func _on_rejected(message: String) -> void:
	rejections.append(message)


func _on_ended(name: String) -> void:
	winner = name
	ended += 1


func _on_request(request: TBattleRequest) -> void:
	requests.append(request)
	if autoplay and not request.is_wait():
		client.choose(bot.choose(request))


func text() -> String:
	var lines: PackedStringArray = PackedStringArray()
	for event: TBattleEvent in events:
		lines.append(event.line)
	return "\n".join(lines)
