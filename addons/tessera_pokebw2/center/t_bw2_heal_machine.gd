@tool
class_name TBw2HealMachine
extends Node2D
## The healing machine of a Pokémon Center (Emerald's `FLDEFF_POKECENTER_HEAL`, with B2W2's ball
## count): placed on the machine's cell in a map. `play(count)` puts a Poké Ball on it for each party
## Pokémon (one every `PLACE_FRAMES`), waits, plays the healing jingle (`ME_ASA`) while the balls flash,
## and takes them away when it ends. A `TBw2HealMonitor` in the same map shows the party meanwhile.

signal finished

const BALL: Texture2D = preload("res://addons/tessera_pokebw2/art/center/pokeball_glow.png")
## Where each ball goes from the machine's top left (`sPokeballCoordOffsets`).
const OFFSETS: Array[Vector2] = [Vector2(0, 0), Vector2(6, 0), Vector2(0, 4), Vector2(6, 4), Vector2(0, 8), Vector2(6, 8)]
const PLACE_FRAMES: int = 25
const AFTER_PLACING: int = 32
const FLASH_FRAMES: int = 8
const FLASHES: int = 3
const JINGLE: String = "ME_ASA"
const MAX_BALLS: int = 6

## Where the first ball goes, from the node.
@export var first_ball: Vector2 = Vector2(2, -6)

var balls: int = 0
var flashing: bool = false
var lit: bool = false
var running: bool = false


## Runs the whole effect for `count` balls; await it (or `finished`).
func play(count: int) -> void:
	running = true
	balls = 0
	var target: int = clampi(count, 0, MAX_BALLS)
	for i: int in target:
		balls = i + 1
		queue_redraw()
		_sound("SE_BALL")
		await _frames(PLACE_FRAMES)
	await _frames(AFTER_PLACING)
	var monitors: Array[Node] = get_tree().get_nodes_in_group(TBw2HealMonitor.GROUP)
	for monitor: Node in monitors:
		(monitor as TBw2HealMonitor).show_party(TParty.current())
	var stream: AudioStream = TScript.fanfare_stream(JINGLE)
	var runner: TesseraMapScripts = TesseraMapScripts.of(_map()) if _map() != null else null
	if stream != null and runner != null:
		runner.play_fanfare(stream)
	flashing = true
	for flash: int in FLASHES * 4:
		lit = flash % 2 == 0
		queue_redraw()
		await _frames(FLASH_FRAMES)
	lit = false
	queue_redraw()
	while runner != null and runner.fanfare_playing():
		await get_tree().process_frame
	flashing = false
	balls = 0
	for monitor: Node in monitors:
		(monitor as TBw2HealMonitor).hide_party()
	queue_redraw()
	running = false
	finished.emit()


## Whether no healing is running (for a script's wait).
func is_done() -> bool:
	return not running


func _map() -> TesseraMap:
	var at: Node = get_parent()
	while at != null and not at is TesseraMap:
		at = at.get_parent()
	return at as TesseraMap


func _sound(sound_name: String) -> void:
	var stream: AudioStream = TScript.sound_stream(sound_name)
	if stream == null:
		return
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.stream = stream
	player.bus = TAudio.SFX
	player.finished.connect(player.queue_free)
	add_child(player)
	player.play()


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame


func _draw() -> void:
	for i: int in balls:
		var at: Vector2 = first_ball + OFFSETS[i] - Vector2(4, 4)
		draw_texture(BALL, at, Color(1.6, 1.6, 1.6) if lit else Color.WHITE)
	if Engine.is_editor_hint():
		draw_rect(Rect2(first_ball - Vector2(4, 4), Vector2(14, 16)), Color(1, 0.4, 0.4, 0.5), false)
