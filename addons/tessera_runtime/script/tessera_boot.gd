extends RefCounted


static func boot() -> void:
	TScript.ensure()
	TScreenScript.register()
