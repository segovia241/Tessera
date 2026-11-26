extends RefCounted


static func boot() -> void:
	TGameFlags.ensure_builtin()
	TDebugFlags.register()
