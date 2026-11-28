extends TTest


func run() -> void:
	TGameBoot.ensure()
	var boxes: TPokemonBoxes = TPokemonBoxes.new()
	check(boxes.boxes.size() == 24 and boxes.boxes[0].size() == 30 and boxes.count() == 0, "boxes: 24 boxes of 30 empty slots")
	var a: TPokemon = TPokemon.create("Snivy", 5)
	var b: TPokemon = TPokemon.create("Tepig", 5)
	var c: TPokemon = TPokemon.create("Oshawott", 5)
	check(boxes.deposit(a) == 0 and boxes.deposit(b) == 0 and boxes.at(0, 1) == b, "deposit: the first free slots of box 1")
	boxes.take(0, 0)
	check(boxes.at(0, 0) == null and boxes.at(0, 1) == b, "take: leaves a gap, the others keep their place")
	check(boxes.deposit(c) == 0 and boxes.at(0, 0) == c, "deposit: fills the gap first")
	boxes.move(0, 1, 3, 29)
	check(boxes.at(0, 1) == null and boxes.at(3, 29) == b, "move: to another box's slot")
	boxes.swap(0, 0, 3, 29)
	check(boxes.at(0, 0) == b and boxes.at(3, 29) == c, "swap: two slots")
	boxes.set_box_name(2, "Favs")
	boxes.set_wallpaper(2, 7)
	check(boxes.box_name(2) == "Favs" and boxes.wallpaper(2) == 7 and boxes.wallpaper(1) == 1, "box: name and wallpaper")
	var copy: TPokemonBoxes = TPokemonBoxes.new()
	copy.read(boxes.write())
	check(copy.at(0, 0).species == "Snivy" or copy.at(0, 0).species == b.species, "save: read back")
	check(copy.at(0, 1) == null and copy.at(3, 29).species == "Oshawott" and copy.box_name(2) == "Favs" and copy.wallpaper(2) == 7, "save: gaps, names and wallpapers kept")
	var old: TPokemonBoxes = TPokemonBoxes.new()
	old.read({"boxes": [[a.to_dict(), b.to_dict()]], "names": ["Old"]})
	check(old.at(0, 0).species == "Snivy" and old.at(0, 1).species == "Tepig" and old.at(0, 2) == null and old.box_name(0) == "Old", "version 1: lists without gaps read as the first slots")
	for box: int in 24:
		for slot: int in 30:
			boxes.put(box, slot, a)
	check(boxes.is_full() and boxes.deposit(b) == -1, "full: nowhere to deposit")
