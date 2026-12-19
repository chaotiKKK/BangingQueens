extends RefCounted
## Kalender ohne Jahr null. Indizes zählen seit Januar 2000 v. Chr.
const LAST_MONTH := 50399
const MONTH_NAMES := ["Hartung", "Hornung", "Lenzmond", "Ostermond", "Wonnemond", "Brachmond",
	"Heumond", "Erntemond", "Scheiding", "Weinmond", "Nebelmond", "Julmond"]

static func to_index(year: int, month: int) -> int:
	if year == 0 or year < -2000 or month < 1 or month > 12:
		return -1
	return (year + 2000 - (1 if year > 0 else 0)) * 12 + month - 1

static func from_index(index: int) -> Dictionary:
	if index < 0:
		return {}
	var year := int(index / 12) - 2000
	if year >= 0:
		year += 1
	return {"year": year, "month": index % 12 + 1}

static func format_index(index: int) -> String:
	var date := from_index(index)
	if date.is_empty():
		return ""
	var year: int = date.year
	return "%s %d %s Chr." % [MONTH_NAMES[int(date.month) - 1], absi(year), "v." if year < 0 else "n."]
