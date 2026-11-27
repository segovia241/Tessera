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


## White, black and red. Neutral greys (no tint) for surfaces and text; the accent is the Poké Ball
## red (#C8102E: white text on it reads at 5.9:1, it reads at 5.9:1 on white); danger is a burgundy
## so destructive actions stay apart from the accent.
static func light() -> TPalette:
	var p: TPalette = TPalette.new()
	p.is_dark = false
	p.background = Color("f6f6f6")
	p.surface = Color("ffffff")
	p.surface_2 = Color("f2f2f2")
	p.surface_3 = Color("e8e8e8")
	p.sunken = Color("ececec")
	p.border = Color("e3e3e3")
	p.border_strong = Color("c9c9c9")
	p.text = Color("111111")
	p.text_2 = Color("4a4a4a")
	p.text_3 = Color("6e6e6e")
	p.text_disabled = Color("ababab")
	p.accent = Color("c8102e")
	p.accent_hover = Color("a50d25")
	p.accent_pressed = Color("8a0b1f")
	p.accent_soft = Color("fdecee")
	p.accent_text = Color("b00d27")
	p.on_accent = Color("ffffff")
	p.danger = Color("9f1239")
	p.danger_hover = Color("881337")
	p.danger_soft = Color("fce7ee")
	p.danger_text = Color("9f1239")
	p.success = Color("15803d")
	p.warning = Color("b45309")
	p.scrim = Color(0, 0, 0, 0.45)
	p.shadow = Color(0, 0, 0, 0.08)
	p.toast_bg = Color("111111")
	p.toast_text = Color("f5f5f5")
	p.toast_action = Color("ff6b7a")
	p.grid_line = Color(0, 0, 0, 0.08)
	p.avatars = PackedColorArray([
		Color("c8102e"), Color("111111"), Color("6e6e6e"), Color("e85d75"), Color("8a0b1f"),
		Color("3f3f46"),
	])
	return p


## The dark version: near black surfaces, off-white text, a brighter red (#D62839: white text on
## it reads at 5:1) so it does not sink into the black.
static func dark() -> TPalette:
	var p: TPalette = TPalette.new()
	p.is_dark = true
	p.background = Color("0e0e0f")
	p.surface = Color("18181a")
	p.surface_2 = Color("212124")
	p.surface_3 = Color("2b2b2f")
	p.sunken = Color("09090a")
	p.border = Color("2a2a2e")
	p.border_strong = Color("3e3e44")
	p.text = Color("f2f2f2")
	p.text_2 = Color("b8b8bc")
	p.text_3 = Color("8a8a90")
	p.text_disabled = Color("5a5a60")
	p.accent = Color("d62839")
	p.accent_hover = Color("e54353")
	p.accent_pressed = Color("b81f2e")
	p.accent_soft = Color("3a1418")
	p.accent_text = Color("ff7a85")
	p.on_accent = Color("ffffff")
	p.danger = Color("be123c")
	p.danger_hover = Color("e11d48")
	p.danger_soft = Color("3b0d18")
	p.danger_text = Color("fda4af")
	p.success = Color("4ade80")
	p.warning = Color("fbbf24")
	p.scrim = Color(0, 0, 0, 0.6)
	p.shadow = Color(0, 0, 0, 0.4)
	p.toast_bg = Color("f2f2f2")
	p.toast_text = Color("111111")
	p.toast_action = Color("c8102e")
	p.grid_line = Color(1, 1, 1, 0.06)
	p.avatars = PackedColorArray([
		Color("d62839"), Color("3f3f46"), Color("71717a"), Color("9f1239"), Color("b81f2e"),
		Color("52525b"),
	])
	return p
