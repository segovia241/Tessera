extends RefCounted


static func boot() -> void:
	TGameScreens.register(TPlaceName.SCREEN_ID, TPlaceName.SCENE)
	var events: TMapTravel.Events = TMapTravel.events()
	if not events.map_entered.is_connected(TPlaceName.on_map_entered):
		events.map_entered.connect(TPlaceName.on_map_entered)
