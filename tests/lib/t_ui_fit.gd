class_name TUiFit
extends RefCounted


static func problems(top: Control, screen: Rect2) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	_walk(top, screen.grow(0.5), out, false)
	return out


static func _walk(c: Control, screen: Rect2, out: PackedStringArray, scrolled: bool) -> void:
	if not c.is_visible_in_tree():
		return
	if not scrolled and not screen.encloses(c.get_global_rect()):
		out.append("%s outside the screen (%s)" % [_name(c), c.get_global_rect()])
	if c is ScrollContainer:
		var scroll: ScrollContainer = c as ScrollContainer
		for child: Node in scroll.get_children():
			var inner: Control = child as Control
			if inner != null and inner.visible and inner.size.x > scroll.size.x + 0.5 and scroll.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED:
				out.append("%s wider than its scroll (%d > %d)" % [_name(inner), inner.size.x, scroll.size.x])
	if c is Button:
		var b: Button = c as Button
		if not b.text.is_empty() and b.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING and not _fits_button(b):
			out.append("%s cuts \"%s\"" % [_name(b), b.text])
	elif c is Label:
		var l: Label = c as Label
		if l.autowrap_mode == TextServer.AUTOWRAP_OFF and l.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING:
			var w: float = _text_width(l, l.text, l.get_theme_font_size(&"font_size"))
			if w > l.size.x + 0.5:
				out.append("%s cuts \"%s\"" % [_name(l), l.text])
	for child: Node in c.get_children():
		if child is Control:
			_walk(child as Control, screen, out, scrolled or c is ScrollContainer)


static func text_fits(b: Button) -> bool:
	return _fits_button(b)


static func _fits_button(b: Button) -> bool:
	var box: StyleBox = b.get_theme_stylebox(&"normal")
	var margins: float = box.get_margin(SIDE_LEFT) + box.get_margin(SIDE_RIGHT) if box != null else 0.0
	var icon_w: float = 0.0
	if b.icon != null:
		icon_w = b.icon.get_width() + b.get_theme_constant(&"h_separation")
	return _text_width(b, b.text, b.get_theme_font_size(&"font_size")) + margins + icon_w <= b.size.x + 0.5


static func _text_width(c: Control, text: String, font_size: int) -> float:
	var font: Font = c.get_theme_font(&"font")
	if font == null:
		return 0.0
	return font.get_string_size(c.atr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


static func _name(c: Control) -> String:
	var t: String = (c as Button).text if c is Button else ((c as Label).text if c is Label else "")
	return "%s \"%s\"" % [c.get_class(), t.left(24)]
