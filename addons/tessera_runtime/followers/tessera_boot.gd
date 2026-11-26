extends RefCounted


static func boot() -> void:
	TFollowersSection.shared()
	TFollowersScript.register()
	if not TMapTravel.events().map_entered.is_connected(TFollowers.on_map_entered):
		TMapTravel.events().map_entered.connect(TFollowers.on_map_entered)
