class_name TSaveFile
extends RefCounted
## Reads and writes one save file. A file holds a header (magic, format, size, SHA-256 of the body)
## and the body encoded with [method @GlobalScope.var_to_bytes], which never stores objects. Writing goes
## to a temporary file that is read back before it replaces the old save, and the old save is kept as a
## backup that loading falls back to when the main file is damaged.

const MAGIC: String = "TSAV"
const FORMAT: int = 1
const DIGEST_SIZE: int = 32
const HEADER_SIZE: int = 12 + DIGEST_SIZE
const BACKUP_SUFFIX: String = ".bak"
const TEMP_SUFFIX: String = ".tmp"


static func encode(doc: Dictionary) -> PackedByteArray:
	var body: PackedByteArray = var_to_bytes(doc)
	var out: PackedByteArray = MAGIC.to_ascii_buffer()
	out.resize(12)
	out.encode_u32(4, FORMAT)
	out.encode_u32(8, body.size())
	out.append_array(_digest(body))
	out.append_array(body)
	return out


static func decode(bytes: PackedByteArray) -> Dictionary:
	if bytes.size() <= HEADER_SIZE or bytes.slice(0, 4).get_string_from_ascii() != MAGIC:
		return {}
	if bytes.decode_u32(4) != FORMAT or bytes.decode_u32(8) != bytes.size() - HEADER_SIZE:
		return {}
	var body: PackedByteArray = bytes.slice(HEADER_SIZE)
	if _digest(body) != bytes.slice(12, HEADER_SIZE):
		return {}
	var doc: Variant = bytes_to_var(body)
	return doc if doc is Dictionary else {}


static func write(path: String, doc: Dictionary) -> Error:
	var bytes: PackedByteArray = encode(doc)
	var dir_err: Error = DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if dir_err != OK and dir_err != ERR_ALREADY_EXISTS:
		return dir_err
	var temp: String = path + TEMP_SUFFIX
	var f: FileAccess = FileAccess.open(temp, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_buffer(bytes)
	var write_err: Error = f.get_error()
	f.close()
	if write_err != OK:
		DirAccess.remove_absolute(temp)
		return write_err
	if FileAccess.get_file_as_bytes(temp) != bytes:
		DirAccess.remove_absolute(temp)
		return ERR_FILE_CORRUPT
	var backup: String = path + BACKUP_SUFFIX
	if FileAccess.file_exists(path):
		if not decode(FileAccess.get_file_as_bytes(path)).is_empty():
			if FileAccess.file_exists(backup):
				DirAccess.remove_absolute(backup)
			DirAccess.rename_absolute(path, backup)
		else:
			DirAccess.remove_absolute(path)
	return DirAccess.rename_absolute(temp, path)


static func read(path: String) -> Dictionary:
	var doc: Dictionary = _read_one(path)
	if doc.is_empty():
		doc = _read_one(path + BACKUP_SUFFIX)
	return doc


static func exists(path: String) -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + BACKUP_SUFFIX)


static func remove(path: String) -> Error:
	var result: Error = OK
	for p: String in [path, path + BACKUP_SUFFIX, path + TEMP_SUFFIX]:
		if FileAccess.file_exists(p):
			var err: Error = DirAccess.remove_absolute(p)
			if err != OK:
				result = err
	return result


static func _read_one(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	return decode(FileAccess.get_file_as_bytes(path))


static func _digest(body: PackedByteArray) -> PackedByteArray:
	var ctx: HashingContext = HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(body)
	return ctx.finish()
