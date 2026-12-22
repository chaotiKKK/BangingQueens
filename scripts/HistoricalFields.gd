extends RefCounted
## Besitz, Feldwerte und Aushebung der historischen Feldkarte.

const BOARD_PATH := "res://assets/map/field_start/board.json"
const RELIEF_PATH := "res://assets/map/field_start/relief.json"
const Battle = preload("res://scripts/HistoricalBattle.gd")
const Events = preload("res://scripts/HistoricalFieldEvents.gd")
const Roads = preload("res://scripts/HistoricalFieldRoads.gd")
const Innovations = preload("res://scripts/HistoricalFieldInnovations.gd")
const Council = preload("res://scripts/HistoricalFieldCouncil.gd")
const Dynasty = preload("res://scripts/HistoricalFieldDynasty.gd")
const Design = preload("res://scripts/HouseDesign.gd")
const Rivals = preload("res://scripts/HistoricalFieldRivals.gd")
const Diplomacy = preload("res://scripts/HistoricalFieldDiplomacy.gd")
const Calendar = preload("res://scripts/CampaignCalendar.gd")
const RESEARCH_COST := {"archers": 6, "guards": 7, "roads": Roads.RESEARCH_FEE}
const SETTLEMENT_COST := 6
const BUILDING_COST := 4
const DIRECT_BONUS := 3
const SECOND_RING_BONUS := 6
const TRAITS := ["Ackerflur", "Holzvorrat", "Steinlager", "Versammlungsplatz"]
const CHECKPOINT_SCHEMA := 9
const MAX_CHECKPOINT_SCHEMA := 10
const FIRST_CONFLICT := 4
const CONFLICT_COST := 6
const TREATY_COST := 30
const CONFLICT_DEADLINE := 2
const CONFLICT_RECOVERY := 4
const MAX_SEED := 2147483647
const MAX_JSON_INTEGER := 9007199254740991

static var _board: Dictionary = {}
static var _relief: Dictionary = {}
static var _board_fingerprint := ""

var fields: Dictionary = {}
var sites: Array = []
var player := ""
var selected := ""
var world_seed := 0
var month := 1
var materials := 16
var unlocked: Array[String] = ["militia"]
var active_battle: Battle
var _battle_context := {}
var _veterans := 0
var _morale := 100
var _losses := {}
var _rivals := {}
var _rival_exhausted := {}
var _marriages := {}
var _hostages := {}
var _tributes := {}
var _alliances := {}
var _seen := {}
var _scouts := {}
var _battle_replay := {}
var _local_fort := ""
var month_news := ""
var month_milestone := ""
var _demand := {}
var _next_demand := FIRST_CONFLICT
var _dynasty: Dictionary = {}
var _court_order: Dictionary = {}
var _court_effects: Dictionary = {}
var _road_links: Dictionary = {}
var _research_order: Dictionary = {}
var _known_innovations: Array[String] = []
var _field_event: Dictionary = {}
var _event_effect: Dictionary = {}
var _recent_events: Array[String] = []
var _campaign_log: Array[String] = []
var _food_bonus: Dictionary = {}
var _undo_checkpoint: Dictionary = {}
var difficulty := 1
var target_month := Calendar.LAST_MONTH + 1

func load_board() -> bool:
	if not _board.is_empty():
		if sites.is_empty():
			sites = _board.sites.duplicate()
		return true
	if not FileAccess.file_exists(BOARD_PATH):
		return false
	var document = JSON.parse_string(FileAccess.get_file_as_string(BOARD_PATH))
	if not document is Dictionary or int(document.get("schema", 0)) != 1:
		return false
	for site in document.sites:
		site.point = Vector2(float(site.point[0]), float(site.point[1]))
	for field in document.fields:
		for part in field.parts:
			part.outer = _polygon(part.outer)
			for index in part.holes.size():
				part.holes[index] = _polygon(part.holes[index])
	_board = document
	_board_fingerprint = FileAccess.get_sha256(BOARD_PATH)
	sites = _board.sites.duplicate()
	return true

func begin(start_id: String, seed: int, profile: Dictionary = {}, difficulty: int = 1, target: int = 0) -> bool:
	if difficulty < 0 or difficulty > 2 or active_battle != null or seed < 1 or seed > MAX_SEED or not load_board():
		return false
	var start: Dictionary = site_by_id(start_id)
	if start.is_empty() or not start.playable:
		return false
	var identity := founding_profile(start_id)
	if not profile.is_empty():
		var checked := Design.validate_for_homes(profile, [start])
		if not checked.ok:
			return false
		identity = checked.profile
	_dynasty = Dynasty.founder(identity, 1, not profile.is_empty())
	_dynasty["trait"] = str(profile.get("trait", Dynasty.trait_for(seed, start_id, 1)))
	_court_order.clear()
	_court_effects.clear()
	_road_links.clear()
	_research_order.clear()
	_known_innovations.clear()
	_field_event.clear()
	_event_effect.clear()
	_recent_events.clear()
	_campaign_log.clear()
	_food_bonus.clear()
	_undo_checkpoint.clear()
	self.difficulty = difficulty
	self.target_month = target if target > 0 and target <= Calendar.LAST_MONTH + 1 else Calendar.LAST_MONTH + 1

	fields.clear()
	sites = _board.sites.duplicate()
	world_seed = seed
	player = start_id
	selected = start.field
	month = 1
	materials = [20, 16, 12][difficulty]
	unlocked.assign(["militia"])
	_losses.clear()
	_rivals.clear()
	_rival_exhausted.clear()
	_marriages.clear()
	_hostages.clear()
	_tributes.clear()
	_alliances.clear()
	_seen.clear()
	_scouts.clear()
	_battle_replay.clear()
	_demand.clear()
	_next_demand = clampi(FIRST_CONFLICT + (1 - difficulty), 2, FIRST_CONFLICT + 2)
	_local_fort = ""
	month_news = ""
	month_milestone = ""
	for source in _board.fields:
		var field: Dictionary = source.duplicate()
		var draw := ("%d/%s" % [world_seed, field.id]).sha256_text().left(8).hex_to_int()
		field.owner = ""
		field.building = ""
		field.trait = posmod(draw, 4)
		field.food = 2 + (draw >> 2) % 4 + (2 if field.trait == 0 else 0) + (1 if field.coast else 0)
		field.materials = 1 + (draw >> 4) % 3 + (1 if field.trait in [1, 2] else 0)
		field.levy = 8 + (draw >> 6) % 11
		field.specialization = ""
		fields[field.id] = field
	var _ri := 0
	for site in sites:
		fields[site.field].owner = site.id
		if site.id != player:
			_rivals[site.id] = Rivals.initial_state(Rivals.PERSONALITIES[_ri % Rivals.PERSONALITIES.size()])
			_ri += 1
	# Each start has a reachable independent outpost to contest or incorporate.
	for site in sites:
		var neighbors: Array = fields[site.field].neighbors
		for index in range(neighbors.size() - 1, -1, -1):
			var frontier: Dictionary = fields[neighbors[index]]
			if frontier.owner == "" and frontier.building == "":
				frontier.building = "palisade"
				if site.id == player:
					_local_fort = frontier.id
				break
	for _fid in fields:
		if fields[_fid].owner == player:
			_seen[_fid] = true
	return true

func checkpoint() -> Dictionary:
	if player.is_empty() or active_battle != null:
		return {}
	var owned := {}
	var rivals := _rivals.duplicate(true)
	for row in rivals.values():
		row.holdings = {}
	for id in fields:
		if fields[id].owner == player:
			owned[id] = fields[id].building
		elif rivals.has(fields[id].owner):
			rivals[fields[id].owner].holdings[id] = fields[id].building
	return {"schema": CHECKPOINT_SCHEMA, "board_sha256": _board_fingerprint, "seed": world_seed,
		"player": player, "selected": selected, "month": month, "materials": materials,
		"unlocked": unlocked.duplicate(), "owned": owned, "losses": _losses.duplicate(), "rivals": rivals,
		"demand": _demand.duplicate(), "next_demand": _next_demand, "dynasty": _dynasty.duplicate(true),
		"court": {"order": council_order(), "effects": council_effects()}, "roads": road_links(), "innovations": innovation_state(),
		"events": {"pending": pending_event(), "effect": _event_effect.duplicate(), "recent": _recent_events.duplicate()}, "log": _campaign_log.duplicate(), "difficulty": difficulty, "exhausted": _rival_exhausted.duplicate(), "target": target_month, "specializations": _specialization_state(), "food_bonus": _food_bonus.duplicate(), "veterans": _veterans, "morale": _morale, "marriages": _marriages.duplicate(true), "hostages": _hostages.duplicate(true), "tributes": _tributes.duplicate(true), "alliances": _alliances.duplicate(true), "seen": _seen.duplicate(), "scouts": _scouts.duplicate()}

func _specialization_state() -> Dictionary:
	var result := {}
	for id in fields:
		if fields[id].owner == player and str(fields[id].get("specialization", "")) != "":
			result[id] = str(fields[id].specialization)
	return result

static func restore_checkpoint(state: Dictionary) -> Dictionary:
	if not _whole_number(state.get("schema"), 1, MAX_CHECKPOINT_SCHEMA):
		return _invalid_checkpoint("Diese Spielstandversion der Feldkampagne wird nicht unterstützt.")
	if int(state.schema) < 8 and state.has("innovations"):
		return _invalid_checkpoint("Forschungsprojekte erfordern das aktuelle Feldspielstandformat.")
	if int(state.schema) < 7 and state.has("events"):
		return _invalid_checkpoint("Ereignisse erfordern das aktuelle Feldspielstandformat.")
	if int(state.schema) < 6 and state.has("roads"):
		return _invalid_checkpoint("Straßen erfordern das aktuelle Feldspielstandformat.")
	if int(state.schema) < 5 and state.has("court"):
		return _invalid_checkpoint("Hofaufträge erfordern das aktuelle Feldspielstandformat.")
	if int(state.schema) < 4 and state.has("dynasty"):
		return _invalid_checkpoint("Die Herrschaft erfordert das aktuelle Feldspielstandformat.")
	if int(state.schema) == 1 and state.has("rivals"):
		return _invalid_checkpoint("Nachbarhäuser erfordern das aktuelle Feldspielstandformat.")
	if int(state.schema) < 3 and (state.has("demand") or state.has("next_demand")):
		return _invalid_checkpoint("Grenzforderungen erfordern das aktuelle Feldspielstandformat.")
	if not _whole_number(state.get("seed"), 1, MAX_SEED) or not _whole_number(state.get("month"), 1) \
			or not _whole_number(state.get("materials"), 0) or not state.get("player") is String:
		return _invalid_checkpoint("Im Feldspielstand fehlen gültige Kampagnendaten.")
	var world := new()
	if not world.begin(state.player, int(state.seed)) or _board_fingerprint.is_empty() \
			or not state.get("board_sha256") is String or state.board_sha256 != _board_fingerprint:
		return _invalid_checkpoint("Der Feldspielstand passt zu keinem gültigen Start auf dieser Karte.")
	var difficulty_raw = state.get("difficulty", 1)
	if not _whole_number(difficulty_raw, 0, 2):
		return _invalid_checkpoint("Die Schwierigkeit des Feldspielstands ist ungültig.")
	world.difficulty = int(difficulty_raw)
	var target_raw = state.get("target", Calendar.LAST_MONTH + 1)
	if not _whole_number(target_raw, 1, Calendar.LAST_MONTH + 1):
		return _invalid_checkpoint("Das Kampagnenziel des Feldspielstands ist ungueltig.")
	world.target_month = int(target_raw)
	if not state.get("selected") is String or not world.fields.has(state.selected):
		return _invalid_checkpoint("Das ausgewählte Feld ist auf dieser Karte ungültig.")
	var owned = state.get("owned")
	var schema := int(state.schema)
	if not owned is Dictionary or owned.size() > world.fields.size():
		return _invalid_checkpoint("Der Feldspielstand enthält keinen gültigen Besitz.")
	if schema < 3 and not owned.has(world.selected):
		return _invalid_checkpoint("Der alte Feldspielstand enthält keinen gültigen Stammsitz.")
	if schema >= 3:
		for field in world.fields.values():
			field.owner = ""
	for id in owned:
		var kind = owned[id]
		if not world.fields.has(id) or not kind is String or (kind != "" and not Battle.BUILDINGS.has(kind)):
			return _invalid_checkpoint("Der Feldspielstand enthält ein ungültiges Feld oder Bauwerk.")
		var original: String = world.fields[id].building
		if not original.is_empty() and original != kind:
			return _invalid_checkpoint("Ein bestehendes Bauwerk stimmt mit der Startkarte nicht überein.")
		world.fields[id].owner = world.player
		world.fields[id].building = kind
	if schema < 3 and not world._owns_connected_fields(owned):
		return _invalid_checkpoint("Der gespeicherte Besitz ist vom Stammsitz aus nicht verbunden.")
	world.month = int(state.month)
	if schema >= 2 and not world._restore_rivals(state.get("rivals"), schema):
		return _invalid_checkpoint("Besitz oder Verträge der Nachbarhäuser sind im Feldspielstand ungültig.")
	if state.has("exhausted"):
		var exhausted_raw = state.exhausted
		if not exhausted_raw is Dictionary or exhausted_raw.size() > world._rivals.size():
			return _invalid_checkpoint("Erschoepfungszustand der Nachbarhaeuser ist ungueltig.")
		for house_id in exhausted_raw:
			if not world._rivals.has(house_id) or not _whole_number(exhausted_raw[house_id], 0, Rivals.EXHAUSTED):
				return _invalid_checkpoint("Erschoepfungszustand der Nachbarhaeuser ist ungueltig.")
			world._rival_exhausted[house_id] = int(exhausted_raw[house_id])
	if schema >= 3 and not world._restore_demand(state.get("demand"), state.get("next_demand")):
		return _invalid_checkpoint("Die Grenzforderung im Feldspielstand ist ungültig.")
	var research = state.get("unlocked")
	if not research is Array or research.is_empty() or not research[0] is String or research[0] != "militia":
		return _invalid_checkpoint("Im Feldspielstand fehlt das Grundaufgebot.")
	for kind in research.slice(1):
		if not kind is String or not RESEARCH_COST.has(kind) or world.unlocked.has(kind) or (schema < 6 and kind == "roads"):
			return _invalid_checkpoint("Der Feldspielstand enthält ungültige Forschung.")
		world.unlocked.append(kind)
	var losses = state.get("losses")
	if not losses is Dictionary or losses.size() > world.sites.size():
		return _invalid_checkpoint("Der Ersatzbedarf des Feldspielstands ist ungültig.")
	for house_id in losses:
		if not house_id is String or world.site_by_id(house_id).is_empty() or not _whole_number(losses[house_id], 1):
			return _invalid_checkpoint("Der Feldspielstand enthält ungültige Gefechtsverluste.")
		world._losses[house_id] = int(losses[house_id])
	world.selected = state.selected
	world.materials = int(state.materials)
	if state.has("specializations"):
		var specs = state.get("specializations")
		if not specs is Dictionary or specs.size() > world.fields.size():
			return _invalid_checkpoint("Die Spezialisierungen des Feldspielstands sind ungültig.")
		for spec_id in specs:
			if not world.fields.has(spec_id) or not owned.has(spec_id) or not specs[spec_id] is String \
					or not ["food", "materials", "levy"].has(str(specs[spec_id])):
				return _invalid_checkpoint("Die Spezialisierungen des Feldspielstands sind ungültig.")
		for spec_id in specs:
			world.fields[spec_id].specialization = str(specs[spec_id])
	if state.has("food_bonus"):
		var bonus = state.get("food_bonus")
		if not bonus is Dictionary or bonus.size() > world.fields.size():
			return _invalid_checkpoint("Die Nahrungsboni des Feldspielstands sind ungültig.")
		for bonus_id in bonus:
			if not world.fields.has(bonus_id) or not owned.has(bonus_id) or not _whole_number(bonus[bonus_id], 0, 100):
				return _invalid_checkpoint("Die Nahrungsboni des Feldspielstands sind ungültig.")
		for bonus_id in bonus:
			world._food_bonus[bonus_id] = int(bonus[bonus_id])
	if state.has("veterans"):
		var vets = state.get("veterans")
		if not _whole_number(vets, 0, 10000):
			return _invalid_checkpoint("Die Veteranen des Feldspielstands sind ungültig.")
		world._veterans = int(vets)
	if state.has("morale"):
		var mor = state.get("morale")
		if not _whole_number(mor, 0, 100):
			return _invalid_checkpoint("Die Moral des Feldspielstands ist ungültig.")
		world._morale = int(mor)
	if state.has("marriages"):
		var mraw = state.get("marriages")
		if not mraw is Dictionary or mraw.size() > world._rivals.size():
			return _invalid_checkpoint("Die Ehen des Feldspielstands sind ungültig.")
		for house_id in mraw:
			if not world._rivals.has(house_id) or not mraw[house_id] is Dictionary:
				return _invalid_checkpoint("Die Ehen des Feldspielstands sind ungültig.")
			world._marriages[house_id] = mraw[house_id].duplicate()
	if state.has("hostages"):
		var hraw = state.get("hostages")
		if not hraw is Dictionary or hraw.size() > world.fields.size():
			return _invalid_checkpoint("Die Geiseln des Feldspielstands sind ungültig.")
		for held in hraw:
			var hrow = hraw[held]
			if not hrow is Dictionary or hrow.size() != 2 or not hrow.get("holder") is String or not _whole_number(hrow.get("until"), 0, world.month + Diplomacy.HOSTAGE_MONTHS):
				return _invalid_checkpoint("Die Geiseln des Feldspielstands sind ungültig.")
			var holder: String = str(hrow.holder)
			if holder != "player" and not world._rivals.has(holder):
				return _invalid_checkpoint("Die Geiseln des Feldspielstands sind ungültig.")
			world._hostages[held] = {"holder": holder, "until": int(hrow.until)}
	if state.has("tributes"):
		var traw = state.get("tributes")
		if not traw is Dictionary or traw.size() > world.fields.size():
			return _invalid_checkpoint("Die Tribute des Feldspielstands sind ungültig.")
		for from_id in traw:
			var trow = traw[from_id]
			if not trow is Dictionary or trow.size() != 3 or not trow.get("to") is String or not _whole_number(trow.get("amount"), Diplomacy.TRIBUTE_MIN) or not _whole_number(trow.get("until"), 0, world.month + Diplomacy.TRIBUTE_MONTHS):
				return _invalid_checkpoint("Die Tribute des Feldspielstands sind ungültig.")
			var to_id: String = str(trow.to)
			if from_id != "player" and not world._rivals.has(from_id):
				return _invalid_checkpoint("Die Tribute des Feldspielstands sind ungültig.")
			if to_id != "player" and not world._rivals.has(to_id):
				return _invalid_checkpoint("Die Tribute des Feldspielstands sind ungültig.")
			world._tributes[from_id] = {"to": to_id, "amount": int(trow.amount), "until": int(trow.until)}
	if state.has("alliances"):
		var araw = state.get("alliances")
		if not araw is Dictionary or araw.size() > world._rivals.size():
			return _invalid_checkpoint("Die Bündnisse des Feldspielstands sind ungültig.")
		for ally in araw:
			var arow = araw[ally]
			if not world._rivals.has(ally) or not arow is Dictionary or arow.size() != 2 or not _whole_number(arow.get("until"), 0, world.month + Diplomacy.ALLIANCE_MONTHS) or not arow.get("terms") is Dictionary or not Diplomacy.valid_terms(arow.terms):
				return _invalid_checkpoint("Die Bündnisse des Feldspielstands sind ungültig.")
			world._alliances[ally] = {"until": int(arow.until), "terms": arow.terms.duplicate()}
	if state.has("seen"):
		var sraw = state.get("seen")
		if not sraw is Dictionary or sraw.size() > world.fields.size():
			return _invalid_checkpoint("Die Sicht des Feldspielstands ist ungültig.")
		for fid in sraw:
			var seen_val = sraw[fid]
			if not world.fields.has(fid) or not (seen_val is bool or _whole_number(seen_val, 0, 1)):
				return _invalid_checkpoint("Die Sicht des Feldspielstands ist ungültig.")
			if bool(seen_val):
				world._seen[fid] = true
	if state.has("scouts"):
		var scraw = state.get("scouts")
		if not scraw is Dictionary or scraw.size() > world.fields.size():
			return _invalid_checkpoint("Die Kundschafter des Feldspielstands sind ungültig.")
		for fid in scraw:
			if not world.fields.has(fid) or not _whole_number(scraw[fid], world.month, world.month + 10):
				return _invalid_checkpoint("Die Kundschafter des Feldspielstands sind ungültig.")
			world._scouts[fid] = int(scraw[fid])
	if schema >= 4:
		if not world._restore_dynasty(state.get("dynasty")):
			return _invalid_checkpoint("Die Herrscherfolge im Feldspielstand ist ungültig.")
	else:
		world._dynasty.since = world.month
	if schema >= 5 and not world._restore_court(state.get("court")):
		return _invalid_checkpoint("Aufträge des Hofes sind im Feldspielstand ungültig.")
	if schema >= 8 and not world._restore_innovations(state.get("innovations")):
		return _invalid_checkpoint("Die langfristige Forschung im Feldspielstand ist ungültig.")
	if schema >= 6 and not world._restore_roads(state.get("roads"), schema):
		return _invalid_checkpoint("Das Straßenverzeichnis des Spielstands ist ungültig.")
	if schema >= 7 and not world._restore_events(state.get("events")):
		return _invalid_checkpoint("Die Feldereignisse des Spielstands sind ungültig.")
	if state.has("log") and not world._restore_campaign_log(state.get("log")):
		return _invalid_checkpoint("Die Kampagnenchronik des Spielstands ist ungültig.")
	return {"ok": true, "world": world, "message": ""}

func _restore_dynasty(raw: Variant) -> bool:
	if not raw is Dictionary or (raw.size() != 7 and raw.size() != 8) or not raw.get("design") is Dictionary or not raw.get("custom") is bool \
			or not _whole_number(raw.get("since"), 1, month) or not _whole_number(raw.get("generation"), 1) \
			or not raw.get("method") is String or not raw.get("predecessor") is String or not raw.get("partner") is String:
		return false
	var checked := Design.validate_for_homes(raw.design, [site_by_id(player)])
	if not checked.ok:
		return false
	var generation := int(raw.generation)
	var since := int(raw.since)
	if (generation - 1) * Dynasty.MIN_REIGN >= since:
		return false
	if generation == 1:
		if raw.method != "founder" or raw.predecessor != "" or raw.partner != "":
			return false
	else:
		if not Dynasty.ROUTES.has(raw.method) or raw.predecessor.strip_edges().is_empty() or raw.predecessor.length() > 48:
			return false
		for index in raw.predecessor.length():
			var letter: int = raw.predecessor.unicode_at(index)
			if letter < 32 or letter == 127:
				return false
		if raw.method == "political":
			if raw.partner == player or site_by_id(raw.partner).is_empty():
				return false
		elif raw.partner != "":
			return false
	var trait_value := "Bauer"
	if raw.size() == 8:
		if not raw.get("trait") is String or not Dynasty.TRAITS.has(raw.trait):
			return false
		trait_value = str(raw.trait)
	elif raw.get("trait") != null:
		return false
	_dynasty = {"design": checked.profile, "custom": raw.custom, "since": since, "generation": generation, "method": raw.method,
		"predecessor": raw.predecessor, "partner": raw.partner, "trait": trait_value}
	return true

func _restore_rivals(raw: Variant, schema: int) -> bool:
	if not raw is Dictionary:
		return false
	if raw.has(Rivals.COUNCIL) and not _add_council():
		return false
	if raw.size() != _rivals.size():
		return false
	for field in fields.values():
		if field.owner != player:
			field.owner = ""
	var maximum_pact := Rivals.TREATY_MONTHS if schema >= 9 else Rivals.PACT_MONTHS
	for id in raw:
		var row = raw[id]
		if not _rivals.has(id) or not row is Dictionary or not row.get("holdings") is Dictionary:
			return false
		if not _whole_number(row.get("materials"), 0, Rivals.STOCK_LIMIT) \
				or not _whole_number(row.get("pact_until"), 0, month + maximum_pact):
			return false
		var expires := int(row.pact_until)
		if expires > 0 and (expires <= month or row.holdings.is_empty()):
			return false
		for field_id in row.holdings:
			if not _restore_rival_field(field_id, row.holdings[field_id], id):
				return false
		var personality := str(row.get("personality", "balanced"))
		if not Rivals.PERSONALITIES.has(personality) and personality != "balanced":
			return false
		_rivals[id] = {"materials": int(row.materials), "pact_until": expires, "personality": personality}
	for site in sites:
		var holder: String = fields[site.field].owner
		if holder.is_empty() or (schema < 3 and holder not in [player, site.id]):
			return false
	return true

func _restore_demand(raw: Variant, earliest: Variant) -> bool:
	if not raw is Dictionary or not _whole_number(earliest, 2, maxi(FIRST_CONFLICT, month + CONFLICT_RECOVERY)):
		return false
	_next_demand = int(earliest)
	if raw.is_empty():
		return true
	if raw.size() != 6 or not raw.get("house") is String or not raw.get("origin") is String or not raw.get("target") is String:
		return false
	if not _whole_number(raw.get("issued"), _next_demand, month) or not _whole_number(raw.get("due"), month, month + CONFLICT_DEADLINE) \
			or int(raw.due) != int(raw.issued) + CONFLICT_DEADLINE or not _whole_number(raw.get("strength"), 5, Rivals.MAX_EXPEDITION):
		return false
	if not _valid_demand_border(raw.house, raw.origin, raw.target):
		return false
	_demand = {"house": raw.house, "origin": raw.origin, "target": raw.target,
		"issued": int(raw.issued), "due": int(raw.due), "strength": int(raw.strength)}
	return true

func _restore_rival_field(id: Variant, building: Variant, owner: String) -> bool:
	if not fields.has(id) or not building is String or (building != "" and not Battle.BUILDINGS.has(building)):
		return false
	var field: Dictionary = fields[id]
	if field.owner != "" or (field.building != "" and field.building != building):
		return false
	field.owner = owner
	field.building = building
	return true

func _add_council() -> bool:
	if _local_fort.is_empty() or month < 2:
		return false
	sites.append({"id": Rivals.COUNCIL, "name": "Grenzrat", "culture": "Unabhängiger Vorposten", "color": "#e78e7a",
		"field": _local_fort, "point": _field_center(fields[_local_fort]), "playable": false, "simulated": true})
	_rivals[Rivals.COUNCIL] = Rivals.initial_state()
	return true

func _owns_connected_fields(owned: Dictionary) -> bool:
	var reached := {selected: true}
	var pending := [selected]
	var cursor := 0
	while cursor < pending.size():
		for id in fields[pending[cursor]].neighbors:
			if owned.has(id) and not reached.has(id):
				reached[id] = true
				pending.append(id)
		cursor += 1
	return reached.size() == owned.size()

static func _whole_number(value: Variant, lower: int, upper: int = MAX_JSON_INTEGER) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value == floor(value) \
		and value >= lower and value <= upper

static func _invalid_checkpoint(message: String) -> Dictionary:
	return {"ok": false, "message": message}

func site_by_id(id: String) -> Dictionary:
	for site in sites:
		if site.id == id:
			return site
	return {}

func field_at(point: Vector2) -> String:
	for field in fields.values():
		for part in field.parts:
			if Geometry2D.is_point_in_polygon(point, part.outer) and not part.holes.any(
					func(hole): return Geometry2D.is_point_in_polygon(point, hole)):
				return field.id
	return ""

func can_settle(id: String) -> bool:
	var field: Dictionary = fields.get(id, {})
	return active_battle == null and materials >= SETTLEMENT_COST and not field.is_empty() and field.owner == "" and field.neighbors.any(
		func(neighbor): return fields[neighbor].owner == player)

func settle(id: String) -> bool:
	if not can_settle(id):
		return false
	materials -= SETTLEMENT_COST
	_transfer_field(id, player)
	return true

func _transfer_field(id: String, owner: String) -> void:
	fields[id].owner = owner
	_rival_exhausted.clear()
	if owner == player:
		_seen[id] = true

func can_build(id: String) -> bool:
	var field: Dictionary = fields.get(id, {})
	return active_battle == null and materials >= BUILDING_COST and not field.is_empty() and field.owner == player and field.building == ""

func build(id: String, kind: String) -> bool:
	if not Battle.BUILDINGS.has(kind) or not can_build(id):
		return false
	materials -= BUILDING_COST
	fields[id].building = kind
	return true

func founding_profile(start_id: String) -> Dictionary:
	var site := site_by_id(start_id)
	if site.is_empty() or not bool(site.playable):
		return {}
	var profile := Design.defaults(null, start_id)
	var person := Dynasty.candidate(2000, start_id, 1, "cadet")
	profile.house = site.name
	profile.ruler = person.name
	profile.age = person.age
	profile.gender = person.gender
	profile.portrait = person.portrait
	profile.crest = posmod(sites.find(site), Design.CRESTS)
	return profile

func player_color() -> Color:
	if _dynasty.get("custom", false):
		return Design.PALETTE[int(_dynasty.design.color)]
	return Color(str(site_by_id(player).get("color", "d7a259")))

func ruler_summary() -> Dictionary:
	if _dynasty.is_empty():
		return {}
	var person := Dynasty.person(_dynasty, world_seed, player)
	var since := int(_dynasty.since)
	var design: Dictionary = _dynasty.design
	person.end = Dynasty.end_month(_dynasty, int(person.age))
	person.age = int(person.age) + int((month - since) / 12.0)
	person.since = since
	person.house = design.house
	person.land = design.land
	person.crest = design.crest
	person.color = design.color
	person.generation = _dynasty.generation
	person.method = _dynasty.method
	person.predecessor = _dynasty.predecessor
	person.partner = _dynasty.partner
	person.trait = str(_dynasty.get("trait", "Bauer"))
	return person

func succession_due() -> bool:
	return not _dynasty.is_empty() and month >= int(ruler_summary().end) and not campaign_complete()

func campaign_complete() -> bool:
	return month >= target_month

func specialize(id: String, kind: String) -> bool:
	if not fields.has(id) or str(fields[id].get("owner", "")) != player or active_battle != null or is_defeated() or campaign_complete():
		return false
	if kind not in ["", "food", "materials", "levy"]:
		return false
	var current := str(fields[id].get("specialization", ""))
	var changing := kind != current
	if kind != "" and changing and materials < 2:
		return false
	if kind != "" and changing:
		materials -= 2
	fields[id].specialization = kind
	if kind == "food" and changing:
		_food_bonus[id] = int(_food_bonus.get(id, 0)) + 1
	return true

func specialize_field(id: String, kind: String) -> bool:
	return specialize(id, kind)

func trade_food(id: String) -> bool:
	if not fields.has(id) or str(fields[id].get("owner", "")) != player or active_battle != null or is_defeated() or campaign_complete():
		return false
	if materials < 5:
		return false
	materials -= 5
	_food_bonus[id] = int(_food_bonus.get(id, 0)) + 1
	return true

func trade(id: String) -> bool:
	return trade_food(id)

func trade_materials_for_food(id: String) -> bool:
	return trade_food(id)

func snapshot_undo() -> void:
	_undo_checkpoint = checkpoint()

func has_undo() -> bool:
	return not _undo_checkpoint.is_empty()

func pop_undo() -> Dictionary:
	var state := _undo_checkpoint
	_undo_checkpoint = {}
	return state

func log_event(text: String) -> void:
	if text.strip_edges().is_empty():
		return
	_campaign_log.append(text.strip_edges())
	if _campaign_log.size() > 64:
		_campaign_log.pop_front()

func campaign_summary() -> Dictionary:
	var report := muster()
	var ruler := ruler_summary()
	return {"months": month, "fields": report.fields, "materials": materials, "levy": report.levy,
		"generation": int(ruler.get("generation", 1)), "ruler": str(ruler.get("name", "")), "house": str(ruler.get("house", "")),
		"difficulty": difficulty, "log": _campaign_log.duplicate(), "defeated": is_defeated(), "complete": campaign_complete()}

func succession_options() -> Dictionary:
	if _dynasty.is_empty():
		return {}
	var partner := ""
	for id in _rivals:
		var expires := pact_until(id)
		if expires > month and (expires > pact_until(partner) or (expires == pact_until(partner) and id < partner)):
			partner = id
	var can_change := month >= int(_dynasty.since) + Dynasty.MIN_REIGN and not campaign_complete() \
		and not is_defeated() and active_battle == null
	var has_cadet := int(muster().fields) >= 2
	var result := {}
	for route in Dynasty.ROUTES:
		var option: Dictionary = Dynasty.ROUTES[route].duplicate()
		option.candidate = Dynasty.candidate(world_seed, player, int(_dynasty.generation) + 1, route)
		option.partner = partner if route == "political" else ""
		option.eligible = can_change and option.cost <= materials and (route != "cadet" or has_cadet) \
			and (route != "political" or not partner.is_empty())
		result[route] = option
	return result

func proclaim_successor(route: String) -> bool:
	var option: Dictionary = succession_options().get(route, {})
	if not bool(option.get("eligible", false)):
		return false
	var outgoing: String = ruler_summary().name
	materials -= int(option.cost)
	_dynasty.since = month
	_dynasty.generation = int(_dynasty.generation) + 1
	_dynasty.method = route
	_dynasty.predecessor = outgoing
	_dynasty.partner = option.partner
	_dynasty["trait"] = str(option.candidate.get("trait", Dynasty.trait_for(world_seed, player, int(_dynasty.generation))))
	if route == "political":
		_rivals[option.partner].pact_until = maxi(pact_until(option.partner), month + Rivals.PACT_MONTHS)
	_prune_court()
	_prune_events()
	log_event("Nachfolge: %s übernimmt die Herrschaft." % ruler_summary().name)
	return true

func council_order() -> Dictionary:
	return _court_order.duplicate()

func council_effects() -> Dictionary:
	return _court_effects.duplicate(true)

func council_preview(kind: String, target: String) -> Dictionary:
	if not Council.ACTIONS.has(kind):
		return {"ok": false, "reason": "Unbekannter Hofauftrag."}
	var action: Dictionary = Council.ACTIONS[kind]
	var reason := ""
	var field: Dictionary = fields.get(target, {})
	var partner := str(field.get("owner", "")) if kind == "envoy" else ""
	if active_battle != null or is_defeated() or campaign_complete():
		reason = "In dieser Lage kann der Hof keinen Auftrag erteilen."
	elif not _court_order.is_empty():
		reason = "Der Hof bearbeitet bereits einen Auftrag."
	elif _court_effects.has(kind):
		reason = "Die bisherige Maßnahme wirkt noch."
	elif not _valid_court_target(kind, target, partner):
		reason = "Wähle ein eigenes Feld mit %s." % Battle.BUILDINGS[action.building] if kind != "envoy" \
			else "Wähle ein fremdes Nachbarfeld ohne Pakt oder offene Forderung."
	elif materials < int(action.cost):
		reason = "Es fehlen Werkstoffe."
	elif month + Council.MONTHS > Calendar.LAST_MONTH + 1:
		reason = "Vor Ende der Kampagne bleibt zu wenig Zeit."
	return {"ok": reason.is_empty(), "reason": reason, "cost": action.cost, "due": month + Council.MONTHS, "partner": partner}

func dispatch_council(kind: String, target: String) -> bool:
	var offer := council_preview(kind, target)
	if not offer.ok:
		return false
	materials -= int(offer.cost)
	_court_order = {"kind": kind, "target": target, "due": offer.due, "partner": offer.partner}
	return true

func _valid_court_target(kind: String, target: String, partner: String = "") -> bool:
	var field: Dictionary = fields.get(target, {})
	if field.is_empty():
		return false
	if kind == "envoy":
		return field.owner == partner and _rivals.has(partner) and pact_until(partner) <= month \
			and _demand.get("house") != partner and Rivals.borders_owner(fields, field, player)
	return partner.is_empty() and field.owner == player and field.building == Council.ACTIONS[kind].building

func _restore_court(raw: Variant) -> bool:
	if not raw is Dictionary or raw.size() != 2 or not raw.get("order") is Dictionary or not raw.get("effects") is Dictionary:
		return false
	var order: Dictionary = raw.order
	if not order.is_empty():
		if order.size() != 4 or not order.get("kind") is String or not Council.ACTIONS.has(order.kind) \
				or not order.get("target") is String or not order.get("partner") is String \
				or not _whole_number(order.get("due"), month + 1, mini(month + Council.MONTHS, Calendar.LAST_MONTH + 1)) \
				or raw.effects.has(order.kind) or not _valid_court_target(order.kind, order.target, order.partner):
			return false
		_court_order = {"kind": order.kind, "target": order.target, "partner": order.partner, "due": int(order.due)}
	for kind in raw.effects:
		var effect = raw.effects[kind]
		if kind not in ["guard", "supply"] or not effect is Dictionary or effect.size() != 2 \
				or not effect.get("target") is String or not _whole_number(effect.get("until"), month + 1, month + Council.EFFECT_MONTHS) \
				or not _valid_court_target(kind, effect.target):
			return false
		_court_effects[kind] = {"target": effect.target, "until": int(effect.until)}
	return true

func _prune_court() -> String:
	for kind in _court_effects.keys():
		var effect: Dictionary = _court_effects[kind]
		if month >= int(effect.until) or not _valid_court_target(kind, effect.target):
			_court_effects.erase(kind)
	if not _court_order.is_empty() and not _valid_court_target(_court_order.kind, _court_order.target, _court_order.partner):
		_court_order.clear()
		return "Der Hofauftrag wurde abgebrochen. Die Lage am Zielfeld hat sich geändert."
	return ""

func _update_court() -> String:
	var cancellation := _prune_court()
	if _court_order.is_empty() or month < int(_court_order.due):
		return cancellation
	var order := _court_order
	_court_order = {}
	if order.kind == "envoy":
		_rivals[order.partner].materials = mini(Rivals.STOCK_LIMIT, int(_rivals[order.partner].materials) + int(Council.ACTIONS.envoy.cost))
		_rivals[order.partner].pact_until = month + Rivals.PACT_MONTHS
		return "Die Gesandtschaft schließt einen Versorgungspakt mit %s." % site_by_id(order.partner).name
	_court_effects[order.kind] = {"target": order.target, "until": month + Council.EFFECT_MONTHS}
	return "Grenzwache eingetroffen. +%d Rekruten bei der Verteidigung." % Council.GUARDS if order.kind == "guard" \
		else "Vorräte eingelagert. +%d Versorgung aus dem Speicher." % Council.SUPPLY

func road_links() -> Array:
	return _road_links.values().duplicate(true)

func road_open(a: String, b: String) -> bool:
	return int(_road_links.get(Roads.key(a, b), {}).get("due", -1)) == 0 and _own_road_ends(a, b)

func road_supply(id: String) -> int:
	return Roads.supply(fields, _road_links, id, player)

func road_upgrade_preview(from: String, to: String) -> Dictionary:
	var current: Dictionary = _road_links.get(Roads.key(from, to), {})
	var level := int(current.get("surface", 0)) + 1
	if current.is_empty() or int(current.due) != 0 or not _own_road_ends(from, to):
		return {"ok": false, "reason": "Erfordert eine fertige Straße zwischen eigenen Feldern."}
	if level >= Roads.LEVELS.size():
		return {"ok": false, "reason": ""}
	var spec: Dictionary = Roads.LEVELS[level]
	var reason := ""
	if not _knows_technology(spec.tech):
		reason = "Forschung erforderlich: %s." % Innovations.name_of(spec.tech)
	elif active_battle != null or month + int(spec.months) > Calendar.LAST_MONTH + 1:
		reason = "Der Ausbau ist in dieser Lage nicht möglich."
	elif _road_work_busy():
		reason = "Ein Straßenabschnitt befindet sich bereits im Bau."
	elif materials < int(spec.cost):
		reason = "Für den Ausbau fehlen Werkstoffe."
	return {"ok": reason.is_empty(), "reason": reason, "level": level, "name": spec.name,
		"cost": spec.cost, "months": spec.months}

func upgrade_road(from: String, to: String) -> bool:
	var quote := road_upgrade_preview(from, to)
	if not quote.ok:
		return false
	_road_links[Roads.key(from, to)].work_due = month + int(quote.months)
	materials -= int(quote.cost)
	return true

func road_destinations(from: String) -> Array[String]:
	var result: Array[String] = []
	if not fields.has(from) or fields[from].owner != player:
		return result
	for id: String in fields[from].neighbors:
		if fields[id].owner == player:
			result.append(id)
	return result

func _own_road_ends(a: String, b: String) -> bool:
	return fields.has(a) and fields.has(b) and fields[a].owner == player and fields[b].owner == player

func _road_adjacency(a: String, b: String) -> bool:
	return a != b and fields.has(a) and fields.has(b) and fields[a].neighbors.has(b) and fields[b].neighbors.has(a)

func road_preview(from: String, to: String) -> Dictionary:
	var current: Dictionary = _road_links.get(Roads.key(from, to), {})
	if not current.is_empty():
		return {"ok": false, "existing": current.duplicate(), "reason": "Diese Verbindung ist bereits angelegt."}
	var reason := ""
	if not _own_road_ends(from, to) or not _road_adjacency(from, to):
		reason = "Wähle zwei benachbarte eigene Felder."
	elif not unlocked.has("roads"):
		reason = "Erforsche zuerst den Wegebau."
	elif active_battle != null or month + Roads.MONTHS > Calendar.LAST_MONTH + 1:
		reason = "Ein Straßenbau ist in dieser Lage nicht möglich."
	elif _road_work_busy():
		reason = "Ein anderer Straßenabschnitt befindet sich im Bau."
	elif materials < Roads.COST:
		reason = "Für die Straße fehlen Werkstoffe."
	return {"ok": reason.is_empty(), "reason": reason}

func lay_road(from: String, to: String) -> bool:
	if not road_preview(from, to).ok:
		return false
	var first := from if from < to else to
	var second := to if from < to else from
	_road_links[Roads.key(first, second)] = {"from": first, "to": second, "due": month + Roads.MONTHS}
	materials -= Roads.COST
	return true

func _road_work_busy() -> bool:
	return _road_links.values().any(func(route): return _road_work_due(route) > 0)

static func _road_work_due(road: Dictionary) -> int:
	return int(road.get("work_due", road.due))

func _restore_roads(value: Variant, schema: int) -> bool:
	if not value is Array or value.size() > fields.size() * 3 or (not value.is_empty() and not unlocked.has("roads")):
		return false
	var pending := false
	for raw in value:
		if (not raw is Dictionary or not raw.get("from") is String or not raw.get("to") is String
				or raw.keys().any(func(key): return key not in ["from", "to", "due", "surface", "work_due"])):
			return false
		if schema < 8 and (raw.has("surface") or raw.has("work_due")):
			return false
		var a: String = raw.from
		var b: String = raw.to
		if a >= b or not _road_adjacency(a, b) or _road_links.has(Roads.key(a, b)) \
				or not _whole_number(raw.get("due"), 0, mini(month + Roads.MONTHS, Calendar.LAST_MONTH + 1)):
			return false
		var due := int(raw.due)
		var row := {"from": a, "to": b, "due": due}
		var level := 0
		if raw.has("surface"):
			if due > 0 or not _whole_number(raw.surface, 1, Roads.LEVELS.size() - 1):
				return false
			level = int(raw.surface)
			var spec: Dictionary = Roads.LEVELS[level]
			var minimum_month := Innovations.earliest_start(spec.tech) + int(Innovations.PROJECTS[spec.tech].months) + 1
			if not _knows_technology(spec.tech) or month < minimum_month:
				return false
			row.surface = level
		if raw.has("work_due"):
			if due > 0 or level + 1 >= Roads.LEVELS.size():
				return false
			var spec: Dictionary = Roads.LEVELS[level + 1]
			if not _knows_technology(spec.tech) or not _whole_number(raw.work_due, month + 1, mini(month + int(spec.months), Calendar.LAST_MONTH + 1)):
				return false
			row.work_due = int(raw.work_due)
		var finish := _road_work_due(row)
		if finish > 0:
			if pending or finish <= month or not _own_road_ends(a, b):
				return false
			pending = true
		_road_links[Roads.key(a, b)] = row
	return true

func _prune_road_works() -> void:
	for key in _road_links.keys():
		var road: Dictionary = _road_links[key]
		if int(road.due) > 0 and not _own_road_ends(road.from, road.to):
			_road_links.erase(key)
		elif road.has("work_due") and not _own_road_ends(road.from, road.to):
			road.erase("work_due")

func _finish_road_works() -> String:
	_prune_road_works()
	for road in _road_links.values():
		if int(road.get("work_due", 0)) == month:
			road.surface = int(road.get("surface", 0)) + 1
			road.erase("work_due")
			return "%s fertig. Die Verbindung ist ausgebaut." % Roads.LEVELS[road.surface].name
		if int(road.due) == month:
			road.due = 0
			return "Eine Straße ist fertig. Sie verbindet zwei eigene Felder."
	return ""

func pending_event() -> Dictionary:
	return _field_event.duplicate()

func recent_event_ids() -> Array:
	return _recent_events.duplicate()

func event_supply(target: String) -> int:
	if _event_effect.get("target") == target and int(_event_effect.get("until", 0)) > month:
		return int(Events.STORIES[_event_effect.id].choices[_event_effect.choice].get("supply", 0))
	return 0

func event_choice(index: int) -> Dictionary:
	if _field_event.is_empty():
		return {}
	var choices: Array = Events.STORIES[_field_event.id].choices
	if index < 0 or index >= choices.size():
		return {}
	var option: Dictionary = choices[index].duplicate()
	var sum := materials + int(option.get("stock", 0))
	option.ok = active_battle == null and not campaign_complete() and sum >= 0 and sum <= MAX_JSON_INTEGER
	return option

func resolve_field_event(id: String, index: int) -> bool:
	_prune_events()
	if _field_event.get("id", "") != id:
		return false
	var option := event_choice(index)
	if not bool(option.get("ok", false)):
		return false
	var target: String = _field_event.target
	materials += int(option.get("stock", 0))
	if option.has("supply"):
		_event_effect = {"id": id, "target": target, "choice": index, "until": month + Events.LIFETIME}
	if option.has("recover"):
		var remaining := int(_losses.get(player, 0)) - int(option.recover)
		if remaining <= 0:
			_losses.erase(player)
		else:
			_losses[player] = remaining
	if option.get("accelerate", false):
		for road in _road_links.values():
			if _road_work_due(road) > month + 1 and target in [road.from, road.to]:
				var due_key := "work_due" if road.has("work_due") else "due"
				road[due_key] -= 1
				break
	_field_event.clear()
	log_event("Ereignis gelöst: %s." % id)
	return true

func _restore_events(raw: Variant) -> bool:
	if not raw is Dictionary or raw.size() != 3 or not raw.get("pending") is Dictionary \
			or not raw.get("effect") is Dictionary or not raw.get("recent") is Array or raw.recent.size() > Events.MEMORY:
		return false
	for id in raw.recent:
		if not id is String or not Events.STORIES.has(id) or _recent_events.has(id):
			return false
		_recent_events.append(id)
	var event: Dictionary = raw.pending
	var effect: Dictionary = raw.effect
	if not event.is_empty():
		if event.size() != 3 or not event.get("id") is String or not event.get("target") is String \
				or not _whole_number(event.get("opened"), maxi(1, month - Events.LIFETIME + 1), month) \
				or int(event.opened) % Events.INTERVAL != 0 or _recent_events.is_empty() or event.id != _recent_events[-1] \
				or not Events.build_targets(self).get(event.id, []).has(event.target) or not effect.is_empty():
			return false
		_field_event = {"id": event.id, "target": event.target, "opened": int(event.opened)}
	if not effect.is_empty():
		if effect.size() != 4 or not effect.get("id") is String or not Events.STORIES.has(effect.id) or not effect.get("target") is String \
				or _recent_events.is_empty() or effect.id != _recent_events[-1] or not _whole_number(effect.get("until"), month + 1, month + Events.LIFETIME) \
				or not _whole_number(effect.get("choice"), 0, Events.STORIES[effect.id].choices.size() - 1) \
				or not Events.STORIES[effect.id].choices[int(effect.choice)].has("supply") \
				or not fields.has(effect.target) or fields[effect.target].owner != player:
			return false
		_event_effect = {"id": effect.id, "target": effect.target, "choice": int(effect.choice), "until": int(effect.until)}
	return true

func _restore_campaign_log(raw: Variant) -> bool:
	if not raw is Array or raw.size() > 64:
		return false
	for entry in raw:
		if not entry is String or entry.strip_edges().is_empty() or entry.length() > 120:
			return false
	_campaign_log.clear()
	for entry in raw:
		_campaign_log.append(str(entry))
	return true

func _prune_events() -> void:
	if not _field_event.is_empty() and (campaign_complete() or month >= int(_field_event.opened) + Events.LIFETIME \
			or not Events.build_targets(self).get(_field_event.id, []).has(_field_event.target)):
		_field_event.clear()
	if not _event_effect.is_empty() and (month >= int(_event_effect.until) or fields[_event_effect.target].owner != player):
		_event_effect.clear()

func _open_event() -> bool:
	_prune_events()
	if campaign_complete() or month % Events.INTERVAL != 0:
		return false
	_field_event = Events.pick(self, _recent_events)
	if _field_event.is_empty():
		return false
	_recent_events.erase(_field_event.id)
	_recent_events.append(_field_event.id)
	if _recent_events.size() > Events.MEMORY:
		_recent_events.pop_front()
	return true

func advance_month() -> bool:
	if player.is_empty() or active_battle != null or is_defeated() or demand_due() or succession_due() or campaign_complete():
		return false
	month += 1
	month_milestone = ""
	_process_diplomacy()
	_process_scouts()
	for house_id in _losses.keys():
		var remaining := maxi(0, int(_losses[house_id]) - 4)
		if remaining == 0:
			_losses.erase(house_id)
		else:
			_losses[house_id] = remaining
	for field in fields.values():
		if field.owner == player:
			materials += int(field.materials)
			if str(field.get("specialization", "")) == "materials":
				materials += 1
			if str(field.get("specialization", "")) == "food" and current_season() == "spring":
				field.food = mini(10, int(field.food) + 1)
	if str(_dynasty.get("trait", "")) == "Händler":
		materials += 2
	var founded := ""
	if not _rivals.has(Rivals.COUNCIL) and not _local_fort.is_empty() and fields[_local_fort].owner == "" and _add_council():
		founded = Rivals.COUNCIL
		_transfer_field(_local_fort, founded)
	var changes := Rivals.advance(fields, _rivals, player, world_seed, month, founded, _rival_exhausted)
	for id in _rivals:
		if id == Rivals.COUNCIL:
			continue
		var house: Dictionary = _rivals[id]
		if str(house.get("personality", "balanced")) != "aggressive":
			continue
		var adjacent := false
		for f in fields.values():
			if f.owner != id:
				continue
			for n in f.neighbors:
				if fields[n].owner == player:
					adjacent = true
		if adjacent:
			house.materials = mini(Rivals.STOCK_LIMIT, int(house.materials) + 1)
	var news: PackedStringArray = []
	if not founded.is_empty():
		news.append("Am Vorposten hat sich ein Grenzrat gebildet.")
	if changes.x > 0:
		news.append("Nachbarhäuser besiedeln %d freie Felder." % changes.x if changes.x > 1 else "Ein Nachbarhaus besiedelt ein freies Feld.")
	if changes.y > 0:
		news.append("Nachbarhäuser errichten %d Bauwerke." % changes.y if changes.y > 1 else "Ein Nachbarhaus errichtet ein Bauwerk.")
	var road_news := _finish_road_works()
	if not road_news.is_empty():
		news.append(road_news)
		month_milestone = "works"
	if not _research_order.is_empty() and int(_research_order.due) == month:
		_known_innovations.append(_research_order.kind)
		news.append("Forschung abgeschlossen: %s." % Innovations.name_of(_research_order.kind))
		_research_order.clear()
		month_milestone = "research"
	var court_news := _update_court()
	if not court_news.is_empty():
		news.append(court_news)
		if month_milestone.is_empty():
			month_milestone = "court"
	if _issue_demand():
		news.append("%s erhebt eine Grenzforderung." % site_by_id(_demand.house).name)
		var cancellation := _prune_court()
		if not cancellation.is_empty():
			news.append(cancellation)
	if _open_event():
		news.append("Ein Ereignis wartet auf deine Entscheidung.")
	month_news = " ".join(news)
	return true

func date_text() -> String:
	return Calendar.format_index(month - 1)

func current_season() -> String:
	var m := (month - 1) % 12 + 1
	if m in [12, 1, 2]:
		return "winter"
	if m in [3, 4, 5]:
		return "spring"
	if m in [6, 7, 8]:
		return "summer"
	return "autumn"

func season_name() -> String:
	match current_season():
		"winter": return "Winter"
		"spring": return "Frühling"
		"summer": return "Sommer"
		"autumn": return "Herbst"
	return ""

func pact_until(owner: String) -> int:
	return int(_rivals.get(owner, {}).get("pact_until", 0))

func demand() -> Dictionary:
	return _demand.duplicate()

func demand_due() -> bool:
	return not _demand.is_empty() and month >= int(_demand.due)

func is_defeated() -> bool:
	return not player.is_empty() and not fields.values().any(func(field): return field.owner == player)

func _issue_demand() -> bool:
	if not _demand.is_empty() or month < _next_demand or month % 2 != 0:
		return false
	var border_houses := {}
	for field in fields.values():
		if field.owner == player:
			for id in field.neighbors:
				var neighbor_owner: String = fields[id].owner
				if _rivals.has(neighbor_owner):
					border_houses[neighbor_owner] = true
	var available := {}
	for id in border_houses:
		if pact_until(id) <= month and int(_rivals[id].materials) >= Rivals.MOBILIZATION_COST:
			available[id] = muster(id).levy
	if available.is_empty():
		return false
	var offer := Rivals.choose_demand(fields, player, available)
	if offer.is_empty():
		return false
	_rivals[offer.house].materials -= Rivals.MOBILIZATION_COST
	offer.issued = month
	offer.due = month + CONFLICT_DEADLINE
	_demand = offer
	return true

func _valid_demand_border(house: String, origin: String, target: String) -> bool:
	return _rivals.has(house) and fields.has(origin) and fields.has(target) and pact_until(house) <= month \
		and fields[origin].owner == house and fields[target].owner == player and fields[target].neighbors.has(origin)

func _close_demand() -> void:
	_demand.clear()
	_next_demand = month + CONFLICT_RECOVERY

func resolve_demand(decision: String) -> bool:
	if active_battle != null or _demand.is_empty() or not _valid_demand_border(_demand.house, _demand.origin, _demand.target):
		return false
	var house_name := str(site_by_id(_demand.house).get("name", "Nachbarhaus"))
	if decision in ["settle", "treaty"]:
		var cost := TREATY_COST if decision == "treaty" else CONFLICT_COST
		var duration := Rivals.TREATY_MONTHS if decision == "treaty" else Rivals.PACT_MONTHS
		if materials < cost:
			return false
		var rival: Dictionary = _rivals[_demand.house]
		materials -= cost
		rival.materials = mini(Rivals.STOCK_LIMIT, int(rival.materials) + cost)
		rival.pact_until = month + duration
	elif decision == "cede":
		_transfer_field(_demand.target, _demand.house)
	else:
		return false
	_close_demand()
	_prune_court()
	_prune_road_works()
	_prune_events()
	log_event("Grenzforderung: %s." % ("Vergleich" if decision == "settle" else ("Vertrag" if decision == "treaty" else "Abtretung")))
	return true

func political_offer(id: String, kind: String) -> Dictionary:
	var field: Dictionary = fields.get(id, {})
	if field.is_empty() or not _rivals.has(field.owner) or not Rivals.borders_owner(fields, field, player):
		return {}
	var live := pact_until(field.owner) > month
	if kind == "pact" and not live and _demand.get("house") != field.owner:
		return {"ok": active_battle == null and materials >= Rivals.PACT_COST, "cost": Rivals.PACT_COST, "owner": field.owner}
	if kind == "cession" and live and Rivals.can_release(fields, field.owner, id, site_by_id(field.owner).field):
		var cost := 5 + (int(field.food) >> 1) + (3 if field.building != "" else 0)
		return {"ok": active_battle == null and materials >= cost, "cost": cost, "owner": field.owner}
	return {}

func accept_offer(id: String, kind: String) -> bool:
	var result := political_offer(id, kind)
	if not bool(result.get("ok", false)):
		return false
	var house: Dictionary = _rivals[result.owner]
	var house_name := str(site_by_id(result.owner).get("name", "Nachbarhaus"))
	materials -= int(result.cost)
	house.materials = mini(Rivals.STOCK_LIMIT, int(house.materials) + int(result.cost))
	if kind == "pact":
		house.pact_until = month + Rivals.PACT_MONTHS
	else:
		_transfer_field(id, player)
		if not fields.values().any(func(field): return field.owner == result.owner):
			house.pact_until = 0
	_prune_court()
	_prune_events()
	return true

func muster(house_id := "") -> Dictionary:
	var owner := player if house_id.is_empty() else house_id
	var report := {"fields": 0, "base": 0, "food": 0, "training": 0, "links": 0, "distant": 0, "storage": 0,
		"lost": int(_losses.get(owner, 0)), "pact_supply": 0, "court_supply": 0, "levy": 0, "veterans": _veterans, "morale": _morale}
	for field in fields.values():
		if field.owner != owner:
			continue
		report.fields += 1
		report.base += int(field.levy)
		if str(field.get("specialization", "")) == "levy":
			report.base += 2
		report.food += int(field.food) + int(_food_bonus.get(field.id, 0))
		if field.building == "training":
			report.training += 12
		if field.building == "storage":
			report.storage += 4
		for neighbor in field.neighbors:
			if str(field.id) < str(neighbor) and fields[neighbor].owner == owner:
				report.links += DIRECT_BONUS
		if int(field.trait) == 3 and _has_owned_second_ring(field, owner):
			report.distant += SECOND_RING_BONUS
	if owner == player:
		if _court_effects.has("supply"):
			report.court_supply = Council.SUPPLY
		for house in _rivals.values():
			if int(house.pact_until) > month:
				report.pact_supply += Rivals.PACT_SUPPLY
	if owner == player and str(_dynasty.get("trait", "")) == "Krieger":
		report.base += 4
	if current_season() == "winter":
		report.food = roundi(float(report.food) * 0.8)
	report.levy = maxi(0, _levy_before_losses(report) - int(report.lost))
	return report

static func _levy_before_losses(report: Dictionary, route_supply := 0) -> int:
	return mini(report.base + report.training + report.links + report.distant,
		4 * maxi(0, report.food + report.storage + report.pact_supply + report.court_supply + route_supply))

func _has_owned_second_ring(field: Dictionary, owner: String) -> bool:
	for first in field.neighbors:
		for second in fields[first].neighbors:
			if second != field.id and not field.neighbors.has(second) and fields[second].owner == owner:
				return true
	return false

func research(kind: String) -> bool:
	if active_battle != null or is_defeated() or not RESEARCH_COST.has(kind) or unlocked.has(kind):
		return false
	var cost := int(RESEARCH_COST[kind])
	if str(_dynasty.get("trait", "")) == "Weiser":
		cost = maxi(1, cost - 1)
	if materials < cost:
		return false
	materials -= cost
	unlocked.append(kind)
	var name := "Bogenbau" if kind == "archers" else ("Schildbau" if kind == "guards" else Innovations.name_of(kind))
	return true

func innovation_state() -> Dictionary:
	return {"known": _known_innovations.duplicate(), "active": _research_order.duplicate()}

func _knows_technology(kind: String) -> bool:
	return unlocked.has(kind) or _known_innovations.has(kind)

func innovation_preview(kind: String) -> Dictionary:
	if not Innovations.PROJECTS.has(kind):
		return {"ok": false, "reason": "Unbekanntes Forschungsprojekt."}
	var spec: Dictionary = Innovations.PROJECTS[kind]
	var reason := ""
	var due := month + int(spec.months)
	var known := _knows_technology(kind)
	if known:
		reason = "Erforscht"
	elif month < Innovations.earliest_month(kind):
		reason = "Verfügbar ab %d n. Chr." % spec.year
	elif not _research_order.is_empty():
		reason = "Am Hof läuft bereits ein Forschungsprojekt."
	elif active_battle != null or is_defeated() or due > Calendar.LAST_MONTH + 1:
		reason = "In dieser Lage kann kein Auftrag begonnen werden."
	else:
		var missing: PackedStringArray = []
		for id: String in spec.requires:
			if not _knows_technology(id):
				missing.append(Innovations.name_of(id))
		if not missing.is_empty():
			reason = "Voraussetzung: %s." % ", ".join(missing)
		elif materials < maxi(1, int(spec.cost) - (1 if str(_dynasty.get("trait", "")) == "Weiser" else 0)):
			reason = "Für den Auftrag fehlen Werkstoffe."
	return {"ok": reason.is_empty(), "reason": reason, "known": known, "due": due, "cost": spec.cost}

func start_innovation(kind: String) -> bool:
	var quote := innovation_preview(kind)
	if not quote.ok:
		return false
	var cost := int(quote.cost)
	if str(_dynasty.get("trait", "")) == "Weiser":
		cost = maxi(1, cost - 1)
	if materials < cost:
		return false
	materials -= cost
	_research_order = {"kind": kind, "due": quote.due}
	return true

func _restore_innovations(raw: Variant) -> bool:
	if (not raw is Dictionary or raw.size() != 2 or not raw.get("known") is Array
			or not raw.get("active") is Dictionary or raw.known.size() > Innovations.PROJECTS.size()):
		return false
	for kind in raw.known:
		if not kind is String or not Innovations.PROJECTS.has(kind) or _knows_technology(kind):
			return false
		var spec: Dictionary = Innovations.PROJECTS[kind]
		if (month < Innovations.earliest_start(kind) + int(spec.months)
				or not spec.requires.all(func(id): return _knows_technology(id))):
			return false
		_known_innovations.append(kind)
	var order: Dictionary = raw.active
	if order.is_empty():
		return true
	if order.size() != 2 or not order.get("kind") is String or not Innovations.PROJECTS.has(order.kind) or _knows_technology(order.kind):
		return false
	var spec: Dictionary = Innovations.PROJECTS[order.kind]
	if (not _whole_number(order.get("due"), month + 1, mini(month + int(spec.months), Calendar.LAST_MONTH + 1))
			or int(order.due) - int(spec.months) < Innovations.earliest_start(order.kind)
			or not spec.requires.all(func(id): return _knows_technology(id))):
		return false
	_research_order = {"kind": order.kind, "due": int(order.due)}
	return true

func battle_origins(target_id: String, defending: bool, live_defense := false) -> Array[String]:
	var result: Array[String] = []
	if live_defense:
		if defending and not _demand.is_empty() and target_id == _demand.target \
				and _valid_demand_border(_demand.house, _demand.origin, _demand.target):
			result.append(_demand.origin)
		return result
	var target: Dictionary = fields.get(target_id, {})
	if target.is_empty() or (target.owner == player) != defending:
		return result
	if not defending and pact_until(target.owner) > month:
		return result
	for reference in target.neighbors:
		if (fields[reference].owner == player) != defending:
			result.append(str(reference))
	return result

func battle_preview(target_id: String, defending: bool, preferred_origin := "", live_defense := false) -> Dictionary:
	var origins := battle_origins(target_id, defending, live_defense)
	if origins.is_empty() or active_battle != null:
		return {"ok": false, "reason": "Für dieses Feld gibt es gerade keinen passenden Aufmarsch."}
	var origin_id := origins[0] if preferred_origin.is_empty() else preferred_origin
	if not origins.has(origin_id):
		return {"ok": false, "reason": "Das Ausgangsfeld grenzt nicht an das Gefechtsfeld."}
	var heights := _heights_for(target_id)
	var origin_heights := _heights_for(origin_id)
	var tiles := Battle.GRID.x * Battle.GRID.y
	if heights.size() != tiles or origin_heights.size() != tiles:
		return {"ok": false, "reason": "Für Anmarsch oder Zielfeld fehlt das Höhenraster."}
	var target: Dictionary = fields[target_id]
	var origin: Dictionary = fields[origin_id]
	var enemy_owner: String = origin.owner if defending else target.owner
	var enemy_field := origin if defending else target
	var enemy_recruits := clampi(roundi(int(enemy_field.levy) * 0.55), 4, 11)
	if not enemy_owner.is_empty():
		enemy_recruits = int(muster(enemy_owner).levy)
	if live_defense:
		enemy_recruits = mini(enemy_recruits, int(_demand.strength))
	if enemy_recruits < 1:
		return {"ok": false, "reason": "Für das gegnerische Aufgebot stehen derzeit keine Rekruten bereit."}
	var guard := 0
	if defending and _court_effects.get("guard", {}).get("target") == target_id:
		guard = Council.GUARDS
	var report := muster()
	var local_field := target_id if defending else origin_id
	var supplies := road_supply(local_field)
	var incident := event_supply(local_field)
	var local_levy := _levy_before_losses(report, supplies + incident)
	var veteran_bonus := mini(_veterans, 6)
	var budget := maxi(0, local_levy + guard + veteran_bonus - int(report.lost))
	budget = roundi(float(budget) * (float(_morale) / 100.0))
	if budget < 1:
		budget = 1
	guard = budget - maxi(0, local_levy - int(report.lost))
	if budget < 1:
		return {"ok": false, "reason": "Für die Aushebung fehlen Rekruten oder Versorgung."}
	return {"ok": true, "target": target_id, "origin": origin_id, "defending": defending,
		"player_side": 1 if defending else 0, "enemy_owner": enemy_owner, "live_defense": live_defense,
		"enemy": enemy_recruits, "budget": budget, "council_guard": guard, "road_supply": supplies, "event_supply": incident, "unlocked": unlocked.duplicate(),
		"heights": heights, "origin_heights": origin_heights, "entry": _field_center(origin) - _field_center(target),
		"attacker_building": origin.building, "defender_building": target.building}

func launch_battle(target_id: String, defending: bool, origin_id: String, roster: Dictionary, live_defense := false) -> Battle:
	var plan := battle_preview(target_id, defending, origin_id, live_defense)
	if not bool(plan.ok):
		return null
	var simulation := Battle.new()
	if not simulation.setup(plan, roster):
		return null
	active_battle = simulation
	_battle_context = plan
	return simulation

func apply_battle(simulation: Battle) -> bool:
	if simulation == null or simulation != active_battle or not simulation.finished:
		return false
	var live_defense := bool(_battle_context.live_defense)
	var player_won := simulation.winner == simulation.player_side
	var outcome := "gewonnen" if player_won else "verloren"
	if player_won:
		_veterans += maxi(0, int(_battle_context.get("budget", 0)) - simulation.casualties(simulation.player_side))
		_morale = mini(100, _morale + 5)
	else:
		_morale = maxi(10, _morale - 10)
	if live_defense or not bool(_battle_context.defending):
		_record_losses(player, simulation.casualties(simulation.player_side))
		var enemy: String = _battle_context.enemy_owner
		if not enemy.is_empty():
			_record_losses(enemy, simulation.casualties(1 - simulation.player_side))
		if simulation.winner == 0:
			_transfer_field(_battle_context.target, enemy if live_defense else player)
		if live_defense or (not _demand.is_empty() and (not _valid_demand_border(_demand.house, _demand.origin, _demand.target) \
				or int(muster(_demand.house).levy) < 1)):
			_close_demand()
	_battle_replay = {"month": month, "target": str(_battle_context.get("target", "")),
		"origin": str(_battle_context.get("origin", "")), "defending": bool(_battle_context.get("defending", false)),
		"enemy_owner": str(_battle_context.get("enemy_owner", "")), "winner": int(simulation.winner),
		"player_side": int(simulation.player_side), "casualties_player": int(simulation.casualties(simulation.player_side)),
		"casualties_enemy": int(simulation.casualties(1 - simulation.player_side)), "budget": int(_battle_context.get("budget", 0))}
	active_battle = null
	_battle_context = {}
	_prune_court()
	_prune_road_works()
	_prune_events()
	log_event("Gefecht %s." % outcome)
	return true

func _record_losses(house_id: String, lost: int) -> void:
	if lost > 0:
		_losses[house_id] = int(_losses.get(house_id, 0)) + lost

static func _heights_for(id: String) -> Array:
	if _relief.is_empty() and FileAccess.file_exists(RELIEF_PATH):
		var candidate = JSON.parse_string(FileAccess.get_file_as_string(RELIEF_PATH))
		if candidate is Dictionary and candidate.get("schema", 0) == 1 and \
				candidate.get("board_sha256", "") == _board_fingerprint:
			_relief = candidate.get("fields", {})
	return _relief.get(id, []).duplicate()

static func _field_center(field: Dictionary) -> Vector2:
	var bounds := Rect2(field.parts[0].outer[0], Vector2.ZERO)
	for part in field.parts:
		for point in part.outer:
			bounds = bounds.expand(point)
	return bounds.get_center()

static func _polygon(points: Array) -> PackedVector2Array:
	var ring := PackedVector2Array()
	for point in points:
		ring.append(Vector2(float(point[0]), float(point[1])))
	return ring

func _process_scouts() -> void:
	for target in _scouts.keys().duplicate():
		if int(_scouts[target]) <= month:
			_seen[target] = true
			_scouts.erase(target)
			log_event("Kundschafter melden: %s." % target)

func _process_diplomacy() -> void:
	# recurring tributes
	for from_id in _tributes.keys().duplicate():
		var t: Dictionary = _tributes[from_id]
		if int(t.until) < month:
			_tributes.erase(from_id)
			continue
		var amount := int(t.amount)
		var to_id: String = str(t.to)
		if from_id == "player":
			if materials >= amount:
				materials -= amount
				if to_id != "player" and _rivals.has(to_id):
					_rivals[to_id].materials = mini(Rivals.STOCK_LIMIT, int(_rivals[to_id].materials) + amount)
		else:
			if _rivals.has(from_id) and int(_rivals[from_id].materials) >= amount:
				_rivals[from_id].materials -= amount
				if to_id == "player":
					materials += amount
				elif _rivals.has(to_id):
					_rivals[to_id].materials = mini(Rivals.STOCK_LIMIT, int(_rivals[to_id].materials) + amount)
	# hostage expiry
	for held in _hostages.keys().duplicate():
		if int(_hostages[held].until) < month:
			_hostages.erase(held)
	# alliance expiry
	for ally in _alliances.keys().duplicate():
		if int(_alliances[ally].until) < month:
			_alliances.erase(ally)

func battle_replay() -> Dictionary:
	return _battle_replay.duplicate(true)

func replay() -> Dictionary:
	return battle_replay()

func last_battle_replay() -> Dictionary:
	return battle_replay()

func save_battle_replay(path: String = "user://battle_replay.json") -> bool:
	return save_replay(path)

func save_replay(path: String = "user://battle_replay.json") -> bool:
	if _battle_replay.is_empty():
		return false
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(_battle_replay))
	file.close()
	return true

func export_replay(path: String = "user://battle_replay.json") -> bool:
	return save_replay(path)

func load_battle_replay(path: String = "user://battle_replay.json") -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var text := FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(text)
	if not parsed is Dictionary:
		return {}
	_battle_replay = parsed.duplicate(true)
	return _battle_replay.duplicate(true)

func campaign_summary_image() -> Image:
	var img := Image.create(640, 360, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.12, 0.14, 0.18, 1.0))
	var summary := campaign_summary()
	# draw a simple bar for materials/levy
	var mat := int(summary.get("materials", 0))
	var lev := int(summary.get("levy", 0))
	for x in range(10, 10 + mini(mat, 300)):
		for y in range(300, 320):
			img.set_pixel(x, y, Color(0.85, 0.7, 0.3, 1.0))
	for x in range(10, 10 + mini(lev, 300)):
		for y in range(330, 350):
			img.set_pixel(x, y, Color(0.3, 0.7, 0.85, 1.0))
	return img

func export_campaign_summary_image(path: String = "user://campaign_summary.png") -> bool:
	return export_summary_image(path)

func export_summary_image(path: String = "user://campaign_summary.png") -> bool:
	var img := campaign_summary_image()
	var err := img.save_png(path)
	return err == OK

func save_campaign_summary_image(path: String = "user://campaign_summary.png") -> bool:
	return export_summary_image(path)

func save_summary_image(path: String = "user://campaign_summary.png") -> bool:
	return export_summary_image(path)

func share_summary_image(path: String = "user://campaign_summary.png") -> bool:
	return export_summary_image(path)

func export_campaign_image(path: String = "user://campaign_summary.png") -> bool:
	return export_summary_image(path)

func rival_personality(id: String) -> String:
	if not _rivals.has(id):
		return "balanced"
	return str(_rivals[id].get("personality", "balanced"))

func rival_goal(id: String) -> String:
	return Rivals.goal_for(rival_personality(id))

# --- Diplomacy: marriages ---
func marriage_preview(house_id: String) -> Dictionary:
	var reason := ""
	if house_id.is_empty() or not _rivals.has(house_id):
		reason = "Unbekanntes Haus."
	elif not _marriages.is_empty():
		reason = "Es besteht bereits eine Ehe."
	elif active_battle != null or is_defeated() or campaign_complete():
		reason = "In dieser Lage ist keine Heirat möglich."
	elif materials < Diplomacy.MARRIAGE_COST:
		reason = "Es fehlen Werkstoffe."
	return {"ok": reason.is_empty(), "reason": reason, "cost": Diplomacy.MARRIAGE_COST, "house": house_id}

func marry(house_id: String) -> bool:
	return form_marriage(house_id)

func form_marriage(house_id: String) -> bool:
	var offer := marriage_preview(house_id)
	if not bool(offer.get("ok", false)):
		return false
	materials -= int(offer.cost)
	_marriages[house_id] = {"since": month}
	_rivals[house_id].pact_until = maxi(int(_rivals[house_id].pact_until), month + Rivals.TREATY_MONTHS)
	_morale = mini(100, _morale + Diplomacy.MARRIAGE_BONUS_MORALE)
	log_event("Heirat mit %s." % site_by_id(house_id).name)
	return true

func is_married() -> bool:
	return not _marriages.is_empty()

func is_married_to(house_id: String) -> bool:
	return _marriages.has(house_id)

func marriage_partner() -> String:
	if _marriages.is_empty():
		return ""
	return str(_marriages.keys()[0])

func marriage() -> bool:
	return is_married()

# --- Diplomacy: hostages ---
func hostage_preview(house_id: String) -> Dictionary:
	var reason := ""
	if house_id.is_empty() or not _rivals.has(house_id):
		reason = "Unbekanntes Haus."
	elif active_battle != null or is_defeated() or campaign_complete():
		reason = "In dieser Lage ist keine Geisel möglich."
	return {"ok": reason.is_empty(), "reason": reason, "house": house_id}

func take_hostage(house_id: String) -> bool:
	var offer := hostage_preview(house_id)
	if not bool(offer.get("ok", false)):
		return false
	_hostages[house_id] = {"holder": "player", "until": month + Diplomacy.HOSTAGE_MONTHS}
	_rivals[house_id].pact_until = maxi(int(_rivals[house_id].pact_until), month + Rivals.PACT_MONTHS)
	log_event("Geisel aus %s genommen." % site_by_id(house_id).name)
	return true

func send_hostage(house_id: String) -> bool:
	var offer := hostage_preview(house_id)
	if not bool(offer.get("ok", false)):
		return false
	_hostages["player"] = {"holder": house_id, "until": month + Diplomacy.HOSTAGE_MONTHS}
	if _rivals.has(house_id):
		_rivals[house_id].pact_until = maxi(int(_rivals[house_id].pact_until), month + Rivals.PACT_MONTHS)
	log_event("Geisel an %s gesendet." % site_by_id(house_id).name)
	return true

func hold_hostage(house_id: String) -> bool:
	return take_hostage(house_id)

func release_hostage(house_id: String) -> bool:
	if _hostages.has(house_id):
		_hostages.erase(house_id)
		return true
	# release where player is held
	if _hostages.has("player") and str(_hostages["player"].holder) == house_id:
		_hostages.erase("player")
		return true
	return false

func has_hostage(house_id: String) -> bool:
	if _hostages.has(house_id):
		return true
	for held in _hostages:
		if str(_hostages[held].holder) == house_id:
			return true
	return false

func hostage(house_id: String) -> bool:
	return has_hostage(house_id)

# --- Diplomacy: tributes ---
func tribute_preview(from_house: String, to_house: String, amount: int, months: int = Diplomacy.TRIBUTE_MONTHS) -> Dictionary:
	var reason := ""
	if amount < Diplomacy.TRIBUTE_MIN:
		reason = "Zu geringer Tribut."
	elif months < 1:
		reason = "Ungültige Dauer."
	elif from_house != "player" and not _rivals.has(from_house):
		reason = "Unbekanntes Haus."
	elif to_house != "player" and not _rivals.has(to_house):
		reason = "Unbekanntes Haus."
	elif from_house == to_house:
		reason = "Gleiches Haus."
	elif active_battle != null or is_defeated() or campaign_complete():
		reason = "In dieser Lage ist kein Tribut möglich."
	return {"ok": reason.is_empty(), "reason": reason, "from": from_house, "to": to_house, "amount": amount, "months": months}

func pay_tribute(house_id: String, amount: int) -> bool:
	# player pays rival
	if not _rivals.has(house_id) or amount < Diplomacy.TRIBUTE_MIN or materials < amount:
		return false
	if active_battle != null or is_defeated() or campaign_complete():
		return false
	materials -= amount
	_rivals[house_id].materials = mini(Rivals.STOCK_LIMIT, int(_rivals[house_id].materials) + amount)
	_tributes["player"] = {"to": house_id, "amount": amount, "until": month}
	log_event("Tribut an %s gezahlt." % site_by_id(house_id).name)
	return true

func demand_tribute(house_id: String, amount: int) -> bool:
	# rival pays player
	if not _rivals.has(house_id) or amount < Diplomacy.TRIBUTE_MIN:
		return false
	if active_battle != null or is_defeated() or campaign_complete():
		return false
	if int(_rivals[house_id].materials) < amount:
		return false
	_rivals[house_id].materials -= amount
	materials += amount
	_tributes[house_id] = {"to": "player", "amount": amount, "until": month}
	log_event("Tribut von %s erhalten." % site_by_id(house_id).name)
	return true

func form_tribute(from_house: String, to_house: String, amount: int, months: int = Diplomacy.TRIBUTE_MONTHS) -> bool:
	var offer := tribute_preview(from_house, to_house, amount, months)
	if not bool(offer.get("ok", false)):
		return false
	_tributes[from_house] = {"to": to_house, "amount": amount, "until": month + months}
	log_event("Tribut vereinbart.")
	return true

func tribute(house_id: String, amount: int) -> bool:
	return demand_tribute(house_id, amount)

func tribute_until(house_id: String) -> int:
	if _tributes.has(house_id):
		return int(_tributes[house_id].until)
	return 0

# --- Diplomacy: alliances with terms ---
func alliance_preview(house_id: String, months: int = Diplomacy.ALLIANCE_MONTHS, terms: Dictionary = {}) -> Dictionary:
	var reason := ""
	if house_id.is_empty() or not _rivals.has(house_id):
		reason = "Unbekanntes Haus."
	elif months < 1:
		reason = "Ungültige Dauer."
	elif not Diplomacy.valid_terms(terms):
		reason = "Ungültige Bedingungen."
	elif active_battle != null or is_defeated() or campaign_complete():
		reason = "In dieser Lage ist kein Bündnis möglich."
	elif materials < Diplomacy.ALLIANCE_COST:
		reason = "Es fehlen Werkstoffe."
	return {"ok": reason.is_empty(), "reason": reason, "house": house_id, "months": months, "cost": Diplomacy.ALLIANCE_COST, "terms": terms.duplicate()}

func form_alliance(house_id: String, months: int = Diplomacy.ALLIANCE_MONTHS, terms: Dictionary = {}) -> bool:
	var offer := alliance_preview(house_id, months, terms)
	if not bool(offer.get("ok", false)):
		return false
	materials -= int(offer.cost)
	_alliances[house_id] = {"until": month + months, "terms": terms.duplicate()}
	if _rivals.has(house_id):
		_rivals[house_id].pact_until = maxi(int(_rivals[house_id].pact_until), month + months)
	log_event("Bündnis mit %s." % site_by_id(house_id).name)
	return true

func ally(house_id: String, months: int = Diplomacy.ALLIANCE_MONTHS, terms: Dictionary = {}) -> bool:
	return form_alliance(house_id, months, terms)

func break_alliance(house_id: String) -> bool:
	if not _alliances.has(house_id):
		return false
	_alliances.erase(house_id)
	log_event("Bündnis mit %s beendet." % site_by_id(house_id).name)
	return true

func is_allied(house_id: String) -> bool:
	if not _alliances.has(house_id):
		return false
	return int(_alliances[house_id].until) > month

func alliance_until(house_id: String) -> int:
	if not _alliances.has(house_id):
		return 0
	return int(_alliances[house_id].until)

func alliance_terms(house_id: String) -> Dictionary:
	if not _alliances.has(house_id):
		return {}
	return _alliances[house_id].terms.duplicate()

# --- Diplomacy: queries ---
func diplomacy_state() -> Dictionary:
	return {"marriages": _marriages.duplicate(true), "hostages": _hostages.duplicate(true),
		"tributes": _tributes.duplicate(true), "alliances": _alliances.duplicate(true)}

func diplomacy() -> Dictionary:
	return diplomacy_state()

func marriages() -> Dictionary:
	return _marriages.duplicate(true)

func hostages() -> Dictionary:
	return _hostages.duplicate(true)

func tributes() -> Dictionary:
	return _tributes.duplicate(true)

func alliances() -> Dictionary:
	return _alliances.duplicate(true)

func alliance(house_id: String, months: int = Diplomacy.ALLIANCE_MONTHS, terms: Dictionary = {}) -> bool:
	return form_alliance(house_id, months, terms)

# --- Fog of war / scouts ---
const SCOUT_COST := 2
const SCOUT_MONTHS := 1

func is_seen(id: String) -> bool:
	if not fields.has(id):
		return false
	if fields[id].owner == player:
		return true
	return _seen.has(id)

func reveal_field(id: String) -> bool:
	if not fields.has(id):
		return false
	_seen[id] = true
	return true

func scout_preview(target: String) -> Dictionary:
	var reason := ""
	if not fields.has(target):
		reason = "Unbekanntes Feld."
	elif is_seen(target):
		reason = "Bereits erkundet."
	elif active_battle != null or is_defeated() or campaign_complete():
		reason = "In dieser Lage ist keine Kundschaft möglich."
	elif materials < SCOUT_COST:
		reason = "Es fehlen Werkstoffe."
	return {"ok": reason.is_empty(), "reason": reason, "target": target, "cost": SCOUT_COST, "months": SCOUT_MONTHS}

func scout(target: String) -> bool:
	return send_scout(target)

func send_scout(target: String) -> bool:
	var offer := scout_preview(target)
	if not bool(offer.get("ok", false)):
		return false
	materials -= int(offer.cost)
	_seen[target] = true
	log_event("Kundschafter entsandt nach %s." % target)
	return true

func dispatch_scout(target: String) -> bool:
	var offer := scout_preview(target)
	if not bool(offer.get("ok", false)):
		return false
	materials -= int(offer.cost)
	_scouts[target] = month + SCOUT_MONTHS
	return true

func scout_field(target: String) -> bool:
	return send_scout(target)

func enemy_strength(id: String) -> int:
	if not fields.has(id):
		return -1
	var owner: String = str(fields[id].owner)
	if owner.is_empty() or owner == player:
		return -1
	if not is_seen(id):
		return -1
	return int(muster(owner).levy)

func field_strength(id: String) -> int:
	return enemy_strength(id)

func fog_state() -> Dictionary:
	return {"seen": _seen.duplicate(), "scouts": _scouts.duplicate()}
