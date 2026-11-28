class_name TTestMapFixture
extends RefCounted
## The Pokémon test map (one map with a station for every system) is a test fixture, not part of the
## template: `install` puts it in a project made for a test as `maps/test_map.tscn` with its scripts
## and encounter table, at the project's own paths.

const MAP: String = "res://tests/fixtures/pokebw2_maps/maps/template_test_map.tscn"
const SCRIPTS: String = "res://tests/fixtures/pokebw2_maps/maps/test_map.pks"
const TABLE: String = "res://tests/fixtures/pokebw2_maps/encounters/test_map.tres"


static func install(project_dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(project_dir.path_join("maps"))
	DirAccess.make_dir_recursive_absolute(project_dir.path_join("assets/encounters"))
	DirAccess.copy_absolute(ProjectSettings.globalize_path(MAP), project_dir.path_join("maps/test_map.tscn"))
	DirAccess.copy_absolute(ProjectSettings.globalize_path(SCRIPTS), project_dir.path_join("maps/test_map.pks"))
	DirAccess.copy_absolute(ProjectSettings.globalize_path(TABLE), project_dir.path_join("assets/encounters/test_map.tres"))
