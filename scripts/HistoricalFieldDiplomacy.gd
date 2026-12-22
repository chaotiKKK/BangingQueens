extends RefCounted
## Diplomatische Beziehungen der Feldkampagne: Ehen, Geiseln, Tribute und Bündnisse.

const MARRIAGE_COST := 6
const MARRIAGE_BONUS_MORALE := 5
const HOSTAGE_MONTHS := 12
const TRIBUTE_MONTHS := 6
const ALLIANCE_MONTHS := 12
const ALLIANCE_COST := 4
const TRIBUTE_MIN := 1
const HOSTAGE_COST := 0

static func valid_terms(terms: Dictionary) -> bool:
	if terms.is_empty():
		return true
	for key in terms:
		if not (key is String):
			return false
	return true