extends RefCounted


static func boot() -> void:
	TGameScreens.register(TMessage.SCREEN, TMessage.SCENE)
