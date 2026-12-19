extends RefCounted
## Die Feldkampagne verbucht Forschung in Monaten und Werkstoffen.

const Calendar = preload("res://scripts/CampaignCalendar.gd")
const PROJECTS := {
	"survey": {"name": "Vermessung", "cost": 3, "months": 2, "requires": [],
		"effect": "Vermessene Trassen ermöglichen den Steinwegebau."},
	"stoneworks": {"name": "Steinwegebau", "cost": 5, "months": 3, "requires": ["survey", "roads"],
		"effect": "Befestige fertige Straßen. Ein durchgehend befestigter Speicheranschluss liefert +3 Versorgung."},
	"steam_rail": {"name": "Dampfeisenbahn", "cost": 12, "months": 5, "requires": ["stoneworks"], "year": 1825,
		"effect": "Baue Schienen entlang befestigter Verbindungen. Ein durchgehender Gleisanschluss zum Speicher liefert +5 Versorgung."},
}

static func name_of(kind: String) -> String:
	return "Wegebau" if kind == "roads" else str(PROJECTS[kind].name)

static func earliest_month(kind: String) -> int:
	var year := int(PROJECTS[kind].get("year", -2000))
	return Calendar.to_index(year, 1) + 1

static func earliest_start(kind: String) -> int:
	var start := earliest_month(kind)
	for prerequisite: String in PROJECTS[kind].requires:
		if PROJECTS.has(prerequisite):
			start = maxi(start, earliest_start(prerequisite) + int(PROJECTS[prerequisite].months))
	return start
