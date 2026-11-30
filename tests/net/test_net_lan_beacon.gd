extends TTest
## Finding rooms on the local network (`TNetLanBeacon`): a host's announcement reaches a game
## listening for the same game id, which lists it with its name, players and port, ignores other
## games, and forgets a room that went quiet.


func run() -> void:
	var finder: TNetLanBeacon = TNetLanBeacon.new()
	check_eq(finder.listen("tessera-test"), OK, "listening for rooms")
	var host: TNetLanBeacon = TNetLanBeacon.new()
	var other: TNetLanBeacon = TNetLanBeacon.new()
	var changes: Array[int] = [0]
	finder.rooms_changed.connect(func() -> void: changes[0] += 1)
	host.announce("tessera-test", "room1", "Nate", 2, 8, 47812)
	other.announce("another-game", "room2", "Cheren", 1, 4, 47800)
	for i: int in 120:
		finder.poll()
		if not finder.rooms.is_empty():
			break
		await process_frame
	await process_frame
	finder.poll()
	check_eq(finder.rooms.size(), 1, "the room of this game is listed, not the other game's")
	var room: TNetLanBeacon.Room = finder.rooms[0] if not finder.rooms.is_empty() else null
	check(room != null and room.name == "Nate" and room.players == 2 and room.max_players == 8 and room.port == 47812,
		"with its host's name, players and port")
	check(room != null and not room.address.is_empty(), "and the address it came from (%s)" % [room.address if room != null else ""])
	check(changes[0] >= 1, "rooms_changed told the screen")
	host.announce("tessera-test", "room1", "Nate", 3, 8, 47812)
	for i: int in 10:
		finder.poll()
		await process_frame
	check(room != null and room.players == 2, "a second announcement within the second is not sent")
	if room != null:
		room.heard_ms -= TNetLanBeacon.ROOM_TIMEOUT_MS + 1
	finder.poll()
	check(finder.rooms.is_empty(), "a room not heard from for a while is forgotten")
	finder.close()
	host.close()
	other.close()
	check(not finder.is_listening(), "closing stops listening")
