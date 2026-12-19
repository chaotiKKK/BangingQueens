extends RefCounted
## Liest den vom Atlasgenerator erzeugten Datensatz mit gemeinsam gespeicherten Namen.
const DATA_PATH := "res://data/atlas_runtime.jsonl"
const FORMAT := 1

# Das Format beendet jede Zeile mit LF. UTF-8 wird erst an einer vollständigen
# Zeilengrenze dekodiert, damit mehrbyteige Zeichen blockübergreifend erhalten bleiben.
class BodyReader:
	const BLOCK_BYTES := 64 * 1024
	var _file: FileAccess
	var _remaining: int
	var _checksum: HashingContext
	var _tail := PackedByteArray()
	var _lines := PackedStringArray()
	var _line_index := 0

	func _init(file: FileAccess, checksum: HashingContext) -> void:
		_file = file
		_remaining = file.get_length() - file.get_position()
		_checksum = checksum

	func has_data() -> bool:
		return _line_index < _lines.size() or _remaining > 0 or not _tail.is_empty()

	func next_line() -> String:
		if _line_index >= _lines.size() and not _read_batch():
			return ""
		var line := _lines[_line_index]
		_line_index += 1
		return line

	func _read_batch() -> bool:
		_lines.clear()
		_line_index = 0
		while _remaining > 0:
			var requested := mini(_remaining, BLOCK_BYTES)
			var bytes := _file.get_buffer(requested)
			if bytes.size() != requested or _checksum.update(bytes) != OK:
				return false
			_remaining -= bytes.size()
			var newline := bytes.rfind(10)
			var boundary := _tail.size() + newline
			_tail.append_array(bytes)
			if newline >= 0:
				_lines = _tail.slice(0, boundary).get_string_from_utf8().split("\n")
				_tail = _tail.slice(boundary + 1)
				return true
		return false

static func read(path: String, source_sha256: String) -> Variant:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or source_sha256.is_empty():
		return null
	var parser := JSON.new()
	var header: Variant = _parse_line(file.get_line(), parser)
	if not header is Dictionary or header.get("format") != FORMAT or header.get("source_sha256") != source_sha256:
		return null
	var expected_hash: Variant = header.get("body_sha256")
	if not expected_hash is String or expected_hash.length() != 64:
		return null
	var checksum := HashingContext.new()
	if checksum.start(HashingContext.HASH_SHA256) != OK:
		return null
	var body := BodyReader.new(file, checksum)
	var metadata: Variant = _parse_line(body.next_line(), parser)
	if not metadata is Dictionary:
		return null
	var array_sizes: Variant = metadata.get("arrays")
	var fields: Variant = metadata.get("fields")
	if not array_sizes is Dictionary or not fields is Array or not array_sizes.has("features"):
		return null
	var pending := {}
	for field in fields:
		if not field is String or field.is_empty() or pending.has(field):
			return null
		pending[field] = true
	var payload := {}
	for field in array_sizes:
		if not pending.has(field) or not _valid_index(array_sizes[field], 2147483647):
			return null
		payload[field] = []
	var layouts: Variant = _parse_line(body.next_line(), parser)
	var strings: Variant = _parse_line(body.next_line(), parser)
	if not layouts is Array or not strings is Array or not _valid_layouts(layouts):
		return null
	for value in strings:
		if not value is String:
			return null
	while body.has_data():
		var entry: Variant = _parse_line(body.next_line(), parser)
		if not entry is Array or entry.size() != 2 or not entry[0] is String:
			return null
		var field: String = entry[0]
		if not pending.has(field):
			return null
		var value: Variant = entry[1]
		if not array_sizes.has(field):
			payload[field] = value
			pending.erase(field)
			continue
		var output: Array = payload[field]
		if not value is Array or output.size() + value.size() > int(array_sizes[field]):
			return null
		if field == "features":
			for row in value:
				var record: Variant = _decode_feature(row, layouts, strings)
				if record == null:
					return null
				output.append(record)
		else:
			output.append_array(value)
	for field in array_sizes:
		if payload[field].size() != int(array_sizes[field]):
			return null
		pending.erase(field)
	return payload if pending.is_empty() and checksum.finish().hex_encode() == expected_hash else null

static func _parse_line(line: String, parser: JSON) -> Variant:
	return parser.data if parser.parse(line) == OK else null

static func _valid_index(value: Variant, limit: int) -> bool:
	return (value is int or value is float) and value >= 0 and value < limit and floor(value) == value

static func _valid_layouts(layouts: Array) -> bool:
	for layout in layouts:
		if not layout is Array or layout.size() != 2 or not layout[0] is Array or not layout[1] is Array:
			return false
		var names: Array = layout[0]
		var seen_names := {}
		for name in names:
			if not name is String or name.is_empty() or seen_names.has(name):
				return false
			seen_names[name] = true
		var seen_slots := {}
		for slot in layout[1]:
			if not _valid_index(slot, names.size()) or seen_slots.has(slot):
				return false
			seen_slots[slot] = true
	return true

static func _decode_feature(row: Variant, layouts: Array, strings: Array) -> Variant:
	if not row is Array or row.is_empty() or not _valid_index(row[0], layouts.size()):
		return null
	var layout: Array = layouts[int(row[0])]
	var names: Array = layout[0]
	if row.size() != names.size() + 1:
		return null
	var record := {}
	for index in names.size():
		record[names[index]] = row[index + 1]
	for index: int in layout[1]:
		var value: Variant = row[index + 1]
		if not _valid_index(value, strings.size()):
			return null
		record[names[index]] = strings[int(value)]
	return record
