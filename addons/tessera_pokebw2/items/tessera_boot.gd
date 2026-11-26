extends RefCounted


static func boot() -> void:
	TBw2Items.register()
	TBw2ItemEffects.register()
	TPartyItems.store = TBw2Items.store
