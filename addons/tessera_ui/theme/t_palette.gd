class_name TPalette
extends RefCounted
## Color palette of the Tessera UI. [method light] and [method dark] return the two app palettes.
## The theme builder turns a palette into a Theme; components read the same colors at runtime from
## the theme type [code]TColors[/code]. See docs/dev/UI.md.

var is_dark: bool = false
var background: Color
var surface: Color
var surface_2: Color
var surface_3: Color
var sunken: Color
var border: Color
var border_strong: Color
var text: Color
var text_2: Color
var text_3: Color
var text_disabled: Color
var accent: Color
var accent_hover: Color
var accent_pressed: Color
var accent_soft: Color
var accent_text: Color
var on_accent: Color
var danger: Color
var danger_hover: Color
var danger_soft: Color
var danger_text: Color
var success: Color
var warning: Color
var scrim: Color
var shadow: Color
var toast_bg: Color
var toast_text: Color
var toast_action: Color
var grid_line: Color
var avatars: PackedColorArray = PackedColorArray()


static func light() -> TPalette:
	var p: TPalette = TPalette.new()
	p.is_dark = false
	p.background = Color("f5f6fa")
	p.surface = Color("ffffff")
	p.surface_2 = Color("f0f2f7")
	p.surface_3 = Color("e5e8f0")
	p.sunken = Color("e9ecf3")
	p.border = Color("e2e5ed")
	p.border_strong = Color("c8cdda")
	p.text = Color("1a1d2b")
	p.text_2 = Color("4a5165")
	p.text_3 = Color("737a8e")
	p.text_disabled = Color("a7adbb")
	p.accent = Color("4f46e5")
	p.accent_hover = Color("4338ca")
	p.accent_pressed = Color("3730a3")
	p.accent_soft = Color("eceeff")
	p.accent_text = Color("4338ca")
	p.on_accent = Color("ffffff")
	p.danger = Color("dc2626")
	p.danger_hover = Color("b91c1c")
	p.danger_soft = Color("fde8e8")
	p.danger_text = Color("c81e1e")
	p.success = Color("15803d")
	p.warning = Color("b45309")
	p.scrim = Color(0.07, 0.08, 0.13, 0.45)
	p.shadow = Color(0.1, 0.12, 0.22, 0.08)
	p.toast_bg = Color("1f2233")
	p.toast_text = Color("f3f4f8")
	p.toast_action = Color("a5b4fc")
	p.grid_line = Color(0.1, 0.12, 0.22, 0.08)
	p.avatars = PackedColorArray([
		Color("6366f1"), Color("0ea5e9"), Color("10b981"), Color("f59e0b"), Color("ef4444"),
		Color("d946ef"),
	])
	return p


static func dark() -> TPalette:
	var p: TPalette = TPalette.new()
	p.is_dark = true
	p.background = Color("111318")
	p.surface = Color("1a1d25")
	p.surface_2 = Color("222631")
	p.surface_3 = Color("2c313e")
	p.sunken = Color("0b0d11")
	p.border = Color("2a2f3b")
	p.border_strong = Color("3d4453")
	p.text = Color("eceef4")
	p.text_2 = Color("b3b9ca")
	p.text_3 = Color("868da1")
	p.text_disabled = Color("596072")
	p.accent = Color("5b61ea")
	p.accent_hover = Color("6c72f5")
	p.accent_pressed = Color("4c52d6")
	p.accent_soft = Color("262a4d")
	p.accent_text = Color("9ca3ff")
	p.on_accent = Color("ffffff")
	p.danger = Color("d9363e")
	p.danger_hover = Color("e5484d")
	p.danger_soft = Color("3b1d22")
	p.danger_text = Color("ff8a8a")
	p.success = Color("4ade80")
	p.warning = Color("fbbf24")
	p.scrim = Color(0, 0, 0, 0.6)
	p.shadow = Color(0, 0, 0, 0.35)
	p.toast_bg = Color("eceef4")
	p.toast_text = Color("1a1d2b")
	p.toast_action = Color("4338ca")
	p.grid_line = Color(1, 1, 1, 0.06)
	p.avatars = PackedColorArray([
		Color("6366f1"), Color("0284c7"), Color("059669"), Color("d97706"), Color("dc2626"),
		Color("c026d3"),
	])
	return p
