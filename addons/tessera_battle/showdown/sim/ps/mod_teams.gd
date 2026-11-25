class_name PSTeamsMod
extends RefCounted

static var Teams: Variant = null

static func _static_init() -> void:
	Teams = PSTeams.new()
