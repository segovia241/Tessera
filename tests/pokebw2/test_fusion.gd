extends TTest
## Fusions out of battle (`TBw2Fusion`): Kyurem with Zekrom by the DNA Splicers becomes Kyurem-Black,
## Zekrom leaves the party and is kept inside it (saved), Glaciate and Scary Face become Freeze Shock and
## Fusion Bolt; separating gives everything back. Necrozma and Calyrex by their own items; a wrong item
## or partner does nothing; the fusion items carry the fusion's field effect.


func run() -> void:
	TGameBoot.ensure()
	TBw2Fusion.forget()
	var party: TParty = TParty.new()
	var kyurem: TPokemon = TPokemon.create("Kyurem", 50)
	kyurem.moves = PackedStringArray(["glaciate", "scaryface", "dragonpulse"])
	kyurem.move_pp = PackedInt32Array([10, 10, 10])
	kyurem.pp_ups = PackedInt32Array([0, 0, 0])
	var zekrom: TPokemon = TPokemon.create("Zekrom", 50)
	party.add(kyurem)
	party.add(zekrom)
	check(TBw2Fusion.works_on(kyurem, "dnasplicers") and not TBw2Fusion.works_on(kyurem, "nsolarizer"), "the DNA Splicers work on Kyurem, the N-Solarizer does not")
	check(not TBw2Fusion.fuse(kyurem, zekrom, "nsolarizer", party), "a wrong item does not fuse them")
	check(TBw2Fusion.fuse(kyurem, zekrom, "dnasplicers", party), "Kyurem and Zekrom fuse")
	check_eq(kyurem.species, "Kyurem-Black", "into Kyurem-Black")
	check(party.size() == 1 and party.at(0) == kyurem, "Zekrom left the party")
	check_eq(kyurem.moves, PackedStringArray(["freezeshock", "fusionbolt", "dragonpulse"]), "Glaciate and Scary Face became Freeze Shock and Fusion Bolt")
	var saved: TPokemon = TPokemon.from_dict(JSON.parse_string(JSON.stringify(kyurem.to_dict())) as Dictionary)
	check(saved.species == "Kyurem-Black" and str(saved.fused.get("species", "")) == "Zekrom" and str(saved.fused.get("fused_from", "")) == "Kyurem",
		"the save keeps Zekrom inside it")
	check(TBw2Fusion.works_on(kyurem, "dnasplicers"), "the DNA Splicers work on the fused one (to separate)")
	check(TBw2Fusion.separate(kyurem, party), "they separate")
	check(kyurem.species == "Kyurem" and kyurem.fused.is_empty(), "Kyurem again")
	check_eq(kyurem.moves, PackedStringArray(["glaciate", "scaryface", "dragonpulse"]), "its moves back")
	check(party.size() == 2 and party.at(1).species == "Zekrom" and party.at(1).level == 50, "Zekrom back in the party")
	var full: TParty = TParty.new()
	var fused: TPokemon = TPokemon.create("Kyurem", 50)
	full.add(fused)
	var reshiram: TPokemon = TPokemon.create("Reshiram", 50)
	full.add(reshiram)
	TBw2Fusion.fuse(fused, reshiram, "dnasplicers", full)
	check_eq(fused.species, "Kyurem-White", "with Reshiram, Kyurem-White")
	for i: int in 5:
		full.add(TPokemon.create("Rattata", 5))
	check(not TBw2Fusion.separate(fused, full), "a full party cannot take the partner back")
	var necrozma: TPokemon = TPokemon.create("Necrozma", 60)
	var solgaleo: TPokemon = TPokemon.create("Solgaleo", 60)
	var lunala: TPokemon = TPokemon.create("Lunala", 60)
	var light: TParty = TParty.new()
	for member: TPokemon in [necrozma, solgaleo, lunala]:
		light.add(member)
	check(not TBw2Fusion.fuse(necrozma, lunala, "nsolarizer", light), "the N-Solarizer does not fuse Necrozma with Lunala")
	check(TBw2Fusion.fuse(necrozma, solgaleo, "nsolarizer", light) and necrozma.species == "Necrozma-Dusk-Mane", "Necrozma with Solgaleo: Dusk Mane")
	var calyrex: TPokemon = TPokemon.create("Calyrex", 80)
	var spectrier: TPokemon = TPokemon.create("Spectrier", 75)
	var king: TParty = TParty.new()
	king.add(calyrex)
	king.add(spectrier)
	check(TBw2Fusion.fuse(calyrex, spectrier, "reinsofunity", king) and calyrex.species == "Calyrex-Shadow", "Calyrex with Spectrier: Shadow Rider")
	for id: StringName in [&"dnasplicers", &"nsolarizer", &"nlunarizer", &"reinsofunity"]:
		var item: TItem = TItems.item(id)
		check(item != null and item.field_effect == TBw2Fusion.EFFECT and TItemUse.can_use(item), "%s can be used from the Bag to fuse" % id)
	check(TItems.item(&"nsolarizer").name == "N-Solarizer", "the N-Solarizer's name")
