class_name TIcons
extends RefCounted
## Hand-written vector icons of the Tessera UI (24x24 stroke SVGs drawn in white, tinted by the
## theme). [method texture] renders one at twice its logical size and caches it.

const RENDER_SCALE: float = 2.0

const PATHS: Dictionary = {
	&"plus": "<path d='M12 5v14M5 12h14'/>",
	&"close": "<path d='M6 6l12 12M18 6L6 18'/>",
	&"back": "<path d='M19 12H5M11 6l-6 6 6 6'/>",
	&"chevron_right": "<path d='M9 6l6 6-6 6'/>",
	&"chevron_down": "<path d='M6 9l6 6 6-6'/>",
	&"chevron_up": "<path d='M6 15l6-6 6 6'/>",
	&"trash": "<path d='M4 7h16M10 11v6M14 11v6M6 7l1 12a2 2 0 0 0 2 2h6a2 2 0 0 0 2-2l1-12M9 7V4h6v3'/>",
	&"export": "<path d='M12 15V3M7 8l5-5 5 5M5 14v5a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2v-5'/>",
	&"folder": "<path d='M3 7a2 2 0 0 1 2-2h4l2 2h8a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z'/>",
	&"settings": "<path d='M3 6h10M19 6h2M3 12h3M12 12h9M3 18h12M21 18h0'/><circle cx='16' cy='6' r='2.5'/><circle cx='9' cy='12' r='2.5'/><circle cx='18' cy='18' r='2.5'/>",
	&"play": "<path d='M7 4.5l12 7.5-12 7.5z'/>",
	&"layers": "<path d='M12 3l9 5-9 5-9-5z'/><path d='M3 13l9 5 9-5'/>",
	&"grid": "<rect x='4' y='4' width='16' height='16' rx='2'/><path d='M4 9.33h16M4 14.67h16M9.33 4v16M14.67 4v16'/>",
	&"map": "<path d='M9 4L3 6v14l6-2 6 2 6-2V4l-6 2-6-2zM9 4v14M15 6v14'/>",
	&"panel": "<rect x='3' y='4' width='18' height='16' rx='2'/><path d='M15 4v16'/>",
	&"menu": "<path d='M4 7h16M4 12h16M4 17h16'/>",
	&"check": "<path d='M5 12.5l4.5 4.5L19 7'/>",
	&"info": "<circle cx='12' cy='12' r='9'/><path d='M12 11v5M12 8h.01'/>",
	&"warning": "<path d='M12 4l9 16H3z'/><path d='M12 10v4M12 17h.01'/>",
	&"tiles": "<rect x='4' y='4' width='7' height='7' rx='1.5'/><rect x='13' y='4' width='7' height='7' rx='1.5'/><rect x='4' y='13' width='7' height='7' rx='1.5'/><rect x='13' y='13' width='7' height='7' rx='1.5'/>",
	&"open_external": "<path d='M14 4h6v6M20 4l-9 9M18 14v5a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V7a1 1 0 0 1 1-1h5'/>",
	&"clock": "<circle cx='12' cy='12' r='9'/><path d='M12 7v5l3 2'/>",
	&"pencil": "<path d='M4 20h4L19 9l-4-4L4 16z'/>",
	&"sun": "<circle cx='12' cy='12' r='4'/><path d='M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4'/>",
	&"moon": "<path d='M20 14.5A8 8 0 0 1 9.5 4a8 8 0 1 0 10.5 10.5z'/>",
	&"gamepad": "<path d='M7 7h10a5 5 0 0 1 4.9 6l-.6 3a2.5 2.5 0 0 1-4.3 1.2L15 15H9l-2 2.2A2.5 2.5 0 0 1 2.7 16l-.6-3A5 5 0 0 1 7 7z'/><path d='M7 10v3M5.5 11.5h3M16 11h.01M18 12.5h.01'/>",
	&"undo": "<path d='M9 14L4 9l5-5'/><path d='M4 9h10a6 6 0 0 1 0 12h-3'/>",
	&"redo": "<path d='M15 14l5-5-5-5'/><path d='M20 9H10a6 6 0 0 0 0 12h3'/>",
	&"save": "<path d='M5 3h11l4 4v12a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2z'/><path d='M8 3v5h7V3M8 21v-7h8v7'/>",
	&"bucket": "<path d='M11 3l8 8-7 7a2 2 0 0 1-3 0l-5-5a2 2 0 0 1 0-3z'/><path d='M4 13h14'/><path d='M20 15s2 2.5 2 4a2 2 0 0 1-4 0c0-1.5 2-4 2-4z'/>",
	&"eyedropper": "<path d='M14 4l6 6-2 2-6-6z'/><path d='M13 7l-8 8v4h4l8-8'/>",
	&"pointer": "<path d='M5 3l14 8-6 2-2 6z'/>",
	&"reset": "<path d='M4 12a8 8 0 1 0 2.4-5.7L4 8.5'/><path d='M4 4v4.5h4.5'/>",
	&"house": "<path d='M4 11l8-7 8 7'/><path d='M6 10v10h12V10'/><path d='M10 20v-5h4v5'/>",
	&"city": "<path d='M3 21h18'/><path d='M5 21V9l5-3v15M10 21V4h9v17'/><path d='M13 8h3M13 12h3M13 16h3'/>",
	&"route": "<path d='M12 3L3 20h18z'/><path d='M12 9v4M12 16h.01'/>",
	&"cave": "<path d='M3 20l6-12 3 5 2-3 7 10z'/><path d='M10 20a2 2 0 0 1 4 0'/>",
	&"water": "<path d='M3 9c3-2 6 2 9 0s6-2 9 0M3 15c3-2 6 2 9 0s6-2 9 0'/>",
	&"search": "<circle cx='11' cy='11' r='6.5'/><path d='M16 16l4.5 4.5'/>",
	&"database": "<ellipse cx='12' cy='6' rx='7.5' ry='3'/><path d='M4.5 6v12c0 1.7 3.4 3 7.5 3s7.5-1.3 7.5-3V6'/><path d='M4.5 12c0 1.7 3.4 3 7.5 3s7.5-1.3 7.5-3'/>",
	&"more": "<path d='M5 12h.01M12 12h.01M19 12h.01'/>",
	&"copy": "<rect x='8' y='8' width='12' height='12' rx='2'/><path d='M16 8V6a2 2 0 0 0-2-2H6a2 2 0 0 0-2 2v8a2 2 0 0 0 2 2h2'/>",
	&"lock": "<rect x='5' y='11' width='14' height='10' rx='2'/><path d='M8 11V7a4 4 0 0 1 8 0v4'/>",
	&"crosshair": "<circle cx='12' cy='12' r='7'/><path d='M12 2v4M12 18v4M2 12h4M18 12h4'/><circle cx='12' cy='12' r='1.5'/>",
	&"minus": "<path d='M5 12h14'/>",
	&"image": "<rect x='4' y='4' width='16' height='16' rx='2'/><circle cx='9' cy='9' r='1.5'/><path d='M20 15l-5-5L5 20'/>",
	&"pin": "<path d='M12 21s-7-6.2-7-11a7 7 0 0 1 14 0c0 4.8-7 11-7 11z'/><circle cx='12' cy='10' r='2.5'/>",
	&"calendar": "<rect x='4' y='5' width='16' height='15' rx='2'/><path d='M4 10h16M9 3v4M15 3v4'/>",
	&"chart": "<path d='M6 20v-6M12 20V8M18 20V4'/>",
	&"percent": "<path d='M19 5L5 19'/><circle cx='7' cy='7' r='2.5'/><circle cx='17' cy='17' r='2.5'/>",
	&"download": "<path d='M12 4v11M7 10l5 5 5-5M5 19h14'/>",
	&"star": "<path d='M12 3l2.8 5.7 6.2.9-4.5 4.4 1.1 6.2L12 17.3 6.4 20.2l1.1-6.2L3 9.6l6.2-.9z'/>",
	&"shield": "<path d='M12 3l8 3v6c0 5-3.5 8-8 9-4.5-1-8-4-8-9V6z'/>",
	&"check_circle": "<circle cx='12' cy='12' r='9'/><path d='M8 12.5l2.7 2.7L16 10'/>",
	&"grass": "<path d='M3 20h18M6 20c0-5-2-8-2-8M10 20c0-7 2-11 2-11M14 20c0-6-2-9-2-9M18 20c0-5 2-8 2-8'/>",
	&"wave": "<path d='M3 9c3-2 6 2 9 0s6-2 9 0M3 15c3-2 6 2 9 0s6-2 9 0'/>",
	&"hook": "<path d='M14 3v10a4 4 0 0 1-8 0v-2l2 2'/>",
	&"pokeball": "<circle cx='12' cy='12' r='9'/><path d='M3 12h6M15 12h6'/><circle cx='12' cy='12' r='3'/>",
	&"trainer": "<circle cx='12' cy='7' r='3.5'/><path d='M5 21v-2a6 6 0 0 1 6-6h2a6 6 0 0 1 6 6v2'/><path d='M8.5 5.5h7'/>",
}

static var _cache: Dictionary = {}


static func has_icon(icon_name: StringName) -> bool:
	return PATHS.has(icon_name)


static func svg(icon_name: StringName, size: int, color: Color = Color.WHITE, stroke: float = 2.0) -> String:
	var body: String = PATHS.get(icon_name, PATHS[&"info"])
	return ("<svg xmlns='http://www.w3.org/2000/svg' width='%d' height='%d' viewBox='0 0 24 24' fill='none' stroke='#%s' stroke-width='%s' stroke-linecap='round' stroke-linejoin='round'>%s</svg>"
		% [size, size, color.to_html(false), str(stroke), body])


static func texture(icon_name: StringName, size: int = TTokens.ICON_SIZE, color: Color = Color.WHITE) -> Texture2D:
	var key: String = "%s:%d:%s" % [icon_name, size, color.to_html()]
	if _cache.has(key):
		return _cache[key]
	var image: Image = Image.new()
	image.load_svg_from_string(svg(icon_name, size, color), RENDER_SCALE)
	var tex: ImageTexture = ImageTexture.create_from_image(image)
	tex.set_size_override(Vector2i(size, size))
	_cache[key] = tex
	return tex
