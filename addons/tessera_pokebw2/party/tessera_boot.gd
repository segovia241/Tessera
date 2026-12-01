extends RefCounted

const PARTY_SCREEN: StringName = &"party"
const SUMMARY_SCREEN: StringName = &"summary"
const PARTY_SCENE: String = "res://addons/tessera_pokebw2/screens/party/party_screen.tscn"
const SUMMARY_SCENE: String = "res://addons/tessera_pokebw2/screens/summary/summary_screen.tscn"
const PREVIEW_SCENE: String = "res://addons/tessera_pokebw2/party/ui/party_save_preview.tscn"
const PREVIEW_ID: StringName = &"pokebw2.party"
const PREVIEW_ORDER: int = 10
const MENU_ORDER: int = 20
const PAGE_PREVIOUS: StringName = &"page_previous"
const PAGE_NEXT: StringName = &"page_next"


static func boot() -> void:
	TPartySection.shared()
	TPokemonBoxes.shared()
	TGameScreens.register(PARTY_SCREEN, PARTY_SCENE)
	TGameScreens.register(SUMMARY_SCREEN, SUMMARY_SCENE)
	TStartMenu.register(&"party", "PARTY_MENU_TITLE", PARTY_SCREEN, MENU_ORDER)
	TSavePreviews.register(PREVIEW_ID, PREVIEW_SCENE, PREVIEW_ORDER)
	register_actions()
	TBw2PartyScript.register()


static func register_actions() -> void:
	if TGameInput.default_buttons(PAGE_PREVIOUS).is_empty():
		TGameInput.register(PAGE_PREVIOUS, PackedInt32Array([TPad.L]))
	if TGameInput.default_buttons(PAGE_NEXT).is_empty():
		TGameInput.register(PAGE_NEXT, PackedInt32Array([TPad.R]))
