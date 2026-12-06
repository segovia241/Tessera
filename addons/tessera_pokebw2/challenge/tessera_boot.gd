extends RefCounted


static func boot() -> void:
	TBw2LevelCap.define()
	TBw2LevelCap.register_script()
	TBw2Nuzlocke.define()
	TBw2Randomizer.define()
	TBw2Randomizer.register_script()
	TBw2ChallengeSection.shared()
	TBw2CaptureZones.connect_events()
	var entry: TStartMenu.Entry = TStartMenu.register(TBw2CaptureZones.SCREEN_ID, "BW2_ZONES_TITLE", TBw2CaptureZones.SCREEN_ID, TBw2CaptureZones.MENU_ORDER)
	entry.visible_when = TBw2CaptureZones.menu_visible
	entry.listed = false
