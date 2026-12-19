extends RefCounted
## Validieren, dann unveränderte Originalbytes vor Layout-/Schemawechsel sichern.
const Save = preload("res://scripts/SaveGame.gd")
const Migration = preload("res://scripts/RegionMigration.gd")
const PREVIOUS := ".previous"

static func has_snapshot(path: String) -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + PREVIOUS)

static func load_snapshot(path: String) -> Dictionary:
	if not FileAccess.file_exists(path) and FileAccess.file_exists(path + PREVIOUS):
		path += PREVIOUS
	if not FileAccess.file_exists(path):
		return {"ok":false,"message":"Kein Spielstand gefunden."}
	var raw := FileAccess.get_file_as_bytes(path)
	var parsed = JSON.parse_string(raw.get_string_from_utf8())
	if not parsed is Dictionary:
		return {"ok":false,"message":"Der Spielstand ist beschädigt."}
	var normalized: Dictionary = Save.migrate(parsed)
	if not bool(normalized.ok):
		return {"ok":false,"message":"; ".join(normalized.errors)}
	var result: Dictionary = Migration.migrate_state(normalized.data)
	if not bool(result.ok):
		return {"ok":false,"message":"; ".join(result.errors)}
	var errors := Save.validate(result.data)
	if not errors.is_empty():
		return {"ok":false,"message":"; ".join(errors)}
	var backup := _ensure_original_backup(path,raw,parsed)
	if not backup.ok:
		return backup
	return {"ok":true,"data":result.data,"backup":backup.backup,"message":""}

static func _ensure_original_backup(path: String, raw: PackedByteArray, parsed) -> Dictionary:
	var tag := ""
	if not parsed is Dictionary:
		tag = ".pre-unreadable"
	elif str(parsed.get("world_layout", "")) != "regions108":
		tag = ".pre-regions-v12"
	elif int(parsed.get("schema_version",1)) < Save.CURRENT_VERSION:
		tag = ".pre-schema-v%d" % int(parsed.get("schema_version",1))
	if tag == "":
		return {"ok":true,"backup":"","message":""}
	var backup := path + tag + ".bak"
	if FileAccess.file_exists(backup) and FileAccess.get_file_as_bytes(backup) != raw:
		var context := HashingContext.new()
		context.start(HashingContext.HASH_SHA256)
		context.update(raw)
		# Den bisherigen Namen für historische Layouts beibehalten.
		var collision_tag := ".pre-regions" if tag == ".pre-regions-v12" else tag
		backup = path + collision_tag + "-" + context.finish().hex_encode().substr(0,16) + ".bak"
	if not FileAccess.file_exists(backup):
		var file := FileAccess.open(backup,FileAccess.WRITE)
		if file == null:
			return {"ok":false,"message":"Die Sicherung des ursprünglichen Spielstands konnte nicht angelegt werden."}
		file.store_buffer(raw)
		file.flush()
		var error := file.get_error()
		file.close()
		if error != OK:
			return {"ok":false,"message":"Die Spielstandsicherung konnte nicht vollständig geschrieben werden."}
	if FileAccess.get_file_as_bytes(backup) != raw:
		return {"ok":false,"message":"Die Spielstandsicherung konnte nicht bestätigt werden."}
	return {"ok":true,"backup":backup,"message":""}

static func write_snapshot(path: String, state: Dictionary) -> bool:
	if not Save.validate(state).is_empty():
		return false
	var previous := PackedByteArray()
	if FileAccess.file_exists(path):
		var raw := FileAccess.get_file_as_bytes(path)
		var parsed = JSON.parse_string(raw.get_string_from_utf8())
		if not _ensure_original_backup(path,raw,parsed).ok:
			return false
		if parsed is Dictionary and Save.validate(parsed).is_empty():
			previous = raw
	return write_json(path, state, previous)

static func write_json(path: String, state: Dictionary, previous := PackedByteArray()) -> bool:
	# A replacement can briefly remove its Windows destination. Preserve a complete
	# generation before publishing the new one and keep it for recovery on launch.
	if not previous.is_empty() and not _replace_verified(path + PREVIOUS, previous):
		return false
	return _replace_verified(path, JSON.stringify(state).to_utf8_buffer())

static func _replace_verified(path: String, content: PackedByteArray) -> bool:
	var temporary := "%s.%d.%d.tmp" % [path, OS.get_process_id(), Time.get_ticks_usec()]
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return false
	var stored := file.store_buffer(content)
	file.flush()
	var error := file.get_error()
	file.close()
	var absolute_temporary := ProjectSettings.globalize_path(temporary)
	if stored and error == OK and FileAccess.get_file_as_bytes(temporary) == content \
			and DirAccess.rename_absolute(absolute_temporary, ProjectSettings.globalize_path(path)) == OK:
		return true
	DirAccess.remove_absolute(absolute_temporary)
	return false
