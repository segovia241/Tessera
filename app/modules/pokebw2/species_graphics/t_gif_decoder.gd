class_name TGifDecoder
extends RefCounted
## Reads an animated GIF (87a or 89a) into full-canvas RGBA frames with their delays, for the
## species graphics editor: Godot does not load GIFs. Handles global and local palettes,
## transparency, interlacing and the three disposal methods. `error` says why a file failed.

const DISPOSE_BACKGROUND: int = 2
const DISPOSE_PREVIOUS: int = 3
const MAX_CODE_SIZE: int = 12

## One decoded frame: the whole canvas after drawing it, and how long it shows.
class Frame:
	extends RefCounted
	var image: Image = null
	var delay_cs: int = 0

var width: int = 0
var height: int = 0
var frames: Array[Frame] = []
var error: String = ""

var _data: PackedByteArray = PackedByteArray()
var _pos: int = 0


## Decodes the GIF at `path`; false (and `error`) when it cannot be read.
func decode_file(path: String) -> bool:
	if not FileAccess.file_exists(path):
		error = "missing file"
		return false
	return decode(FileAccess.get_file_as_bytes(path))


func decode(bytes: PackedByteArray) -> bool:
	_data = bytes
	_pos = 0
	frames.clear()
	error = ""
	if _data.size() < 13 or _data.slice(0, 3).get_string_from_ascii() != "GIF":
		error = "not a GIF"
		return false
	_pos = 6
	width = _u16()
	height = _u16()
	var packed: int = _u8()
	_pos += 2
	var global_palette: PackedByteArray = PackedByteArray()
	if packed & 0x80:
		global_palette = _take(3 * (1 << ((packed & 0x07) + 1)))
	if width <= 0 or height <= 0:
		error = "empty canvas"
		return false
	var canvas: Image = Image.create_empty(width, height, false, Image.FORMAT_RGBA8)
	var delay: int = 0
	var transparent: int = -1
	var disposal: int = 0
	while _pos < _data.size():
		var block: int = _u8()
		if block == 0x3B:
			break
		if block == 0x21:
			var label: int = _u8()
			if label == 0xF9:
				var size: int = _u8()
				var flags: int = _u8()
				delay = _u16()
				var index: int = _u8()
				_pos += size - 4
				transparent = index if flags & 0x01 else -1
				disposal = (flags >> 2) & 0x07
				_skip_blocks()
			else:
				_skip_blocks()
			continue
		if block != 0x2C:
			error = "unknown block %d" % block
			return false
		var left: int = _u16()
		var top: int = _u16()
		var w: int = _u16()
		var h: int = _u16()
		var image_packed: int = _u8()
		var palette: PackedByteArray = global_palette
		if image_packed & 0x80:
			palette = _take(3 * (1 << ((image_packed & 0x07) + 1)))
		var min_code: int = _u8()
		var indices: PackedByteArray = _lzw(min_code, _read_blocks(), w * h)
		if image_packed & 0x40:
			indices = _deinterlace(indices, w, h)
		var before: Image = canvas.duplicate() as Image if disposal == DISPOSE_PREVIOUS else null
		_draw(canvas, indices, palette, transparent, Rect2i(left, top, w, h))
		var frame: Frame = Frame.new()
		frame.image = canvas.duplicate() as Image
		frame.delay_cs = delay
		frames.append(frame)
		if disposal == DISPOSE_BACKGROUND:
			canvas.fill_rect(Rect2i(left, top, w, h).intersection(Rect2i(0, 0, width, height)), Color(0, 0, 0, 0))
		elif disposal == DISPOSE_PREVIOUS and before != null:
			canvas = before
		delay = 0
		transparent = -1
		disposal = 0
	if frames.is_empty():
		error = "no frames"
		return false
	return true


func _draw(canvas: Image, indices: PackedByteArray, palette: PackedByteArray, transparent: int, rect: Rect2i) -> void:
	var colors: int = palette.size() / 3
	for y: int in rect.size.y:
		var cy: int = rect.position.y + y
		if cy < 0 or cy >= height:
			continue
		for x: int in rect.size.x:
			var cx: int = rect.position.x + x
			var i: int = y * rect.size.x + x
			if cx < 0 or cx >= width or i >= indices.size():
				continue
			var index: int = indices[i]
			if index == transparent or index >= colors:
				continue
			canvas.set_pixel(cx, cy, Color8(palette[index * 3], palette[index * 3 + 1], palette[index * 3 + 2], 255))


func _lzw(min_code: int, stream: PackedByteArray, expected: int) -> PackedByteArray:
	var out: PackedByteArray = PackedByteArray()
	if min_code < 1 or min_code > 11:
		return out
	var clear: int = 1 << min_code
	var end: int = clear + 1
	var code_size: int = min_code + 1
	var prefix: PackedInt32Array = PackedInt32Array()
	var suffix: PackedByteArray = PackedByteArray()
	var first: PackedByteArray = PackedByteArray()
	prefix.resize(4096)
	suffix.resize(4096)
	first.resize(4096)
	for i: int in clear:
		prefix[i] = -1
		suffix[i] = i
		first[i] = i
	var next: int = end + 1
	var previous: int = -1
	var bits: int = 0
	var bit_count: int = 0
	var stack: PackedByteArray = PackedByteArray()
	for byte: int in stream:
		bits |= byte << bit_count
		bit_count += 8
		while bit_count >= code_size:
			var code: int = bits & ((1 << code_size) - 1)
			bits >>= code_size
			bit_count -= code_size
			if code == clear:
				code_size = min_code + 1
				next = end + 1
				previous = -1
				continue
			if code == end:
				return out
			if previous < 0:
				if code < clear:
					out.append(code)
				previous = code
				continue
			var current: int = code
			stack.clear()
			if code >= next:
				stack.append(first[previous])
				current = previous
			while current >= clear and current < 4096:
				stack.append(suffix[current])
				current = prefix[current]
			stack.append(current)
			var head: int = current
			for k: int in range(stack.size() - 1, -1, -1):
				out.append(stack[k])
			if next < 4096:
				prefix[next] = previous
				suffix[next] = head
				first[next] = first[previous]
				next += 1
				if next == (1 << code_size) and code_size < MAX_CODE_SIZE:
					code_size += 1
			previous = code
			if out.size() >= expected:
				return out
	return out


func _deinterlace(indices: PackedByteArray, w: int, h: int) -> PackedByteArray:
	var out: PackedByteArray = PackedByteArray()
	out.resize(indices.size())
	var row: int = 0
	for pass_info: Vector2i in [Vector2i(0, 8), Vector2i(4, 8), Vector2i(2, 4), Vector2i(1, 2)]:
		var y: int = pass_info.x
		while y < h:
			for x: int in w:
				var from: int = row * w + x
				if from < indices.size():
					out[y * w + x] = indices[from]
			row += 1
			y += pass_info.y
	return out


func _read_blocks() -> PackedByteArray:
	var out: PackedByteArray = PackedByteArray()
	while _pos < _data.size():
		var size: int = _u8()
		if size == 0:
			break
		out.append_array(_take(size))
	return out


func _skip_blocks() -> void:
	while _pos < _data.size():
		var size: int = _u8()
		if size == 0:
			return
		_pos += size


func _take(count: int) -> PackedByteArray:
	var out: PackedByteArray = _data.slice(_pos, _pos + count)
	_pos += count
	return out


func _u8() -> int:
	if _pos >= _data.size():
		_pos += 1
		return 0
	var value: int = _data[_pos]
	_pos += 1
	return value


func _u16() -> int:
	return _u8() | (_u8() << 8)
