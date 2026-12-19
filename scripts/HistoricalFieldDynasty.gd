extends RefCounted
## Hausentwurf und Amtszeiten einer Feldkampagne. Feldbesitz gehört weiterhin dem Haus.

const ROUTES := {
	"adoption": {"title": "Adoption", "cost": 8, "age": 20},
	"cadet": {"title": "Nebenlinie", "cost": 4, "age": 30},
	"election": {"title": "Ratswahl", "cost": 0, "age": 46},
	"political": {"title": "Politischer Nachfolger", "cost": 0, "age": 38},
}
const MIN_REIGN := 12
const RETIREMENT_AGE := 65
const TRAITS := ["Krieger", "Händler", "Weiser", "Bauer"]
const NAMES := [
	["Alba", "Darina", "Enna", "Mira", "Runa", "Sela", "Tara", "Vela"],
	["Aren", "Daran", "Eran", "Ivar", "Nerio", "Soren", "Tavin", "Varek"],
]

static func founder(profile: Dictionary, month: int, custom: bool) -> Dictionary:
	return {"design": profile, "custom": custom, "since": month, "generation": 1, "method": "founder", "predecessor": "", "partner": "", "trait": "Bauer"}

static func trait_for(seed: int, house: String, generation: int) -> String:
	var draw := ("%d/%s/%d/trait" % [seed, house, generation]).sha256_text().left(8).hex_to_int()
	return TRAITS[draw % TRAITS.size()]

static func candidate(seed: int, house: String, generation: int, route: String) -> Dictionary:
	var draw := ("%d/%s/%d/%s" % [seed, house, generation, route]).sha256_text().left(8).hex_to_int()
	var side := draw % 2
	var person := {"name": NAMES[side][(draw >> 1) % NAMES[side].size()], "age": int(ROUTES[route].age) + ((draw >> 4) % 4),
		"gender": "f" if side == 0 else "m", "portrait": (draw >> 6) % 48}
	person["trait"] = trait_for(seed, house, generation)
	return person

static func person(state: Dictionary, seed: int, house: String) -> Dictionary:
	if state.method != "founder":
		var result := candidate(seed, house, int(state.generation), state.method)
		result["trait"] = str(state.get("trait", result.trait))
		return result
	var draft: Dictionary = state.design
	var person := {"name": draft.ruler, "age": draft.age, "gender": draft.gender, "portrait": draft.portrait}
	person["trait"] = str(state.get("trait", "Bauer"))
	return person

static func end_month(state: Dictionary, age_at_accession: int) -> int:
	return int(state.since) + maxi(MIN_REIGN, (RETIREMENT_AGE - age_at_accession) * 12)