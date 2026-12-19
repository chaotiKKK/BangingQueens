extends RefCounted
## Entscheidungstexte und Standortbedingungen der Feldkampagne.

const Director = preload("res://scripts/EventDirector.gd")
const INTERVAL := 4
const LIFETIME := 2
const MEMORY := 3
const STORIES := {
	"harvest": {"title": "Die Ernte verteilen", "art": "harvest", "text": "Auf diesem Feld ist Korn für Händler und Aufgebot vorhanden. Die Ältesten fragen, wer es erhalten soll.", "choices": [
		{"label": "Vorräte sichern", "stock": -2, "supply": 2},
		{"label": "Korn verkaufen", "stock": 4, "supply": -2}]},
	"timber": {"title": "Holz am Feldweg", "art": "merchant", "text": "Die Werkleute haben ihren Anteil gesammelt. Fuhrleute bieten Werkstoffe für das übrige Holz.", "choices": [
		{"label": "Am Feld lagern", "supply": 1},
		{"label": "Holz verkaufen", "stock": 3, "supply": -1}]},
	"storage": {"title": "Ein feuchter Speicher", "art": "tithe", "text": "Die Wände des Speichers brauchen Arbeit. Mit einer Abdichtung halten die Vorräte länger.", "choices": [
		{"label": "Speicher abdichten", "stock": -3, "supply": 2},
		{"label": "Vorräte abgeben", "stock": 2, "supply": -1}]},
	"works": {"title": "Baugesellen am Weg", "art": "merchant", "text": "Eine Gruppe Bauleute bietet an, den laufenden Straßenabschnitt früher fertigzustellen.", "choices": [
		{"label": "Bauleute anheuern", "stock": -3, "accelerate": true},
		{"label": "Beim Bauplan bleiben"}]},
	"market": {"title": "Markttag am Grenzweg", "art": "merchant", "text": "Händler eines Paktpartners treffen am Feld ein. Sie bieten Werkstoffe oder zusätzliche Vorräte.", "choices": [
		{"label": "Vorräte zukaufen", "stock": -2, "supply": 2},
		{"label": "Waren eintauschen", "stock": 3, "supply": -1}]},
	"border": {"title": "Die Grenze versorgen", "art": "battle", "text": "Am umstrittenen Feld bittet die Besatzung um Verpflegung für die bevorstehenden Tage.", "choices": [
		{"label": "Truppen versorgen", "stock": -3, "supply": 3},
		{"label": "Beim Aufgebot bleiben"}]},
	"recovery": {"title": "Verwundete kehren zurück", "art": "fever", "text": "Ein Teil der Verwundeten kann mit Hilfe der Feldheiler früher wieder zum Aufgebot stoßen.", "choices": [
		{"label": "Feldheiler bezahlen", "stock": -3, "recover": 4},
		{"label": "Ruhezeit einhalten"}]},
	"succession": {"title": "Der erste Empfang", "art": "reception", "text": "Die Gemeinden laden zur Begrüßung der neuen Herrschaft ein. Der Hof kann Vorräte bereitstellen oder Gaben annehmen.", "choices": [
		{"label": "Empfang ausrichten", "stock": -2, "supply": 2},
		{"label": "Gaben annehmen", "stock": 2}]},
	"court": {"title": "Die Leute des Hofes", "art": "reception", "text": "Helfer aus dem Umland bieten dem Hof an, das beauftragte Feld zusätzlich zu versorgen.", "choices": [
		{"label": "Helfer ausstatten", "stock": -2, "supply": 2},
		{"label": "Auftrag wie geplant"}]},
	"plague": {"title": "Seuche am Feld", "art": "fever", "text": "Eine Krankheit greift um sich. Die Gemeinden bitten um Heiler oder Quarantäne.", "choices": [
		{"label": "Heiler bezahlen", "stock": -4, "recover": 6},
		{"label": "Quarantäne", "supply": -2}]},
	"raid": {"title": "Überfall am Grenzweg", "art": "battle", "text": "Räuber bedrohen die Fuhrleute. Die Besatzung kann angreifen oder sich zurückziehen.", "choices": [
		{"label": "Verteidigen", "stock": -3, "supply": 2},
		{"label": "Rückzug", "supply": -3}]},
	"festival": {"title": "Fest am Hof", "art": "reception", "text": "Die Gemeinden feiern die Ernte. Der Hof kann Vorräte spenden oder Arbeit vorziehen.", "choices": [
		{"label": "Feiern", "stock": -2, "supply": 2},
		{"label": "Arbeit vorziehen", "stock": 2, "supply": -1}]},
	"trade": {"title": "Handelskarawane", "art": "merchant", "text": "Eine Karawane bietet Tauschhandel an der Grenze.", "choices": [
		{"label": "Tauschen", "stock": -3, "supply": 3},
		{"label": "Zoll erheben", "stock": 3, "supply": -1}]},
	"flood": {"title": "Hochwasser", "art": "fever", "text": "Der Fluss tritt über die Ufer. Deiche oder Ernterettung stehen zur Wahl.", "choices": [
		{"label": "Deiche bauen", "stock": -3, "supply": 1},
		{"label": "Ernte retten", "stock": 1, "supply": -2}]},
}

static func build_targets(world) -> Dictionary:
	var result := {}
	var recent_accession: Dictionary = world.ruler_summary()
	var recoverable := int(world.muster().lost) > 0
	for id in world.fields:
		var field: Dictionary = world.fields[id]
		if field.owner != world.player:
			continue
		_add(result, "timber", id)
		if int(field.food) >= 3:
			_add(result, "harvest", id)
		if field.building == "storage":
			_add(result, "storage", id)
		if recoverable:
			_add(result, "recovery", id)
		if bool(field.get("coast", false)):
			_add(result, "flood", id)
		if int(world.month) % 6 == 0:
			_add(result, "plague", id)
		if int(recent_accession.generation) > 1 and world.month - int(recent_accession.since) <= INTERVAL:
			_add(result, "succession", id)
			_add(result, "festival", id)
		for neighbor in field.neighbors:
			if world.pact_until(world.fields[neighbor].owner) > world.month:
				_add(result, "market", id)
				_add(result, "trade", id)
				break
	for road in world.road_links():
		if int(road.get("work_due", road.due)) > world.month + 1:
			_add(result, "works", road.from)
			_add(result, "works", road.to)
	var claim: Dictionary = world.demand()
	if not claim.is_empty():
		_add(result, "border", claim.target)
		_add(result, "raid", claim.target)
	var order: Dictionary = world.council_order()
	if not order.is_empty() and world.fields[order.target].owner == world.player:
		_add(result, "court", order.target)
	for effect in world.council_effects().values():
		_add(result, "court", effect.target)
	# Verzweigte Ereignisketten: Folgeereignisse nach kürzlich gelösten Ereignissen.
	var recent: Array = world.recent_event_ids()
	if recent.has("raid") and not claim.is_empty():
		_add(result, "border", claim.target)
	if recent.has("harvest"):
		# boost market weight by adding again
		for id in world.fields:
			if world.fields[id].owner == world.player:
				_add(result, "market", id)
				break
	if recent.has("festival"):
		for id in world.fields:
			if world.fields[id].owner == world.player:
				_add(result, "succession", id)
				break
	return result

static func _weight(id: String, world) -> int:
	var w := 1
	var materials := int(world.materials)
	var lost := int(world.muster().lost)
	var has_demand: bool = not world.demand().is_empty()
	var recent_succession: bool = int(world.ruler_summary().get("generation", 1)) > 1 and (world.month - int(world.ruler_summary().get("since", world.month))) <= INTERVAL
	match id:
		"harvest", "timber", "market", "trade":
			if materials < 8:
				w += 1
		"recovery":
			if lost > 0:
				w += 2
		"border", "raid":
			if has_demand:
				w += 2
		"succession", "festival":
			if recent_succession:
				w += 1
		"plague":
			if int(world.month) % 6 == 0:
				w += 1
	return clampi(w, 1, 4)

static func pick(world, recent: Array) -> Dictionary:
	var targets := build_targets(world)
	var pool: Array = []
	for id in targets:
		for _i in range(_weight(id, world)):
			pool.append({"id": id})
	var checksum := ("%d/%s/%d" % [world.world_seed, world.player, world.month]).sha256_text().left(8).hex_to_int()
	var chosen := Director.choose(pool, {}, recent, float(checksum) / 4294967295.0)
	if chosen.is_empty():
		return {}
	var fields: Array = targets[chosen.id]
	fields.sort()
	return {"id": chosen.id, "target": fields[0], "opened": world.month}

static func _add(sets: Dictionary, group: String, id: String) -> void:
	if not sets.has(group):
		sets[group] = []
	sets[group].append(id)
