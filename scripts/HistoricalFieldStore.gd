extends RefCounted
## Lokaler Spielstand der Feldkampagne.

const Fields = preload("res://scripts/HistoricalFields.gd")
const Store = preload("res://scripts/SaveStore.gd")
const PATH := "user://historische-feldkampagne.json"
const SLOT_COUNT := 3

static func slot_path(slot: int) -> String:
	if slot < 1 or slot > SLOT_COUNT:
		slot = 1
	if slot == 1:
		return PATH
	return "user://historische-feldkampagne-%d.json" % slot
const MAX_FILE_SIZE := 1024 * 1024

static func load_campaign(path: String = PATH) -> Dictionary:
	var revision_before := revision(path)
	var recovered := not FileAccess.file_exists(path) and FileAccess.file_exists(path + Store.PREVIOUS)
	var result := _read_campaign(path + Store.PREVIOUS if recovered else path)
	if bool(result.ok):
		if revision(path) != revision_before:
			return {"ok": false, "message": "Der Feldspielstand wurde geändert. Öffne ihn erneut."}
		result.erase("raw")
		result.revision = revision_before
		result.recovered = recovered
	return result

static func has_campaign() -> bool:
	return Store.has_snapshot(PATH)

static func revision(path: String = PATH) -> String:
	if not Store.has_snapshot(path):
		return ""
	return FileAccess.get_sha256(path) + ":" + FileAccess.get_sha256(path + Store.PREVIOUS)

static func _read_campaign(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"ok": false, "message": "Der Feldspielstand konnte nicht geöffnet werden."}
	if file.get_length() > MAX_FILE_SIZE:
		file.close()
		return {"ok": false, "message": "Der Feldspielstand ist zu groß."}
	var raw := file.get_buffer(file.get_length())
	file.close()
	var parser := JSON.new()
	var status := parser.parse(raw.get_string_from_utf8())
	if status != OK or not parser.data is Dictionary:
		return {"ok": false, "message": "Der Feldspielstand ist beschädigt."}
	var restored := Fields.restore_checkpoint(parser.data)
	if bool(restored.ok):
		restored.raw = raw
	return restored

static func write_campaign(world: Fields, path: String = PATH, expected_revision: Variant = null) -> Dictionary:
	var state := world.checkpoint()
	if state.is_empty():
		return {"ok": false, "message": "Kehre vor dem Speichern zur Feldkarte zurück."}
	var validated := Fields.restore_checkpoint(state)
	if not bool(validated.ok):
		return validated
	if expected_revision != null and revision(path) != expected_revision:
		return {"ok": false, "message": "Der gespeicherte Feldzug wurde geändert. Prüfe den Stand vor dem Ersetzen."}
	var previous := _read_campaign(path) if FileAccess.file_exists(path) else {}
	if not Store.write_json(path, state, previous.get("raw", PackedByteArray())):
		return {"ok": false, "message": "Der Feldspielstand konnte nicht geschrieben werden."}
	return {"ok": true, "message": "Feldkampagne gespeichert."}
