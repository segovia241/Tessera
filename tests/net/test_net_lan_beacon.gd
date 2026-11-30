extends TTest
## Finding rooms on the local network (`TNetLanBeacon`): a host's announcement reaches a game
## listening for the same game id, which lists it with its name, players and port, ignores other
## games, and forgets a room that went quiet; a second game on the same computer, which cannot get
## the announcement port, still finds the room by asking (the host answers its query).


func run() -> void:
	var finder: TNetLanBeacon = TNetLanBeacon.new()
	check_eq(finder.listen("tessera-test"), OK, "listening for rooms")
	check(finder.hears_announcements(), "the first game gets the announcement port")
	var second: TNetLanBeacon = TNetLanBeacon.new()
	check_eq(second.listen("tessera-test"), OK, "a second game on the same computer listens too")
	check(not second.hears_announcements(), "on another port, so it only gets answers")
	var host: TNetLanBeacon = TNetLanBeacon.new()
	var other: TNetLanBeacon = TNetLanBeacon.new()
	var changes: Array[int] = [0]
	finder.rooms_changed.connect(func() -> void: changes[0] += 1)
	for i: int in 180:
		host.announce("tessera-test", "room1", "Nate", 2, 8, 47812)
		other.announce("another-game", "room2", "Cheren", 1, 4, 47800)
		finder.poll()
		second.poll()
		if not finder.rooms.is_empty() and not second.rooms.is_empty():
			break
		await process_frame
	check_eq(finder.rooms.size(), 1, "the room of this game is listed, not the other game's")
	var room: TNetLanBeacon.Room = finder.rooms[0] if not finder.rooms.is_empty() else null
	check(room != null and room.name == "Nate" and room.players == 2 and room.max_players == 8 and room.port == 47812,
		"with its host's name, players and port")
	check(room != null and not room.address.is_empty(), "and the address it came from (%s)" % [room.address if room != null else ""])
	check(changes[0] >= 1, "rooms_changed told the screen")
	check(second.rooms.size() == 1 and second.rooms[0].name == "Nate", "the second game found it by asking")
	var players_before: int = room.players if room != null else -1
	host.announce("tessera-test", "room1", "Nate", 3, 8, 47812)
	for i: int in 5:
		finder.poll()
		await process_frame
	check(room != null and room.players == players_before, "a second announcement within the second is not sent")
	if room != null:
		room.heard_ms -= TNetLanBeacon.ROOM_TIMEOUT_MS + 1
	finder.poll()
	check(finder.rooms.is_empty(), "a room not heard from for a while is forgotten")
	for beacon: TNetLanBeacon in [finder, second, host, other]:
		beacon.close()
	check(not finder.is_listening(), "closing stops listening")
	check(TNetRoomSignaling.normalize(" k7q2-xm ") == "K7Q2XM" and TNetRoomSignaling.normalize("K7Q2X0").is_empty() and TNetRoomSignaling.normalize("ABC").is_empty(),
		"room codes are read in any case, without spaces or dashes, and only from their alphabet")
	var code: String = TNetRoomSignaling.new_code()
	check(code.length() == TNetRoomSignaling.CODE_LENGTH and TNetRoomSignaling.normalize(code) == code, "a new room code is valid (%s)" % code)
