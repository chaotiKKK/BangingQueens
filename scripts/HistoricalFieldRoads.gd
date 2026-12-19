extends RefCounted
## Feldwege benutzen dieselbe Kantenkennung wie das regionale Wegenetz.

const Infrastructure = preload("res://scripts/Infrastructure.gd")
const COST := 5
const MONTHS := 3
const SUPPLY := 2
const RESEARCH_FEE := 4
const LEVELS := [
	{"name": "Straße", "cost": COST, "months": MONTHS, "supply": SUPPLY, "tech": "roads"},
	{"name": "Befestigte Straße", "cost": 6, "months": 3, "supply": 3, "tech": "stoneworks"},
	{"name": "Schienen", "cost": 14, "months": 5, "supply": 5, "tech": "steam_rail"},
]

static func key(a: String, b: String) -> String:
	return Infrastructure.edge_key(a, b)

static func supply(fields: Dictionary, links: Dictionary, start: String, owner: String) -> int:
	if links.is_empty() or not fields.has(start) or fields[start].owner != owner:
		return 0
	for level in range(LEVELS.size() - 1, -1, -1):
		if _reaches_storage(fields, links, start, owner, level):
			return LEVELS[level].supply
	return 0

static func _reaches_storage(fields: Dictionary, links: Dictionary, start: String, owner: String, level: int) -> bool:
	var queue: Array[String] = [start]
	var seen := {start: true}
	var cursor := 0
	while cursor < queue.size():
		var field: Dictionary = fields[queue[cursor]]
		cursor += 1
		for neighbor: String in field.neighbors:
			if seen.has(neighbor) or fields[neighbor].owner != owner:
				continue
			var link: Dictionary = links.get(key(field.id, neighbor), {})
			if int(link.get("due", -1)) != 0 or int(link.get("surface", 0)) < level:
				continue
			if fields[neighbor].building == "storage":
				return true
			seen[neighbor] = true
			queue.append(neighbor)
	return false
