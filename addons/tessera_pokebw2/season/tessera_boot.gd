extends RefCounted


static func boot() -> void:
	TGameScreens.register(TBw2Season.SCREEN_ID, TBw2Season.SCENE)
	TBw2SeasonScript.register()
	var events: TMapTravel.Events = TMapTravel.events()
	if not events.map_entered.is_connected(TBw2Season.on_map_entered):
		events.map_entered.connect(TBw2Season.on_map_entered)
