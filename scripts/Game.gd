extends RefCounted
## Spiellogik der Bronzezeit: Zeit, Wirtschaft, Krieg, Familie, Intrigen, Speicherstand.
## Reine Datenlogik ohne UI – Main.gd liest und schreibt nur über diese API.

const HouseDesign = preload("res://scripts/HouseDesign.gd")
const START_YEAR := -2000
const GOAL_PROVINCES := 15
const BUILDING_KEYS := ["market", "barracks", "walls"]
const FLEET_COST := 60
const BLOCKADE_MONTHS := 6
const LEGACY_MAX_LEVEL := 3
const LEGACY_ORDER := ["war", "crown", "guile"]
const LEGACY_START_RENOWN := 80
const LEGACY_TRACKS := {
	"war": {"name": "Kriegsvermächtnis", "costs": [80, 160, 240],
		"effect": "+10 % Armeestärke und Angriffskraft je Stufe"},
	"crown": {"name": "Kronvermächtnis", "costs": [80, 160, 240],
		"effect": "+2 Gold jährlich je Stufe; Freischaltung schenkt 2 Legitimität"},
	"guile": {"name": "Ränkevermächtnis", "costs": [80, 160, 240],
		"effect": "+3 Prozentpunkte Intrigenchance je Stufe"},
}
const COUNCIL_ROLES := ["marshal", "chancellor", "steward", "spymaster"]
const COUNCIL_OFFICES := {
	"marshal": {"name": "Marschall", "stat": "martial", "effect": "Marschallstraining: +Truppen im Hauptbesitz pro Jahr"},
	"chancellor": {"name": "Kanzler", "stat": "diplomacy", "effect": "Kanzler: baut jedes Jahr Meinung bei allen Vasallen auf"},
	"steward": {"name": "Kämmerer", "stat": "stewardship", "effect": "Kämmerer: erzeugt jedes Jahr zusätzliche Steuern"},
	"spymaster": {"name": "Spionmeister", "stat": "intrigue", "effect": "Spionmeister: erhöht die Chance von Intrigen"},
}
const COUNCIL_RESOLUTIONS := {
	"war_levy": {"name": "Kriegsaufgebot", "role": "marshal", "cost_gold": 40, "cost_prestige": 5,
		"effect": "+80 Aufgebot in der Hauptstadt, +2 Legitimität, −3 Meinung je Vasall"},
	"land_frieden": {"name": "Landfrieden", "role": "chancellor", "cost_gold": 60, "cost_prestige": 0,
		"effect": "+6 Meinung je Vasall, +2 Legitimität"},
	"crown_tax": {"name": "Kronsteuer", "role": "steward", "cost_gold": 0, "cost_prestige": 10,
		"effect": "+80 Gold, −4 Meinung je Vasall"},
	"shadow_network": {"name": "Schattennetz", "role": "spymaster", "cost_gold": 50, "cost_prestige": 0,
		"effect": "+2 Prozentpunkte Intrigenchance (max. +10), −1 Meinung je Vasall"},
}
const VASSAL_COUNT := 3
const VASSAL_MAX_LEVEL := 2
const VASSAL_CONTRACTS := [
	{"id": "0", "name": "Schutzvertrag", "tax": 2, "levy": 0},
	{"id": "1", "name": "Lehnsvertrag", "tax": 5, "levy": 30},
	{"id": "2", "name": "Kriegsvertrag", "tax": 8, "levy": 60},
]
const RELIC_ORDER := ["crown", "blade", "seal"]
const RELIC_DEFS := {
	"crown": {"name": "Krone der Ahnen", "cost_gold": 100, "cost_prestige": 10,
		"effect": "+10 Legitimität und +15 Hofpracht"},
	"blade": {"name": "Klinge des ersten Königs", "cost_gold": 120, "cost_prestige": 8,
		"effect": "+80 Aufgebot in der Hauptstadt und +15 Hofpracht"},
	"seal": {"name": "Siegel des Schattenrats", "cost_gold": 90, "cost_prestige": 12,
		"effect": "+2 Prozentpunkte Intrigenchance und +15 Hofpracht"},
}
const RELIC_EDGES := {"crown": "R1", "blade": "R2", "seal": "R3"}
const COURT_MAX_HALL := 3
const COURT_HALL_COSTS := [80, 140, 220]
const COURT_HALL_PRESTIGE := [5, 10, 15]
const COURT_BASE_GRANDEUR := 20
const COURT_GRANDEUR_RELIC := 15
const COURT_GRANDEUR_HALL := 15
const COURT_AMENITY_ORDER := ["table", "chambers", "retinue"]
const COURT_AMENITY_MAX := 3
const COURT_AMENITY_GRANDEUR := 5
const COURT_AMENITY_COSTS := [50, 90, 140]
const COURT_AMENITY_UPKEEP := 8
const COURT_EXPECTATION_BASE := 5
const COURT_EXPECTATION_PROVINCE := 2
const COURT_EXPECTATION_LEGITIMACY_DIV := 5
const COURT_AMENITY_DEFS := {
	"table": {"name": "Tafel", "effect": "Jede Stufe: +2 Vasallenmeinung"},
	"chambers": {"name": "Gemächer", "effect": "Jede Stufe: +1 Diplomatie"},
	"retinue": {"name": "Gefolge", "effect": "Jede Stufe: +40 Aufgebot in der Hauptstadt"},
}
const FAITH_ORDER := ["sun", "moon", "earth"]
const FAITH_TOKEN_ORDER := [
	"heresy_low", "heresy_mid", "heresy_high",
	"reform_0", "reform_1", "reform_2", "reform_3",
	"holy_war_0", "holy_war_1", "holy_war_2", "holy_war_3", "holy_war_4",
	"holy_war_5", "holy_war_6", "holy_war_7", "holy_war_8", "holy_war_9",
]
const FAITH_DEFS := {
	"sun": {"name": "Sonnenbund", "doctrine": "Herrschaft", "church_bonus": 6,
		"effect": "Jährlich +1 Legitimität. Die Sonne stärkt den Thron."},
	"moon": {"name": "Mondorakel", "doctrine": "Intrige", "church_bonus": 3,
		"effect": "Jährlich +1 Intrigenpunkt (max. 10). Der Mond öffnet Schattenwege."},
	"earth": {"name": "Erdbund", "doctrine": "Herrschaft", "church_bonus": 0,
		"effect": "Jährlich +1 Prestige. Der Bund der Erde nährt den Ruhm."},
}
const FAITH_START_PIETY := 20
const FAITH_MAX_PIETY := 100
const FAITH_MAX_SITES := 3
const FAITH_SITE_COST_GOLD := 60
const FAITH_SITE_COST_PIETY := 15
const FAITH_SITE_PRESTIGE := 6
const FAITH_PILGRIMAGE_COST := 30
const FAITH_PILGRIMAGE_PIETY := 12
const FAITH_CONVERT_COST_GOLD := 80
const FAITH_CONVERT_COST_PRESTIGE := 15
const FAITH_CONVERT_OPINION := -6
const FAITH_CHURCH_BASE := 5
const FAITH_CHURCH_SITE := 10
const FAITH_CHURCH_RELIC := 5
const FAITH_CHURCH_PIETY_DIV := 4
const FAITH_MAX_HERESY := 100
const FAITH_MAX_REFORM := 3
const FAITH_HERESY_LOW_POWER := 40
const FAITH_HERESY_HIGH_POWER := 70
const FAITH_HERESY_GROWTH := 4
const FAITH_HERESY_DECAY := 3
const FAITH_HERESY_LEGITIMACY_LOW := 35
const FAITH_HERESY_LEGITIMACY_GROWTH := 2
const FAITH_HERESY_OPINION_DIV := 30
const FAITH_HERESY_WAR_THRESHOLD := 50
const FAITH_REFORM_COST_GOLD := [100, 150, 200]
const FAITH_REFORM_COST_PIETY := [25, 30, 35]
const FAITH_REFORM_COST_PRESTIGE := [10, 15, 20]
const FAITH_REFORM_OPINION := -4
const FAITH_REFORM_HERESY := -10
const FAITH_REFORM_POWER := 4
const FAITH_REFORM_HERESY_DRIFT := 2
const FAITH_SUPPRESS_COST_GOLD := 50
const FAITH_SUPPRESS_COST_PRESTIGE := 10
const FAITH_SUPPRESS_HERESY := -25
const FAITH_HOLY_WAR_COST_GOLD := 60
const FAITH_HOLY_WAR_COST_PIETY := 20
const FAITH_HOLY_WAR_COST_PRESTIGE := 10
const FAITH_HOLY_WAR_OPINION := -3
const FAITH_HOLY_WAR_MONTHS := 24
const FAITH_HOLY_WAR_PRESTIGE := 10
const FAITH_HOLY_WAR_LEGITIMACY := 5
const SaveGameScript = preload("res://scripts/SaveGame.gd")
const CalendarScript = preload("res://scripts/CampaignCalendar.gd")
const MONTHS := CalendarScript.MONTH_NAMES
const InfrastructureScript = preload("res://scripts/Infrastructure.gd")
const ProvinceEconomyScript = preload("res://scripts/ProvinceEconomy.gd")
const SupplyNetworkScript = preload("res://scripts/SupplyNetwork.gd")
const EventDirectorScript = preload("res://scripts/EventDirector.gd")
const RegionalEventsScript = preload("res://scripts/RegionalEvents.gd")
const NavalTransportScript = preload("res://scripts/NavalTransport.gd")
const NavalCampaignScript = preload("res://scripts/NavalCampaign.gd")
const SiegeRulesScript = preload("res://scripts/SiegeRules.gd")
const FieldBattleRulesScript = preload("res://scripts/FieldBattleRules.gd")
const ArmyRecoveryScript = preload("res://scripts/ArmyRecovery.gd")
const CampaignLimitsScript = preload("res://scripts/CampaignLimits.gd")
const ProductionScript = preload("res://scripts/RegionalProduction.gd")
const MaterialTransportScript = preload("res://scripts/MaterialTransport.gd")
const DepotSupplyScript = preload("res://scripts/DepotSupply.gd")
const EconomyPlannerScript = preload("res://scripts/EconomyPlanner.gd")
const MaterialTradeScript = preload("res://scripts/MaterialTrade.gd")
const ReignUndertakingsScript = preload("res://scripts/ReignUndertakings.gd")
const CivicProvisionScript = preload("res://scripts/CivicProvision.gd")
const CivicFreightScript = preload("res://scripts/CivicFreight.gd")
const CivicProvisionReportScript = preload("res://scripts/CivicProvisionReport.gd")
const CIVIC_PROVISION_RULES := {
	"version":1,"phase":"after-research-before-material-trade",
	"npc_policy":"blocked-low-reserve-scarce;high-tax-or-low-satisfaction-generous;otherwise-normal",
	"npc_recovery_tax_threshold":40,"npc_recovery_tax":1,"no_human_automation":true,
	"food_stock_initialization":"three-weighted-normal-months",
	"income":"weighted-regional-base-summed-before-rounding",
	"military_rations":false,"food_transport":CivicFreightScript.RULES,
}
const MATERIAL_TRADE_RULES := {
	"algorithm_version":1,"source_reserve_weights":2,"protected_local_work_months":1,"own_demand_months":2,
	"scheduled_own_transport_precedes_sale":true,"phase":"after-yearly-before-local-production",
	"npc_budget":"gold-minus-max(economy-military-reserve,naval-reserve)",
	"npc_requires_current_project_gap":true,"automatic_parties":"NPC-only",
	"max_new_offers_per_npc_month":1,"offer_books_no_goods_or_money":true,
	"first_delivery":"month-after-acceptance","received_goods_work_in_same_month":true,
	"acceptance_requires_future_delivery_month":true,
	"trade_phase_once_per_month":true,"restore_current_month_already_settled":true,
	"shared_original_npc_target_need_budget":true,
	"failed_commands_leave_log_unchanged":true,
}
const PRODUCTION_RULES := {
	"algorithm_version":2,"project_kinds":["market","barracks","walls","develop","depot","irrigation_works"],
	"irrigation_works":InfrastructureScript.IRRIGATION_WORKS,
	"one_regional_project":true,"depot_gold_per_weight":50,"depot_requires":"logistics",
	"road_gold_per_edge_weight":30,"road_income_per_edge_weight":2,
	"reserve_weights":2,"demand_work_months":2,"imports_work_next_month":true,
	"new_roads_transport_next_month":true,"legacy_pending_roads":"prepaid-timer-reserves-local-work",
	"cancel_refund":false,"capture":"cancel-new-projects-keep-stocks",
	"depot_keeps_logistics_bonus":true,"construction_month_phase":"after-yearly-and-research",
	"blocked":"foreign-siege-or-combatworthy-foreign-army"
}
const ARMY_DOCTRINES := {
	"balanced":{"id":"balanced","name":"Ausgewogen","effect_text":"Keine Zu- oder Abschläge; gemischtes Aufgebot.","attack_multiplier":1.0,"defense_multiplier":1.0,"upkeep_multiplier":1.0,"siege_bonus":0,"levy_share":0.55,"archer_share":0.25,"siege_share":0.01},
	"infantry":{"id":"infantry","name":"Infanterie","effect_text":"+10 % Verteidigung, −5 % Angriff; normaler Unterhalt.","attack_multiplier":0.95,"defense_multiplier":1.10,"upkeep_multiplier":1.0,"siege_bonus":0,"levy_share":0.72,"archer_share":0.20,"siege_share":0.01},
	"cavalry":{"id":"cavalry","name":"Kavallerie","effect_text":"+10 % Angriff, +25 % Armeeunterhalt.","attack_multiplier":1.10,"defense_multiplier":1.0,"upkeep_multiplier":1.25,"siege_bonus":0,"levy_share":0.38,"archer_share":0.20,"siege_share":0.01},
	"siege":{"id":"siege","name":"Belagerung","effect_text":"+8 Belagerungsfortschritt, −10 % Angriff, −5 % Verteidigung, +10 % Unterhalt.","attack_multiplier":0.90,"defense_multiplier":0.95,"upkeep_multiplier":1.10,"siege_bonus":8,"levy_share":0.58,"archer_share":0.28,"siege_share":0.05},
}
const ResolverScript = preload("res://scripts/SystemicResolver.gd")

var data
var provinces: Array = []
var houses: Array = []
var adjacency: Dictionary = {}
var player: int = 0
var year: int = START_YEAR
var campaign_sandbox := false
var roads: Array = []
var project_serial := 0
var material_trades: Array = []
var trade_serial := 0
var _last_material_trade: Dictionary = {}
var _material_trade_settled_month := -1
var _last_production: Dictionary = {}
var _last_provisioning: Dictionary = {"month_index":-1,"regions":{}}
var _provisioning_settled_month := -1
var _last_economy_month: Dictionary = {}
var _last_economy_orders: Dictionary = {}
var month: int = 1
var speed: int = 0
var log_lines: Array = []
var pending_event = null
var event_timer: int = 9
var game_over: bool = false
var opinion: Array = []
var cooldowns: Dictionary = {}
var captive: Dictionary = {}
var scandal: int = 0
var victory: bool = false
var custom_start: bool = false
var extra_state: Dictionary = {}
var resolver = ResolverScript.new()
var disabled_edges: Dictionary = {}
var effect_log: Array = []
## Monatliche Momentaufnahmen für die Chronik-Graphen (max. 240 Punkte).
var history: Array = []
## Verlauf je Haus (Index = Haus) für den Vergleich in der Chronik.
var house_history: Array = []

## Im Einzelspielermodus bleiben die bisherigen persönlichen Felder unverändert.
## Eine LAN-Partie hält zusätzlich einen Kontext je Haus; player wählt nur die
## aktuelle synchrone Perspektive. Nur der Host darf die gemeinsame Welt takten.
var human_houses: Array = []
var _player_contexts: Dictionary = {}
var _event_instance: int = 0
var _lan_projection := false
## Testhook: >= 0 erzwingt den Schlachtwurf; im normalen Spiel bleibt der Wert -1.
var attack_roll_override: float = -1.0

func _init(data_script, player_index: int = 0, custom: Dictionary = {}) -> void:
	data = data_script
	houses = data.houses().duplicate(true)
	provinces = data.provinces().duplicate(true)
	adjacency = data.adjacency()
	year = START_YEAR
	month = 1
	opinion.resize(houses.size())
	opinion.fill(0)
	for p in provinces:
		_normalize_province(p)
	for i in houses.size():
		_normalize_house(i)
	if custom.is_empty():
		player = clampi(player_index, 0, houses.size() - 1)
		note("%d v. Chr.: %s übernimmt die Herrschaft über %s." % [
			-year, house()["ruler"]["name"], house()["name"]
		])
	else:
		_custom_start(custom)
	_record_history()

# --- Zugriff -------------------------------------------------------------

func province(id: String) -> Dictionary:
	for p in provinces:
		if p["id"] == id:
			return p
	return {}

func house() -> Dictionary:
	return houses[player]

func owned() -> Array:
	var out: Array = []
	for p in provinces:
		if int(p["owner"]) == player:
			out.append(p)
	return out

func configure_human_houses(ids: Array) -> bool:
	if not _valid_human_ids(ids, houses.size()):
		return false
	_store_player_context()
	human_houses = []
	for index in ids:
		human_houses.append(int(index))
	_lan_projection = false
	for i in houses.size():
		_ensure_player_context(i)
	if not human_houses.has(player):
		return select_player_context(int(human_houses[0]))
	return true

func is_human_house(index: int) -> bool:
	return index == player if human_houses.is_empty() else human_houses.has(index)

func select_player_context(index: int) -> bool:
	if index < 0 or index >= houses.size():
		return false
	if index == player:
		return true
	_store_player_context()
	_ensure_player_context(index)
	player = index
	_load_player_context(_player_contexts[str(index)])
	return true

func opinion_value(house_index: int, index: int) -> int:
	if index < 0 or index >= houses.size() or house_index < 0 or house_index >= houses.size():
		return 0
	if human_houses.is_empty() or house_index == player:
		return int(opinion[index]) if index < opinion.size() else 0
	_ensure_player_context(house_index)
	return int(_player_contexts[str(house_index)]["opinion"][index])

func set_opinion_value(house_index: int, index: int, value: int) -> void:
	if index < 0 or index >= houses.size() or house_index < 0 or house_index >= houses.size():
		return
	if human_houses.is_empty() or house_index == player:
		opinion[index] = value
		return
	_ensure_player_context(house_index)
	_player_contexts[str(house_index)]["opinion"][index] = value

func scandal_value(house_index: int) -> int:
	if house_index < 0 or house_index >= houses.size():
		return 0
	if human_houses.is_empty() or house_index == player:
		return scandal
	_ensure_player_context(house_index)
	return int(_player_contexts[str(house_index)]["scandal"])

func set_scandal_value(house_index: int, value: int) -> void:
	if house_index < 0 or house_index >= houses.size():
		return
	if human_houses.is_empty() or house_index == player:
		scandal = value
		return
	_ensure_player_context(house_index)
	_player_contexts[str(house_index)]["scandal"] = value

func pending_event_instance() -> int:
	return _event_instance

func has_pending_human_events() -> bool:
	if human_houses.is_empty():
		return pending_event != null
	_store_player_context()
	for index in human_houses:
		var context: Dictionary = _player_contexts[str(index)]
		if not bool(context["game_over"]) and str(context["pending"]) != "":
			return true
	return false

func all_human_houses_over() -> bool:
	if human_houses.is_empty():
		return game_over
	_store_player_context()
	for index in human_houses:
		if not bool(_player_contexts[str(index)]["game_over"]):
			return false
	return true

func _personal_state() -> Dictionary:
	return {
		"opinion": opinion.duplicate(), "cooldowns": cooldowns.duplicate(true),
		"captive": captive.duplicate(true), "scandal": scandal,
		"pending": _pending_token(),
		"event_timer": event_timer, "event_instance": _event_instance,
		"game_over": game_over, "victory": victory,
		"history": history.duplicate(true), "log": log_lines.duplicate(),
	}

func _store_player_context() -> void:
	_player_contexts[str(player)] = _personal_state()

func _ensure_player_context(index: int) -> void:
	if _player_contexts.has(str(index)):
		return
	var initial_opinion: Array = []
	initial_opinion.resize(houses.size())
	initial_opinion.fill(0)
	_player_contexts[str(index)] = {
		"opinion": initial_opinion, "cooldowns": {}, "captive": {}, "scandal": 0,
		"pending": "", "event_timer": 9, "event_instance": 0,
		"game_over": false, "victory": false, "log": [],
		"history": house_history[index].duplicate(true) if index < house_history.size() else [_house_point(index, _now())],
	}

func _load_player_context(context: Dictionary) -> void:
	opinion = context["opinion"].duplicate()
	cooldowns = context["cooldowns"].duplicate(true)
	captive = context["captive"].duplicate(true)
	scandal = int(context["scandal"])
	event_timer = int(context["event_timer"])
	_event_instance = int(context["event_instance"])
	game_over = bool(context["game_over"])
	victory = bool(context["victory"])
	history = context["history"].duplicate(true)
	log_lines = context["log"].duplicate()
	var restored_event := _event_from_token(str(context.pending))
	pending_event = null if restored_event.is_empty() else restored_event

func _pending_token() -> String:
	if pending_event==null:
		return ""
	var id := str(pending_event.id)
	return id+"@"+str(pending_event.region) if pending_event.has("region") else id

func _event_from_token(token: String) -> Dictionary:
	if token.is_empty() or token.length()>130:
		return {}
	if token.contains("@"):
		var fields := token.split("@",true,2)
		if fields.size()!=2 or not data.has_method("catalog_hash") or province(fields[1]).is_empty():
			return {}
		return RegionalEventsScript.for_region(fields[0],fields[1])
	for event in data.events():
		if str(event.id)==token:
			return event
	return {}

func _valid_human_ids(ids: Array, house_count: int) -> bool:
	if ids.size() < 2 or ids.size() > 4:
		return false
	var seen: Array = []
	for index in ids:
		if not _whole_number(index) or int(index) < 0 or int(index) >= house_count or seen.has(int(index)):
			return false
		seen.append(int(index))
	return true

func _whole_number(value) -> bool:
	return value is int or (value is float and is_finite(value) and value == floor(value))

func neighbours(id: String) -> Array:
	return adjacency.get(id, [])

func month_name(m: int) -> String:
	return MONTHS[clampi(m - 1, 0, 11)]

func date_text() -> String:
	var m: String = month_name(month)
	if year < 0:
		return "%s %d v. Chr." % [m, -year]
	return "%s %d n. Chr." % [m, year]

func note(msg: String) -> void:
	log_lines.append(msg)
	while log_lines.size() > 10:
		log_lines.pop_front()

## Persönliche Tickmeldungen erreichen auch inaktive Menschenperspektiven.
## Der gemeinsame Welt-/Spielerkontext wird dafür nicht umgeschaltet.
func _note_for_house(house_index: int, msg: String) -> void:
	if house_index < 0 or house_index >= houses.size() or not is_human_house(house_index):
		return
	if house_index == player:
		note(msg)
		return
	_ensure_player_context(house_index)
	var lines: Array = _player_contexts[str(house_index)]["log"]
	lines.append(msg)
	while lines.size() > 10:
		lines.pop_front()

func _note_for_houses(recipients: Array, msg: String) -> void:
	var delivered: Array = []
	for recipient in recipients:
		var house_index := int(recipient)
		if not delivered.has(house_index):
			delivered.append(house_index)
			_note_for_house(house_index, msg)

# --- Aufbau --------------------------------------------------------------

func _normalize_province(p: Dictionary) -> void:
	if not p.has("production"): p["production"] = {"materials_u":0,"rate_carry":0}
	if not p.has("provisioning"): p["provisioning"] = CivicProvisionScript.initial_state(p)
	if not p.has("regional_project"): p["regional_project"] = {}
	if not p.has("logistics_sites"): p["logistics_sites"] = {"depot":0}
	if not p.has("economic_focus"):
		p["economic_focus"] = "balanced"
	if not p.has("focus_changed_month"):
		p["focus_changed_month"] = -1
	if not p.has("buildings") or not (p["buildings"] is Dictionary):
		p["buildings"] = {}
	for key in BUILDING_KEYS:
		p["buildings"][key] = clampi(int(p["buildings"].get(key, 0)), 0, 3)
	p["defense"] = clampi(int(p.get("defense", 0)), 0, 100)
	p["siege"] = clampi(int(p.get("siege", 0)), 0, 100)
	p["siege_owner"] = int(p.get("siege_owner", -1))
	var terrain_key: String = str(p.get("terrain", data.terrain_for(str(p["id"]))))
	var terrain: Dictionary = data.terrain_info(terrain_key)
	p["terrain"] = terrain_key
	p["terrain_name"] = str(terrain["name"])
	p["terrain_color"] = terrain["color"]
	p["terrain_defense"] = int(terrain["defense"])
	p["terrain_supply"] = int(terrain["supply"])
	p["blockade"] = clampi(int(p.get("blockade", 0)), 0, 24)
	p["blockade_owner"] = int(p.get("blockade_owner", -1))
	if int(p["blockade"]) <= 0:
		p["blockade_owner"] = -1

func _make_courtier(i: int, n: int) -> Dictionary:
	var g: String = "f" if (i + n) % 2 == 0 else "m"
	var traits := ["Loyal", "Ehrgeizig", "Gelehrsam", "Kriegserprobt", "Fromm", "Gerissen"]
	return {
		"name": _random_name(), "age": randi_range(24, 58), "gender": g,
		"martial": randi_range(5, 18), "diplomacy": randi_range(5, 18),
		"stewardship": randi_range(5, 18), "intrigue": randi_range(4, 18),
		"loyalty": randi_range(42, 92), "portrait": _random_portrait(g),
		"trait": traits[(i + n) % traits.size()],
	}

func _make_courtiers(i: int) -> Array:
	var out: Array = []
	for n in 6:
		out.append(_make_courtier(i, n))
	return out

func _normalize_house(i: int) -> void:
	var h: Dictionary = houses[i]
	h["doctrine"] = str(h.get("doctrine", "balanced"))
	if not h.has("event_history"):
		h["event_history"] = []
	if not h.has("research"):
		h["research"] = InfrastructureScript.initial_research()
	h["gold"] = int(h.get("gold", 100))
	if not h.has("courtiers") or not (h["courtiers"] is Array) or (h["courtiers"] as Array).is_empty():
		h["courtiers"] = _make_courtiers(i)
	else:
		for c in h["courtiers"]:
			c["age"] = int(c.get("age", 35))
			c["martial"] = int(c.get("martial", 8))
			c["diplomacy"] = int(c.get("diplomacy", 8))
			c["stewardship"] = int(c.get("stewardship", 8))
			c["intrigue"] = int(c.get("intrigue", 8))
			c["loyalty"] = clampi(int(c.get("loyalty", 60)), 0, 100)
			c["portrait"] = int(c.get("portrait", i % 12))
	if not h.has("council") or not (h["council"] is Dictionary):
		h["council"] = {}
	for office in COUNCIL_ROLES:
		if not h["council"].has(office):
			h["council"][office] = COUNCIL_ROLES.find(office)
		h["council"][office] = clampi(int(h["council"].get(office, 0)), 0, h["courtiers"].size() - 1)
	if not h.has("council_effects") or not (h["council_effects"] is Dictionary):
		h["council_effects"] = {"intrigue": 0, "history": []}
	h["council_effects"]["intrigue"] = clampi(int(h["council_effects"].get("intrigue", 0)), 0, 10)
	if not (h["council_effects"].get("history", []) is Array):
		h["council_effects"]["history"] = []
	_normalize_vassals(h, i)
	_normalize_court(h)
	_normalize_faith(h, i)
	if not h.has("laws") or not (h["laws"] is Dictionary):
		h["laws"] = {"tax": 1, "levy": 1, "succession": "eldest"}
	h["laws"]["tax"] = clampi(int(h["laws"].get("tax", 1)), 0, 2)
	h["laws"]["levy"] = clampi(int(h["laws"].get("levy", 1)), 0, 2)
	if str(h["laws"].get("succession", "eldest")) not in ["eldest", "youngest"]:
		h["laws"]["succession"] = "eldest"
	h["prestige"] = int(h.get("prestige", 0))
	h["legitimacy"] = clampi(int(h.get("legitimacy", 50)), 0, 100)
	h["renown"] = maxi(0, int(h.get("renown", LEGACY_START_RENOWN)))
	var raw_legacies = h.get("legacies", {})
	var legacies: Dictionary = {}
	for track in LEGACY_ORDER:
		var level: int = int(raw_legacies.get(track, 0)) if raw_legacies is Dictionary else 0
		legacies[track] = clampi(level, 0, LEGACY_MAX_LEVEL)
	h["legacies"] = legacies
	if not h.has("factions") or not (h["factions"] is Array) or (h["factions"] as Array).is_empty():
		h["factions"] = [
			{"name": "Adel", "power": 20, "loyalty": 65},
			{"name": "Krieger", "power": 20, "loyalty": 60},
		]
	else:
		for faction in h["factions"]:
			faction["name"] = str(faction.get("name", "Faktion"))
			faction["power"] = clampi(int(faction.get("power", 20)), 0, 100)
			faction["loyalty"] = clampi(int(faction.get("loyalty", 60)), 0, 100)
	if not h.has("secrets") or not (h["secrets"] is Array):
		h["secrets"] = []
	if not h.has("claims") or not (h["claims"] is Array):
		h["claims"] = []
	if not h.has("armies") or not (h["armies"] is Array):
		h["armies"] = []
	_normalize_fleets(h)
	if not h.has("truces") or not (h["truces"] is Dictionary):
		h["truces"] = {}
	else:
		for key in h["truces"].keys():
			h["truces"][str(key)] = int(h["truces"][key])
	var crest_index := int(h.get("crest", i))
	if not h.has("crest_file") or str(h.get("crest_file", "")) == "":
		crest_index = posmod(crest_index, 9)
	h["crest"] = crest_index
	if not h.has("spouse") or not (h["spouse"] is Dictionary):
		h["spouse"] = {}
	if not h.has("children") or not (h["children"] is Array):
		h["children"] = []
	h["pregnant"] = int(h.get("pregnant", 0))
	h["lover_house"] = int(h.get("lover_house", -1))
	var r: Dictionary = h["ruler"]
	r["gender"] = str(r.get("gender", "m"))
	r["martial"] = int(r.get("martial", 8))
	r["diplomacy"] = int(r.get("diplomacy", 8))
	r["stewardship"] = int(r.get("stewardship", 8))
	r["intrigue"] = int(r.get("intrigue", 8))
	r["health"] = int(r.get("health", 80))
	r["age"] = int(r.get("age", 30))
	r["portrait"] = int(r.get("portrait", i % 12))
	if not r.has("traits") or not (r["traits"] is Array) or (r["traits"] as Array).is_empty():
		if int(r["martial"]) >= 12:
			r["traits"] = ["Kriegserprobt"]
		elif int(r["stewardship"]) >= 12:
			r["traits"] = ["Gelehrsam"]
		else:
			r["traits"] = ["Loyal"]
	else:
		var clean_traits: Array = []
		for trait_value in r["traits"]:
			var trait_text: String = str(trait_value)
			if trait_text != "" and not clean_traits.has(trait_text):
				clean_traits.append(trait_text)
		r["traits"] = clean_traits
	if not h["spouse"].is_empty():
		var s: Dictionary = h["spouse"]
		s["gender"] = str(s.get("gender", "f"))
		s["age"] = int(s.get("age", 25))
		s["martial"] = int(s.get("martial", 8))
		s["diplomacy"] = int(s.get("diplomacy", 8))
		s["stewardship"] = int(s.get("stewardship", 8))
		s["intrigue"] = int(s.get("intrigue", 8))
		s["health"] = int(s.get("health", 85))
		s["portrait"] = int(s.get("portrait", 9))
	if not h["children"].is_empty():
		for c in h["children"]:
			if not c.has("portrait"):
				var cg: String = str(c.get("gender", "m"))
				var hv: int = absi(str(c.get("name", "?")).hash())
				c["portrait"] = (8 + hv % 40) if cg == "f" else (hv % 8)
			var education: String = str(c.get("education", ""))
			if education not in ["martial", "diplomacy", "stewardship", "intrigue"]:
				c["education"] = ["martial", "diplomacy", "stewardship", "intrigue"][absi(int(c.get("age", 0))) % 4]
		_recompute_heir(h)
	else:
		h["heir"] = ""
		h["heir_age"] = 0
	if not h.has("capital") or str(h["capital"]) == "":
		for p in provinces:
			if int(p["owner"]) == i:
				h["capital"] = str(p["id"])
				break
	if not h.has("realm") or str(h["realm"]) == "":
		h["realm"] = "Hausbesitz"

func _normalize_vassals(h: Dictionary, house_index: int) -> void:
	var courtiers: Array = h.get("courtiers", [])
	var raw = h.get("vassals", [])
	var out: Array = []
	if raw is Array:
		for n in mini(VASSAL_COUNT, raw.size()):
			if not (raw[n] is Dictionary):
				continue
			var item: Dictionary = raw[n]
			var ci: int = clampi(int(item.get("courtier", n)), 0, maxi(0, courtiers.size() - 1))
			var fallback_name: String = str(courtiers[ci].get("name", "Vasall %d" % (n + 1))) if ci < courtiers.size() else "Vasall %d" % (n + 1)
			out.append({
				"name": str(item.get("name", fallback_name)),
				"courtier": ci,
				"level": clampi(int(item.get("level", 1)), 0, VASSAL_MAX_LEVEL),
				"opinion": clampi(int(item.get("opinion", 50)), 0, 100),
			})
	while out.size() < VASSAL_COUNT:
		var n: int = out.size()
		var ci2: int = n % maxi(1, courtiers.size())
		var fallback: String = str(courtiers[ci2].get("name", "Vasall %d" % (n + 1))) if ci2 < courtiers.size() else "Vasall %d" % (n + 1)
		out.append({"name": fallback, "courtier": ci2, "level": 1, "opinion": 50})
	h["vassals"] = out

func _normalize_court(h: Dictionary) -> void:
	if not h.has("court") or not (h["court"] is Dictionary):
		h["court"] = {}
	var c: Dictionary = h["court"]
	var raw = c.get("relics", [])
	var relics: Array = []
	if raw is Array:
		for relic_id in RELIC_ORDER:
			if raw.has(relic_id) and not relics.has(relic_id):
				relics.append(relic_id)
	c["relics"] = relics
	c["hall"] = clampi(int(c.get("hall", 0)), 0, COURT_MAX_HALL)
	var raw_amenities = c.get("amenities", {})
	var amenities: Dictionary = {}
	for key in COURT_AMENITY_ORDER:
		var level: int = 0
		if raw_amenities is Dictionary:
			level = int((raw_amenities as Dictionary).get(key, 0))
		amenities[key] = clampi(level, 0, COURT_AMENITY_MAX)
	c["amenities"] = amenities
	c["grandeur"] = _court_grandeur_from_parts(c)
	h["court"] = c

func _court_grandeur_from_parts(c: Dictionary) -> int:
	var raw_relics = c.get("relics", [])
	var relic_count: int = raw_relics.size() if raw_relics is Array else 0
	var hall: int = clampi(int(c.get("hall", 0)), 0, COURT_MAX_HALL)
	var raw_amenities = c.get("amenities", {})
	var amenity_total: int = 0
	if raw_amenities is Dictionary:
		for key in COURT_AMENITY_ORDER:
			amenity_total += clampi(int((raw_amenities as Dictionary).get(key, 0)), 0, COURT_AMENITY_MAX)
	return clampi(COURT_BASE_GRANDEUR + relic_count * COURT_GRANDEUR_RELIC + hall * COURT_GRANDEUR_HALL + amenity_total * COURT_AMENITY_GRANDEUR, 0, 100)

func _normalize_faith(h: Dictionary, house_index: int) -> void:
	var raw = h.get("faith", {})
	var f: Dictionary = raw.duplicate(true) if raw is Dictionary else {}
	var confession: String = str(f.get("confession", FAITH_ORDER[posmod(house_index, FAITH_ORDER.size())]))
	if not FAITH_DEFS.has(confession):
		confession = str(FAITH_ORDER[posmod(house_index, FAITH_ORDER.size())])
	f["confession"] = confession
	f["piety"] = clampi(int(f.get("piety", FAITH_START_PIETY)), 0, FAITH_MAX_PIETY)
	var raw_sites = f.get("holy_sites", [])
	var sites: Array = []
	if raw_sites is Array:
		for value in raw_sites:
			var site_id: String = str(value)
			if site_id != "" and not sites.has(site_id) and not province(site_id).is_empty() and sites.size() < FAITH_MAX_SITES:
				sites.append(site_id)
	f["holy_sites"] = sites
	f["church_power"] = _faith_church_power_from_parts(f, h)
	h["faith"] = f

func _faith_church_power_from_parts(f: Dictionary, h: Dictionary) -> int:
	var confession: String = str(f.get("confession", "sun"))
	var def: Dictionary = FAITH_DEFS.get(confession, FAITH_DEFS["sun"])
	var raw_sites = f.get("holy_sites", [])
	var site_count: int = raw_sites.size() if raw_sites is Array else 0
	var raw_relics = (h.get("court", {}) as Dictionary).get("relics", [])
	var relic_count: int = raw_relics.size() if raw_relics is Array else 0
	var piety: int = clampi(int(f.get("piety", FAITH_START_PIETY)), 0, FAITH_MAX_PIETY)
	var reform: int = clampi(int(f.get("reform", 0)), 0, FAITH_MAX_REFORM)
	return clampi(FAITH_CHURCH_BASE + int(piety / FAITH_CHURCH_PIETY_DIV) + site_count * FAITH_CHURCH_SITE + relic_count * FAITH_CHURCH_RELIC + reform * FAITH_REFORM_POWER + int(def.get("church_bonus", 0)), 0, 100)

func _normalize_fleets(h: Dictionary) -> void:
	var clean: Array = []
	var raw = h.get("fleets", [])
	if raw is Array:
		for item in raw:
			if not (item is Dictionary):
				continue
			var port_id: String = str(item.get("province", ""))
			if port_id == "" or province(port_id).is_empty():
				continue
			var station_id: String = str(item.get("station", port_id))
			if station_id == "" or province(station_id).is_empty():
				station_id = port_id
			var ships: int = clampi(int(item.get("ships", 0)), 0, 40)
			if ships <= 0:
				continue
			clean.append({
				"id": int(item.get("id", clean.size() + 1)),
				"province": port_id,
				"station": station_id,
				"ships": ships,
				"upkeep": clampi(int(item.get("upkeep", maxi(1, int(ceil(float(ships) / 10.0))))), 0, 10),
				"morale": clampi(int(item.get("morale", 100)), 0, 100),
				"last_naval_month": item.get("last_naval_month",-1),
			})
	h["fleets"] = clean

func _custom_start(cfg: Dictionary) -> void:
	var gender: String = str(cfg.get("gender", "m"))
	var h := {
		"name": str(cfg.get("house", "Haus Neu")),
		"doctrine": str(cfg.get("doctrine", "balanced")),
		"color": HouseDesign.PALETTE[int(cfg.get("color", 0)) % HouseDesign.COLORS],
		"crest": posmod(int(cfg.get("crest", houses.size())), 9),
		"gold": 150,
		"prestige": 12,
		"legitimacy": 50,
		"renown": LEGACY_START_RENOWN,
		"legacies": {"war": 0, "crown": 0, "guile": 0},
		"ruler": {
			"name": str(cfg.get("ruler", "Ari")),
			"age": int(cfg.get("age", 25)),
			"gender": gender,
			"martial": clampi(int(cfg.get("martial", 8)), 3, 20),
			"diplomacy": clampi(int(cfg.get("diplomacy", 8)), 3, 20),
			"stewardship": clampi(int(cfg.get("stewardship", 8)), 3, 20),
			"intrigue": clampi(int(cfg.get("intrigue", 8)), 3, 20),
			"health": 92,
			"portrait": clampi(int(cfg.get("portrait", 0 if gender == "m" else 8)), 0, 47),
		},
		"spouse": {},
		"children": [],
		"heir": "",
		"heir_age": 0,
		"pregnant": 0,
		"lover_house": -1,
	}
	houses.append(h)
	player = houses.size() - 1
	opinion.append(0)
	for i in player:
		opinion[i] = 0
	var cap: Dictionary = province(str(cfg.get("province", provinces[0]["id"])))
	if not cap.is_empty():
		cap["owner"] = player
		cap["dev"] = maxi(int(cap["dev"]), 4)
		cap["levy"] = maxi(int(cap["levy"]), 600)
		if str(cfg.get("land", "")) != "":
			cap["name"] = str(cfg.get("land", ""))
		h["capital"] = str(cap["id"])
		h["realm"] = "Grafschaft %s" % str(cap["name"])
	_normalize_house(player)
	custom_start = true
	note("%d v. Chr.: %s gründet %s in %s." % [
		-year, h["ruler"]["name"], h["name"], cap.get("name", "?")
	])

# --- Zeit ----------------------------------------------------------------

func advance_month() -> void:
	if (game_over if human_houses.is_empty() else all_human_houses_over()):
		return
	if not campaign_sandbox and calendar_index() >= CalendarScript.LAST_MONTH:
		speed = 0
		return
	var original_player := player
	# Ältere Hausmethoden lesen game_over der aktuellen Perspektive. Der
	# gemeinsame Weltschritt verwendet deshalb ein noch lebendes Menschenhaus.
	if not human_houses.is_empty() and game_over:
		for index in human_houses:
			select_player_context(int(index))
			if not game_over:
				break
	month += 1
	if month > 12:
		month = 1
		year = 1 if year == -1 else year + 1
		_yearly()
	_tick_family()
	_tick_naval()
	_tick_dynasty()
	var transport_roads: Array = roads.duplicate(true)
	_tick_infrastructure()
	_run_ai_provisioning()
	_tick_provisioning(transport_roads)
	_tick_material_trade()
	_tick_regional_economy(transport_roads)
	_run_ai_military()
	_last_economy_orders={}
	_run_ai_economy()
	_run_ai_trade()
	if human_houses.is_empty():
		_tick_personal_event()
	else:
		var previous_player := player
		for index in human_houses:
			select_player_context(int(index))
			if not game_over:
				_tick_captive()
				_tick_personal_event()
		select_player_context(previous_player)
	_record_history()
	if not human_houses.is_empty():
		select_player_context(original_player)
	if not campaign_sandbox and calendar_index() >= CalendarScript.LAST_MONTH:
		speed = 0

func _tick_personal_event() -> void:
	if pending_event == null:
		event_timer -= 1
		if event_timer <= 0:
			_trigger_event()

func calendar_index() -> int:
	return CalendarScript.to_index(year, month)

func continue_sandbox() -> Dictionary:
	if calendar_index() < CalendarScript.LAST_MONTH:
		return _res(false, "Die reguläre Kampagne läuft noch.")
	campaign_sandbox = true
	return _res(true, "Das Vermächtnis wird als Sandbox fortgesetzt.")

func research_choices(house_index: int = -1, province_id: String = "") -> Array:
	var hi := player if house_index < 0 else house_index
	if hi < 0 or hi >= houses.size():
		return []
	var choices: Array = []
	for innovation in InfrastructureScript.INNOVATIONS:
		var info: Dictionary = InfrastructureScript.INNOVATIONS[innovation].duplicate()
		info["id"] = innovation
		info["reason"] = _research_blocker(str(innovation), hi)
		info["blocked_reason"] = info.reason
		info["known"] = houses[hi].research.known.has(innovation)
		info["active"] = str(houses[hi].research.active) == innovation
		info["remaining"] = int(houses[hi].research.months) if bool(info.active) else 0
		if bool(info.active): info["months"] = InfrastructureScript.research_duration(houses[hi].research)
		info["elapsed_months"] = int(info.months)-int(info.remaining) if bool(info.active) else 0
		info["enabled"] = str(info.reason).is_empty()
		info["status"] = "known" if bool(info.known) else ("active" if bool(info.active) else ("available" if bool(info.enabled) else "blocked"))
		info["scope"] = "house"
		var p := province(province_id)
		var terrains: Array = info.get("terrains", [])
		info["province_applicable"] = p.is_empty() or terrains.is_empty() or terrains.has(str(p.get("terrain", "plains")))
		var terrain_names: Array[String] = []
		for terrain in terrains:
			terrain_names.append(str(data.terrain_info(str(terrain)).name))
		info["applicability"] = "Alle eigenen Regionen" if terrains.is_empty() else "Gelände: " + ", ".join(terrain_names)
		choices.append(info)
	return choices

func _research_blocker(innovation: String, hi: int) -> String:
	if game_over:
		return "Die Partie ist beendet."
	if hi < 0 or hi >= houses.size() or not InfrastructureScript.INNOVATIONS.has(innovation):
		return "Unbekannte Forschung oder ungültiges Haus."
	var research: Dictionary = houses[hi].research
	if research.known.has(innovation):
		return "Bereits erforscht."
	if str(research.active) != "":
		return "Zuerst laufende Forschung abschließen."
	var info: Dictionary = InfrastructureScript.INNOVATIONS[innovation]
	if str(info.requires) != "" and not research.known.has(info.requires):
		return "Voraussetzung: %s." % str(InfrastructureScript.INNOVATIONS[str(info.requires)].name)
	if int(houses[hi].gold) < int(info.gold):
		return "Nicht genug Gold."
	return ""

func start_research(innovation: String, house_index: int = -1) -> Dictionary:
	var hi := player if house_index < 0 else house_index
	var reason := _research_blocker(innovation, hi)
	if reason != "":
		return _res(false, reason)
	var info: Dictionary = InfrastructureScript.INNOVATIONS[innovation]
	_resolve([{"edge": "", "source": "Forschung", "target": "Herrschaft", "state": "gold", "kind": "gold", "house": hi, "amount": -int(info.gold), "reason": "Forschung: " + str(info.name)}])
	houses[hi].research.active = innovation
	houses[hi].research.months = int(info.months)
	houses[hi].research.erase("legacy_duration")
	return _res(true, "%s wird erforscht: %d Monate." % [info.name, info.months])

func research_bonus(key: String, house_index: int = -1, region: Dictionary = {}) -> float:
	var hi := player if house_index < 0 else house_index
	if hi < 0 or hi >= houses.size():
		return 0.0
	var amount := 0.0
	for id in houses[hi].get("research", {}).get("known", []):
		if not InfrastructureScript.INNOVATIONS.has(str(id)):
			continue
		var definition: Dictionary = InfrastructureScript.INNOVATIONS[str(id)]
		var terrains: Array = definition.get("terrains", [])
		if not terrains.is_empty() and (region.is_empty() or not terrains.has(str(region.get("terrain", "plains")))):
			continue
		amount += float(definition.get("effects", {}).get(key, 0.0))
	return amount

func _apply_research_health(hi: int) -> void:
	var r: Dictionary = houses[hi].ruler
	r.health = clampi(int(r.health) + int(research_bonus("health", hi)), 15, 100)

func road_blocker(from_id: String, to_id: String, house_index: int = -1) -> String:
	return str(road_preview(from_id,to_id,house_index).reason)

func road_preview(from_id: String, to_id: String, house_index: int = -1) -> Dictionary:
	var hi := player if house_index < 0 else house_index
	var result := {"ok":false,"reason":"","from":from_id,"to":to_id,"gold":0,"edge_weight_u":0,"material_total_u":0,"work_total_u":0,"legs":[]}
	if hi < 0 or hi >= houses.size():
		result.reason="Kein gültiges Haus aktiv."; return result
	var a := province(from_id)
	var b := province(to_id)
	if a.is_empty() or b.is_empty() or from_id == to_id or not neighbours(from_id).has(to_id):
		result.reason="Zwei benachbarte Provinzen auswählen."; return result
	if int(a.owner) != hi or int(b.owner) != hi:
		result.reason="Beide Provinzen müssen dir gehören."; return result
	if not houses[hi].research.known.has("road_building"):
		result.reason="Zuerst Straßenbau erforschen."; return result
	var key := InfrastructureScript.edge_key(from_id, to_id)
	for road in roads:
		if InfrastructureScript.edge_key(str(road.from), str(road.to)) == key:
			result.reason="Diese Verbindung existiert bereits."; return result
	result.merge(ProductionScript.road_requirements(a,b),true)
	result.gold=maxi(1,roundi(30.0*float(result.edge_weight_u)/ProductionScript.UNIT))
	var blocked := _production_blocked()
	if blocked.has(from_id) or blocked.has(to_id): result.reason="Beide Baustellen müssen unbestritten sein."; return result
	if project_serial>=ProductionScript.MAX_SERIAL: result.reason="Die Projektkennungen sind ausgeschöpft."; return result
	if int(houses[hi].gold)<int(result.gold): result.reason="%d Gold für den Straßenbau erforderlich." % int(result.gold); return result
	result.ok=true
	return result

func build_road(from_id: String, to_id: String, house_index: int = -1) -> Dictionary:
	var hi := player if house_index < 0 else house_index
	var preview := road_preview(from_id,to_id,hi)
	if not bool(preview.ok): return _res(false,str(preview.reason))
	houses[hi].gold=int(houses[hi].gold)-int(preview.gold)
	project_serial+=1
	var ends := [from_id, to_id]
	ends.sort()
	roads.append({"from":ends[0],"to":ends[1],"builder":hi,"months":3,"state":"building",
		"construction":{"id":project_serial,"paid_gold":int(preview.gold),"priority":0,"started_month":calendar_index(),"legs":preview.legs.duplicate(true)}})
	_note_for_house(hi,"Straßenbau begonnen · %d Gold. Beide Enden setzen örtliche Arbeit und Baustoffe ein." % int(preview.gold))
	return _res(true,"Straßenbau begonnen.")

func _tick_infrastructure() -> void:
	for hi in houses.size():
		var research: Dictionary = houses[hi].research
		if str(research.active) != "":
			research.months = int(research.months) - 1
			if int(research.months) == 0:
				var innovation := str(research.active)
				research.known.append(innovation)
				research.active = ""
				research.erase("legacy_duration")
				_note_for_house(hi, "Forschung abgeschlossen: " + str(InfrastructureScript.INNOVATIONS[innovation].name))
	for road in roads:
		if road.state != "building":
			continue
		if not road.get("construction",{}).is_empty(): continue
		if int(province(str(road.from)).get("owner", -1)) != int(road.builder) or int(province(str(road.to)).get("owner", -1)) != int(road.builder):
			continue
		road.months = int(road.months) - 1
		if int(road.months) == 0:
			road.state = "complete"
			_note_for_house(int(road.builder), "Eine Straßenverbindung ist fertiggestellt.")

func road_segments() -> Array:
	return roads.duplicate(true)

func road_income(house_index: int = -1) -> int:
	var hi := player if house_index < 0 else house_index
	var income_u := 0
	var counted := {}
	for road in roads:
		var a := province(str(road.from))
		var b := province(str(road.to))
		var key := InfrastructureScript.edge_key(str(road.from),str(road.to))
		if road.state=="complete" and int(a.get("owner",-1))==hi and int(b.get("owner",-1))==hi and not counted.has(key):
			counted[key]=true
			income_u+=2*ProductionScript.edge_weight_u(a,b)
	return roundi(float(income_u)/ProductionScript.UNIT)

func _apply_road_income(hi: int) -> void:
	_resolve([{"edge": "I1", "source": "Infrastruktur", "target": "Herrschaft", "state": "gold", "kind": "gold", "house": hi, "amount": road_income(hi), "reason": "Straßenhandel"}])

func _record_history() -> void:
	var t: int = _now()
	history.append(_house_point(player, t))
	while history.size() > 240:
		history.pop_front()
	while house_history.size() < houses.size():
		house_history.append([])
	for i in houses.size():
		house_history[i].append(_house_point(i, t))
		while house_history[i].size() > 240:
			house_history[i].pop_front()
	if not human_houses.is_empty():
		_store_player_context()
		for i in houses.size():
			_ensure_player_context(i)
			_player_contexts[str(i)]["history"] = house_history[i].duplicate(true)
		history = house_history[player].duplicate(true)

func _house_point(index: int, t: int) -> Dictionary:
	var h: Dictionary = houses[index]
	var troops := 0
	for a in h.get("armies", []):
		troops += int(a.get("strength", 0))
	var own := 0
	var dev := 0
	for p in provinces:
		if int(p["owner"]) == index:
			own += 1
			dev += int(p["dev"])
	return {
		"t": t,
		"gold": int(h["gold"]),
		"prestige": int(h["prestige"]),
		"legitimacy": int(h["legitimacy"]),
		"army": troops,
		"dev": int(round(float(dev) / maxi(1, own))),
	}

func _clean_series(raw) -> Array:
	var out: Array = []
	if not (raw is Array):
		return out
	for e in raw:
		if not (e is Dictionary) or not e.has("t"):
			continue
		out.append({
			"t": int(e.get("t", 0)),
			"gold": int(e.get("gold", 0)),
			"prestige": int(e.get("prestige", 0)),
			"legitimacy": int(e.get("legitimacy", 0)),
			"army": int(e.get("army", 0)),
			"dev": int(e.get("dev", 0)),
		})
	return out

## Stellt sicher, dass der Verlauf nach Init oder Laden gefüllt ist und zu
## den vorhandenen Häusern passt. Alte Spielstände bekommen einen Startpunkt.
func _ensure_history() -> void:
	var t: int = _now()
	history = _clean_series(history)
	if history.is_empty():
		history = [_house_point(player, t)]
	var cleaned: Array = []
	for i in houses.size():
		var series: Array = _clean_series(house_history[i]) if i < house_history.size() else []
		if series.is_empty():
			series = [_house_point(i, t)]
		cleaned.append(series)
	house_history = cleaned

## Teilt eine Armeestärke auf die vier Truppengattungen auf. Die Belagerung
## bekommt ein Gerät je angefangener 100 Mann, der Rest verteilt sich 55/25/15.
func doctrine_info(house_index: int = -1) -> Dictionary:
	var hi := player if house_index < 0 else house_index
	var id := str(houses[hi].get("doctrine", "balanced")) if hi >= 0 and hi < houses.size() else "balanced"
	return ARMY_DOCTRINES.get(id, ARMY_DOCTRINES.balanced).duplicate(true)

func army_composition(strength: int, house_index: int = -1) -> Dictionary:
	var total: int = maxi(0, strength)
	var doctrine := doctrine_info(house_index)
	var siege: int = mini(total, maxi(1, int(ceil(float(total) * float(doctrine.siege_share))))) if total > 0 else 0
	var field: int = maxi(0, total - siege)
	var levy: int = mini(field, int(round(float(field) * float(doctrine.levy_share))))
	var archer: int = mini(field - levy, int(round(float(field) * float(doctrine.archer_share))))
	var knight: int = maxi(0, field - levy - archer)
	return {"levy": levy, "archer": archer, "knight": knight, "siege": siege}

func _yearly() -> void:
	run_ai_turn(false)
	for i in houses.size():
		var h: Dictionary = houses[i]
		var r: Dictionary = h["ruler"]
		r["age"] = int(r["age"]) + 1
		r["health"] = clampi(int(r["health"]) + randi_range(-3, 1), 15, 100)
		_apply_research_health(i)
		if not h["spouse"].is_empty():
			h["spouse"]["age"] = int(h["spouse"]["age"]) + 1
		if not h["children"].is_empty():
			for c in h["children"]:
				c["age"] = int(c["age"]) + 1
			_recompute_heir(h)
		_apply_house_economy(i)
		_apply_road_income(i)
		_apply_army_upkeep(i)
		_apply_army_supply(i)
		_apply_fleet_upkeep(i)
		_apply_court_amenities(i)
		_apply_trait_effects(i)
	_regenerate_province_levies()
	for i in houses.size():
		_apply_council_training(i)
		_apply_chancellor_opinion(i)
		_apply_court_prestige(i)
		_apply_court_opinion(i)
		_apply_court_expectation(i)
		_apply_faith_piety(i)
		_apply_faith_doctrine(i)
		_apply_faith_sites(i)
		_apply_faith_church(i)
		_apply_faith_heresy(i)
		_apply_faith_holy_war(i)
		_apply_legitimacy_effects(i)
		_apply_vassal_politics(i)
		_apply_faction_pressure(i)
	for i in houses.size():
		if is_human_house(i):
			continue
		var h: Dictionary = houses[i]
		if h["spouse"].is_empty() and randf() < 0.25:
			h["spouse"] = _make_spouse_for(i, i)
		if not h["spouse"].is_empty() and int(h["pregnant"]) == 0 and randf() < 0.16:
			h["pregnant"] = 9
	if human_houses.is_empty():
		_tick_scandal()
	else:
		var previous_player := player
		for index in human_houses:
			select_player_context(int(index))
			if not game_over:
				_tick_scandal()
		select_player_context(previous_player)
	_check_deaths()

func _tick_scandal() -> void:
	if scandal > 0 and randf() < 0.35:
		scandal = 0
		house()["prestige"] = maxi(0, int(house()["prestige"]) - 18)
		for i in opinion.size():
			opinion[i] = int(opinion[i]) - 10
		note("Ein Skandal erschüttert dein Haus (−18 Prestige).")

func _tick_family() -> void:
	for i in houses.size():
		var h: Dictionary = houses[i]
		if int(h["pregnant"]) > 0:
			h["pregnant"] = int(h["pregnant"]) - 1
			if int(h["pregnant"]) == 0:
				_birth(i)
	if human_houses.is_empty():
		_tick_captive()

func _tick_captive() -> void:
	if not captive.is_empty():
		captive["months"] = int(captive["months"]) - 1
		if int(captive["months"]) <= 0:
			var ci: int = int(captive.get("house", 0))
			if ci >= 0 and ci < opinion.size():
				opinion[ci] = int(opinion[ci]) - 5
			note("%s entkommt aus der Gefangenschaft." % str(captive.get("name", "Der Gefangene")))
			captive = {}

func _birth(i: int) -> void:
	var h: Dictionary = houses[i]
	var g: String = "f" if randf() < 0.5 else "m"
	var child := {
		"name": _random_name(),
		"age": 0,
		"gender": g,
		"portrait": _random_portrait(g),
	}
	h["children"].append(child)
	h["prestige"] = int(h["prestige"]) + 5
	_resolve([{
		"source": "Dynastie", "target": "Dynastie",
		"state": "houses[%d].renown" % i, "kind": "renown", "house": i,
		"amount": 6, "reason": "Geburt in der Dynastie",
	}])
	h["pregnant"] = 0
	_recompute_heir(h)
	_note_for_house(i, "Ein Kind wird geboren: %s." % child["name"])

func _heir_candidate(h: Dictionary) -> Dictionary:
	var children: Array = h.get("children", [])
	if children.is_empty():
		return {}
	var law: String = str((h.get("laws", {}) as Dictionary).get("succession", "eldest"))
	var best: Dictionary = children[0]
	for c in children:
		if law == "youngest":
			if int(c.get("age", 0)) < int(best.get("age", 0)):
				best = c
		elif int(c.get("age", 0)) > int(best.get("age", 0)):
			best = c
	return best

func _recompute_heir(h: Dictionary) -> void:
	var best := _heir_candidate(h)
	if best.is_empty():
		h["heir"] = ""
		h["heir_age"] = 0
	else:
		h["heir"] = str(best["name"])
		h["heir_age"] = int(best["age"])

func _check_deaths() -> void:
	for i in houses.size():
		if game_over and human_houses.is_empty():
			return
		if not human_houses.is_empty() and is_human_house(i):
			_store_player_context()
			if bool(_player_contexts[str(i)]["game_over"]):
				continue
		var r: Dictionary = houses[i]["ruler"]
		var chance: float = clampf((int(r["age"]) - 45) / 55.0 + (100 - int(r["health"])) / 350.0, 0.0, 0.85)
		if randf() < chance:
			_succession(i)

func _succession(i: int) -> void:
	if not human_houses.is_empty() and is_human_house(i) and i != player:
		var previous_player := player
		select_player_context(i)
		_succession(i)
		select_player_context(previous_player)
		return
	var h: Dictionary = houses[i]
	var old: String = str(h["ruler"]["name"])
	var new_ruler: Dictionary = {}
	var education: String = "martial"
	var candidate := _heir_candidate(h)
	if not candidate.is_empty():
		var best: Dictionary = candidate
		education = str(best.get("education", "martial"))
		h["children"].erase(best)
		var g: String = str(best.get("gender", "m"))
		var bp: int = int(best["portrait"]) if best.has("portrait") else _random_portrait(g)
		new_ruler = _ruler_from(str(best["name"]), maxi(16, int(best["age"])), g, bp, education)
	elif str(h.get("heir", "")) != "":
		var g2: String = str(h["ruler"].get("gender", "m"))
		new_ruler = _ruler_from(str(h["heir"]), maxi(16, int(h.get("heir_age", 16))), g2, _random_portrait(g2), education)
	elif i == player:
		game_over = true
		note("%s stirbt ohne Erben. Das Haus ist erloschen." % old)
		return
	else:
		var g3: String = "f" if randf() < 0.5 else "m"
		new_ruler = _ruler_from(_random_name(), randi_range(18, 30), g3, _random_portrait(g3), education)
	h["ruler"] = new_ruler
	h["heir"] = ""
	h["heir_age"] = 0
	h["prestige"] = int(h["prestige"]) + 10
	_apply_education_succession(i, education)
	if not h["children"].is_empty():
		_recompute_heir(h)
	note("%s folgt %s nach." % [new_ruler["name"], old])

func succession_order(i: int) -> Array:
	var kids: Array = houses[i].get("children", []).duplicate()
	var law: String = str((houses[i].get("laws", {}) as Dictionary).get("succession", "eldest"))
	kids.sort_custom(func(a, b):
		if law == "youngest":
			return int(a["age"]) < int(b["age"])
		return int(a["age"]) > int(b["age"])
	)
	return kids

func _ruler_from(n: String, age: int, gender: String, portrait: int, education: String = "martial") -> Dictionary:
	return {
		"name": n, "age": age, "gender": gender,
		"martial": randi_range(5, 12), "diplomacy": randi_range(5, 12),
		"stewardship": randi_range(5, 12), "intrigue": randi_range(5, 12),
		"health": randi_range(65, 95), "portrait": portrait,
		"education": education, "traits": ["Loyal"],
	}

func _random_portrait(gender: String) -> int:
	if gender == "f":
		return randi_range(8, 47)
	return randi_range(0, 7)

func _random_name() -> String:
	var pool: Array = data.name_pool()
	return pool[randi_range(0, pool.size() - 1)]

func _trigger_event() -> void:
	var roll := randf()
	pending_event = RegionalEventsScript.choose(self,roll) if data.has_method("catalog_hash") else {}
	if pending_event.is_empty():
		pending_event = EventDirectorScript.choose(data.events(),event_context(),house().get("event_history",[]),roll)
	if pending_event.is_empty():
		pending_event = null
		event_timer = 1
		return
	house().event_history.append(str(pending_event.id))
	while house().event_history.size() > RegionalEventsScript.MAX_RECENT:
		house().event_history.pop_front()
	_event_instance += 1

func event_context(house_index: int = -1) -> Dictionary:
	var hi := player if house_index < 0 else house_index
	if hi < 0 or hi >= houses.size():
		return {}
	var h: Dictionary = houses[hi]
	var context := {"coastal":false,"war":not h.get("armies", []).is_empty() or not h.get("claims", []).is_empty(),"research":str(h.research.active) != "","sick":int(h.ruler.health) < 65,"poor":int(h.gold) < 50,"rich":int(h.gold) >= 250,"no_heir":str(h.get("heir", "")) == "","roads":false,"developed":false}
	for p in provinces:
		if int(p.owner) == hi:
			var coastal: bool = bool(p.coastal) if p.has("coastal") else data.is_coastal(str(p.id))
			context.coastal = bool(context.coastal) or coastal
			context.developed = bool(context.developed) or int(p.dev) >= 5
			context.war = bool(context.war) or int(p.get("siege", 0)) > 0 or int(p.get("blockade", 0)) > 0
	for road in roads:
		if int(road.builder) == hi and str(road.state) == "complete":
			context.roads = true
	return context

# --- Aktionen ------------------------------------------------------------

func province_focus_reason(id: String, focus: String, hi: int = -1) -> String:
	hi = player if hi < 0 else hi
	if hi < 0 or hi >= houses.size():
		return "Ungültiges Haus."
	if not ProvinceEconomyScript.FOCI.has(focus):
		return "Unbekannter Schwerpunkt."
	var p := province(id)
	if p.is_empty():
		return "Unbekannte Provinz."
	if int(p.owner) != hi:
		return "Schwerpunkt nur im eigenen Land ändern."
	if str(p.get("economic_focus","balanced")) == focus:
		return "Dieser Schwerpunkt ist bereits gewählt."
	if game_over and hi == player:
		return "Die Partie ist beendet."
	var remaining := _province_focus_lock(p)
	if remaining > 0:
		return "Der Schwerpunkt ist noch %d Monate gebunden." % remaining
	if int(houses[hi].gold) < ProvinceEconomyScript.change_cost(p):
		return "Nicht genug Gold für den Schwerpunktwechsel."
	return ""

func _province_focus_lock(p: Dictionary) -> int:
	var changed := int(p.get("focus_changed_month",-1))
	return 0 if changed < 0 else maxi(0,changed + ProvinceEconomyScript.LOCK_MONTHS - calendar_index())

func province_focus_choices(id: String, hi: int = -1) -> Array:
	var choices: Array = []
	var p := province(id)
	for focus in ProvinceEconomyScript.ORDER:
		var info: Dictionary = ProvinceEconomyScript.FOCI[focus]
		var selected: bool = not p.is_empty() and str(p.get("economic_focus","balanced")) == focus
		var reason := province_focus_reason(id,focus,hi)
		choices.append({"id":focus,"name":info.name,"description":info.description,"enabled":reason == "","reason":reason,"cost":0 if selected or p.is_empty() else ProvinceEconomyScript.change_cost(p),"selected":selected})
	return choices

func set_province_focus(id: String, focus: String, hi: int = -1) -> Dictionary:
	hi = player if hi < 0 else hi
	var reason := province_focus_reason(id,focus,hi)
	if reason != "":
		return _res(false,reason)
	var p := province(id)
	var cost := ProvinceEconomyScript.change_cost(p)
	houses[hi].gold = int(houses[hi].gold) - cost
	p.economic_focus = focus
	p.focus_changed_month = calendar_index()
	_note_for_house(hi,"%s: %s gewählt (−%d Gold; zwölf Monate gebunden)." % [p.name,ProvinceEconomyScript.FOCI[focus].name,cost])
	return _res(true,"%s ist jetzt %s." % [p.name,ProvinceEconomyScript.FOCI[focus].name])

func province_economy_preview(id: String, focus: String = "", hi: int = -1) -> Dictionary:
	hi = player if hi < 0 else hi
	var p := province(id)
	if p.is_empty() or hi < 0 or hi >= houses.size():
		return {}
	var current := str(p.get("economic_focus","balanced"))
	focus = current if focus == "" else focus
	var alternative: Dictionary = p.duplicate()
	alternative.economic_focus = focus
	var blocked:bool=_production_blocked().has(id)
	var current_food:Dictionary=_provision_plan(p,calendar_index()+1,"",blocked)
	var future_food:Dictionary=_provision_plan(alternative,calendar_index()+1,"",blocked)
	var current_work:int=int(current_food.ledger.industry_labor_u) if bool(current_food.ok) else 0
	var future_work:int=int(future_food.ledger.industry_labor_u) if bool(future_food.ok) else 0
	return {"id":id,"focus":focus,"current_focus":current,
		"current_industry_labor_u":current_work,"projected_industry_labor_u":future_work,
		"current_material_potential_u":ProductionScript.mul_div_floor(current_work,ProductionScript.yield_numerator(p),32),
		"projected_material_potential_u":ProductionScript.mul_div_floor(future_work,ProductionScript.yield_numerator(alternative),32),
		"current_income":_region_income_value(p) + _province_market_income(p,current),
		"projected_income":_region_income_value(alternative) + _province_market_income(p,focus),
		"current_supply":army_supply_capacity(id,hi),
		"projected_supply":_province_local_supply(alternative,hi),
		"cost":0 if focus == current else ProvinceEconomyScript.change_cost(p),
		"lock_months":_province_focus_lock(p),"reason":province_focus_reason(id,focus,hi)}

func _provision_bonuses(p: Dictionary) -> Dictionary:
	var hi:int=int(p.get("owner",-1))
	var harvest := roundi(research_bonus("food_harvest_percent",hi,p))
	if int(p.get("logistics_sites",{}).get("irrigation_works",0))==1 and InfrastructureScript.irrigation_terrain(str(p.get("terrain",""))):
		harvest += int(InfrastructureScript.IRRIGATION_WORKS.harvest_percent)
	return {"harvest_percent":harvest,"storage_percent":roundi(research_bonus("food_storage_percent",hi,p))}

func _provision_plan(p: Dictionary, month_index: int, rations: String="", blocked: bool=false, cargo_delta_u: int=0) -> Dictionary:
	var shadow:Dictionary=p
	if not rations.is_empty() and rations!=str(p.provisioning.rations):
		shadow=p.duplicate()
		shadow.provisioning=p.provisioning.duplicate()
		shadow.provisioning.rations=rations
	var hi:int=int(p.get("owner",-1))
	if hi<0 or hi>=houses.size(): return {"ok":false,"reason":"Ungültiger Versorgungsbesitzer."}
	return CivicProvisionScript.plan(shadow,month_index,int(houses[hi].laws.tax),_provision_bonuses(p),blocked,cargo_delta_u)

func provision_preview(id: String, rations: String="", hi: int=-1) -> Dictionary:
	hi=player if hi<0 else hi
	var p:Dictionary=province(id)
	if p.is_empty() or hi<0 or hi>=houses.size() or int(p.owner)!=hi: return {}
	var current:String=str(p.provisioning.rations)
	rations=current if rations.is_empty() else rations
	if not CivicProvisionScript.RATIONS.has(rations): return {"id":id,"ok":false,"reason":"Unbekannte Ration."}
	var blocked:Dictionary=_production_blocked()
	var plan:Dictionary=_provision_plan(p,calendar_index()+1,rations,blocked.has(id))
	if not bool(plan.ok): return {"id":id,"ok":false,"reason":str(plan.reason)}
	var need:int=CivicProvisionScript.need_u(p)
	return {"id":id,"rations":rations,"current_rations":current,"ok":not game_over,"reason":"Die Partie ist beendet." if game_over else "",
		"next":plan.ledger,"stock_months":float(p.provisioning.food_u)/need,"capacity_months":float(CivicProvisionScript.capacity_u(p,_provision_bonuses(p)))/need,
		"satisfaction":int(p.provisioning.satisfaction),"tax_level":int(houses[hi].laws.tax),"ration_rate":CivicProvisionScript.ration_rate(rations),
		"blocked_reason":str(blocked.get(id,""))}

func set_province_rations(id: String, rations: String, hi: int=-1) -> Dictionary:
	hi=player if hi<0 else hi
	var p:Dictionary=province(id)
	if game_over: return _res(false,"Die Partie ist beendet.")
	if p.is_empty() or hi<0 or hi>=houses.size() or int(p.owner)!=hi: return _res(false,"Rationen können nur im eigenen Land geplant werden.")
	if not CivicProvisionScript.RATIONS.has(rations): return _res(false,"Unbekannte Ration.")
	if str(p.provisioning.rations)==rations: return _res(false,"Diese Ration gilt bereits.")
	p.provisioning.rations=rations
	p.provisioning.changed_month=calendar_index()
	var label:String=str({"scarce":"Knappe Rationen","normal":"Normale Rationen","generous":"Großzügige Rationen"}[rations])
	_note_for_house(hi,"%s: %s ab der nächsten Monatsabrechnung." % [p.name,label])
	return _res(true,label+" sind geplant.")

func provision_report(hi: int=-1) -> Dictionary:
	hi=player if hi<0 else hi
	var result:Dictionary={"month_index":int(_last_provisioning.get("month_index",-1)),"regions":{}}
	if hi<0 or hi>=houses.size(): return result
	for id in _last_provisioning.get("regions",{}):
		var row:Dictionary=_last_provisioning.regions[id]
		var p:Dictionary=province(str(id))
		if not p.is_empty() and int(p.owner)==hi and int(row.owner)==hi: result.regions[id]=row.duplicate(true)
	if _last_provisioning.has("flows"):
		result["flows"]=[]
		for flow in _last_provisioning.flows:
			if result.regions.has(flow.from) and result.regions.has(flow.to):
				result.flows.append(flow.duplicate(true))
	return result

func _tick_provisioning(transport_roads: Array = []) -> void:
	if _provisioning_settled_month==calendar_index(): return
	var blocked:Dictionary=_production_blocked()
	var bonuses := {}
	for p in provinces:
		bonuses[str(p.id)]=_provision_bonuses(p)
	var freight:=CivicFreightScript.plan(provinces,transport_roads,calendar_index(),blocked,bonuses)
	var plans:Dictionary={}
	for p in provinces:
		var id:=str(p.id)
		var plan:Dictionary=_provision_plan(p,calendar_index(),"",blocked.has(id),int(freight.deltas.get(id,0)))
		if not bool(plan.ok):
			push_error("Zivile Monatsplanung: "+str(plan.reason))
			return
		plans[str(p.id)]=plan
	var rows:Dictionary={}
	for p in provinces:
		var plan:Dictionary=plans[str(p.id)]
		p.provisioning=plan.state.duplicate(true)
		rows[str(p.id)]=plan.ledger.duplicate(true)
	_last_provisioning={"month_index":calendar_index(),"regions":rows}
	if not freight.flows.is_empty():
		_last_provisioning["flows"]=freight.flows
	_provisioning_settled_month=calendar_index()

func _run_ai_provisioning() -> void:
	var blocked:Dictionary=_production_blocked()
	for hi in houses.size():
		if is_human_house(hi) or bool(houses[hi].get("defeated",false)): continue
		var lowest:int=100
		for p in provinces:
			if int(p.owner)==hi: lowest=mini(lowest,int(p.provisioning.satisfaction))
		if lowest<int(CIVIC_PROVISION_RULES.npc_recovery_tax_threshold) and int(houses[hi].laws.tax)==2:
			set_law("tax",str(CIVIC_PROVISION_RULES.npc_recovery_tax),hi)
		for p in provinces:
			if int(p.owner)!=hi: continue
			var desired:String="normal"
			if blocked.has(str(p.id)) and int(p.provisioning.food_u)<2*CivicProvisionScript.need_u(p): desired="scarce"
			elif int(houses[hi].laws.tax)==2 or int(p.provisioning.satisfaction)<50: desired="generous"
			if str(p.provisioning.rations)!=desired: set_province_rations(str(p.id),desired,hi)

func _industry_budget(id: String, month_offset: int=1, blocked: Variant=null) -> int:
	var p:Dictionary=province(id)
	if p.is_empty(): return 0
	if month_offset==0 and int(_last_provisioning.get("month_index",-1))==calendar_index() and _last_provisioning.regions.has(id):
		return int(_last_provisioning.regions[id].industry_labor_u)
	var is_blocked:bool=_production_blocked().has(id) if blocked==null else bool(blocked)
	var shadow:Dictionary=p.duplicate()
	var budget:int=0
	for index in maxi(1,month_offset):
		var plan:Dictionary=_provision_plan(shadow,calendar_index()+index+1,"",is_blocked)
		if not bool(plan.ok): return 0
		budget=int(plan.ledger.industry_labor_u)
		shadow.provisioning=plan.state
	return budget

func _civil_income_percent(p: Dictionary) -> int:
	return CivicProvisionScript.income_percent(int(p.get("provisioning",{}).get("satisfaction",50)))

func _production_blocked() -> Dictionary:
	var result := {}
	for p in provinces:
		if int(p.get("siege",0))>0 and int(p.get("siege_owner",-1))>=0 and int(p.siege_owner)!=int(p.owner):
			result[str(p.id)] = "Feindliche Belagerung: Produktion und Bau ruhen."
	for hi in houses.size():
		for army in houses[hi].get("armies",[]):
			var id := str(army.get("province",""))
			var p := province(id)
			if not p.is_empty() and hi!=int(p.owner) and int(army.get("strength",0))>0 and int(army.get("morale",0))>0:
				result[id] = "Fremdes Feldheer vor Ort: Produktion und Bau ruhen."
	return result

func _construction_name(kind: String) -> String:
	return str({"market":"Markt","barracks":"Kaserne","walls":"Mauern","develop":"Entwicklung","depot":"Versorgungsdepot","irrigation_works":"Bewässerungswerk","road":"Straße"}.get(kind,kind))

func _local_project_months(p: Dictionary, requirements: Dictionary) -> int:
	var shadow: Dictionary = p.duplicate()
	shadow.production = p.production.duplicate(true)
	var task := requirements.duplicate(true)
	task.merge({"token":"forecast","priority":0,"started_month":calendar_index(),"work_done_u":0,"material_spent_u":0})
	for index in 120:
		var month_index:=calendar_index()+index+1
		var plan:=_provision_plan(shadow,month_index)
		if not bool(plan.ok): return -1
		shadow.provisioning=plan.state
		var result: Dictionary = ProductionScript.plan_local(shadow,[task],month_index,false,int(plan.ledger.industry_labor_u))
		shadow.production = {"materials_u":int(result.materials_u),"rate_carry":int(result.rate_carry)}
		if result.task_updates.is_empty(): return -1
		task.work_done_u = int(result.task_updates[0].work_done_u)
		task.material_spent_u = int(result.task_updates[0].material_spent_u)
		if int(task.work_done_u)>=int(task.work_total_u): return index+1
	return -1

func regional_project_preview(id: String, kind: String, house_index: int = -1) -> Dictionary:
	var hi: int = player if house_index<0 else house_index
	var result := {"ok":false,"reason":"","province":id,"kind":kind,"name":_construction_name(kind),"target_level":0,"gold":0,"material_total_u":0,"work_total_u":0,"local_months":-1}
	if hi<0 or hi>=houses.size(): result.reason="Kein gültiges Haus aktiv."; return result
	var p := province(id)
	if p.is_empty() or int(p.owner)!=hi: result.reason="Nur im eigenen Land möglich."; return result
	if not PRODUCTION_RULES.project_kinds.has(kind): result.reason="Unbekanntes Bauvorhaben."; return result
	var level: int = int(p.buildings.get(kind,0)) if BUILDING_KEYS.has(kind) else (int(p.dev) if kind=="develop" else int(p.logistics_sites.get(kind,0)))
	var maximum: int = 3 if BUILDING_KEYS.has(kind) else (10 if kind=="develop" else 1)
	result.target_level=level+1
	if level>=maximum: result.reason="Vollständig ausgebaut."; return result
	if kind=="depot" and not houses[hi].research.known.has("logistics"):
		result.reason="Zuerst Versorgungswesen erforschen."; return result
	if kind=="depot" and ProductionScript.mul_div_floor(ProductionScript.weight_u(p),300,ProductionScript.UNIT)==0:
		result.reason="Region ohne nutzbaren Depotdurchsatz."; return result
	if kind=="irrigation_works":
		if not InfrastructureScript.irrigation_terrain(str(p.terrain)):
			result.reason="Bewässerungswerke brauchen Ebene, Ackerland oder Steppe."; return result
		if not houses[hi].research.known.has(InfrastructureScript.IRRIGATION_WORKS.requires):
			result.reason="Zuerst Bewässerung erforschen."; return result
	var requirements: Dictionary = ProductionScript.requirements(p,kind,int(result.target_level))
	if requirements.is_empty(): result.reason="Keine gültige Zielstufe."; return result
	result.merge(requirements,true)
	result.gold = building_cost(kind,id) if BUILDING_KEYS.has(kind) else (int(region_capacity(p).develop_cost) if kind=="develop" else maxi(1,roundi(50.0*float(p.get("economic_share",1.0)))))
	if kind=="irrigation_works":
		result.gold=maxi(1,roundi(float(InfrastructureScript.IRRIGATION_WORKS.gold_per_weight)*float(p.get("economic_share",1.0))))
	if not p.regional_project.is_empty(): result.reason="Hier läuft bereits ein Bauvorhaben."; return result
	var blocked := _production_blocked()
	if blocked.has(id): result.reason=str(blocked[id]); return result
	if project_serial>=ProductionScript.MAX_SERIAL: result.reason="Die Projektkennungen sind ausgeschöpft."; return result
	result.local_months=_local_project_months(p,requirements)
	if int(houses[hi].gold)<int(result.gold): result.reason="Nicht genug Gold: %d erforderlich." % int(result.gold); return result
	result.ok=true
	return result

func start_regional_project(id: String, kind: String, house_index: int = -1) -> Dictionary:
	var hi: int = player if house_index<0 else house_index
	var preview := regional_project_preview(id,kind,hi)
	if not bool(preview.ok): return _res(false,str(preview.reason))
	var p := province(id)
	project_serial+=1
	p.regional_project={"id":project_serial,"builder":hi,"kind":kind,"target_level":int(preview.target_level),"paid_gold":int(preview.gold),
		"material_total_u":int(preview.material_total_u),"material_spent_u":0,"work_total_u":int(preview.work_total_u),"work_done_u":0,"priority":0,"started_month":calendar_index()}
	houses[hi].gold=int(houses[hi].gold)-int(preview.gold)
	_note_for_house(hi,"%s in %s begonnen · %d Gold. Baustoffe und Arbeit werden örtlich eingesetzt." % [_construction_name(kind),p.name,int(preview.gold)])
	return _res(true,"%s begonnen." % _construction_name(kind))

func _construction_target(id: String, project_id: int, hi: int) -> Dictionary:
	if hi<0 or hi>=houses.size() or project_id<=0: return {}
	var p := province(id)
	if p.is_empty() or int(p.owner)!=hi: return {}
	if not p.regional_project.is_empty() and int(p.regional_project.id)==project_id and int(p.regional_project.builder)==hi:
		return {"project":p.regional_project,"province":p,"road_index":-1}
	for index in roads.size():
		var road: Dictionary=roads[index]
		var project: Dictionary=road.get("construction",{})
		if project.is_empty() or int(project.id)!=project_id or int(road.builder)!=hi or not id in [str(road.from),str(road.to)]: continue
		if int(province(str(road.from)).owner)==hi and int(province(str(road.to)).owner)==hi:
			return {"project":project,"road_index":index}
	return {}

func cancel_construction(id: String, project_id: int, house_index: int = -1) -> Dictionary:
	var hi: int = player if house_index<0 else house_index
	var target := _construction_target(id,project_id,hi)
	if target.is_empty(): return _res(false,"Dieser eigene Auftrag ist nicht mehr vorhanden.")
	if int(target.road_index)>=0: roads.remove_at(int(target.road_index))
	else: target.province.regional_project={}
	_note_for_house(hi,"Bauvorhaben abgebrochen. Gold und verbrauchte Baustoffe werden nicht erstattet; örtlicher Restbestand bleibt.")
	return _res(true,"Bauvorhaben abgebrochen.")

func prioritize_construction(id: String, project_id: int, priority: int, house_index: int = -1) -> Dictionary:
	var hi: int = player if house_index<0 else house_index
	if not priority in [0,1]: return _res(false,"Ungültiger Vorrang.")
	var target := _construction_target(id,project_id,hi)
	if target.is_empty(): return _res(false,"Dieser eigene Auftrag ist nicht mehr vorhanden.")
	if int(target.project.priority)==priority: return _res(false,"Dieser Vorrang ist bereits gewählt.")
	target.project.priority=priority
	_note_for_house(hi,"Bauvorhaben erhält " + ("Vorrang." if priority==1 else "normalen Vorrang."))
	return _res(true,"Vorrang geändert.")

func _construction_catalog() -> Dictionary:
	var tasks := {}
	var references := {}
	for p in provinces:
		var id := str(p.id)
		tasks[id]=[]
		if p.regional_project.is_empty(): continue
		var task: Dictionary=p.regional_project.duplicate(true)
		task["token"]="region:%d" % int(task.id)
		tasks[id].append(task)
		references[task.token]=p.regional_project
	for road in roads:
		var project: Dictionary=road.get("construction",{})
		if str(road.state)!="building" or project.is_empty(): continue
		for leg in project.legs:
			if int(leg.work_done_u)>=int(leg.work_total_u): continue
			var task: Dictionary=leg.duplicate(true)
			task.merge({"token":"road:%d:%s" % [int(project.id),str(leg.province)],"id":int(project.id),"priority":int(project.priority),"started_month":int(project.started_month),"kind":"road","from":str(road.from),"to":str(road.to)})
			tasks[str(leg.province)].append(task)
			references[task.token]=leg
	return {"tasks":tasks,"references":references}

func _material_horizon(p: Dictionary, tasks: Array, months: int, blocked: bool, use_current: bool=false) -> int:
	if tasks.is_empty() or blocked: return 0
	var shadow:Dictionary=p.duplicate()
	shadow.production={"materials_u":ProductionScript.stock_capacity_u(p),"rate_carry":0}
	var working:Array=tasks.duplicate(true)
	var current:bool=use_current and int(_last_provisioning.get("month_index",-1))==calendar_index() and _last_provisioning.regions.has(str(p.id))
	var used:int=0
	for index in months:
		var month_index:=calendar_index()+index+(0 if current else 1)
		var budget:int=0
		if index==0 and current:
			budget=int(_last_provisioning.regions[str(p.id)].industry_labor_u)
		else:
			var food:Dictionary=_provision_plan(shadow,month_index)
			if not bool(food.ok): return used
			budget=int(food.ledger.industry_labor_u)
			shadow.provisioning=food.state
		var plan:Dictionary=ProductionScript.plan_local(shadow,working,month_index,false,budget)
		used+=int(plan.used_u)
		for update in plan.task_updates:
			for task in working:
				if str(task.token)==str(update.token):
					task.work_done_u=int(update.work_done_u)
					task.material_spent_u=int(update.material_spent_u)
	return used


func _material_trade_live() -> Array:
	var result: Array = []
	for trade in material_trades:
		if calendar_index()>int(trade.expires_month): continue
		var source := province(str(trade.from))
		var target := province(str(trade.to))
		if source.is_empty() or target.is_empty(): continue
		if int(source.owner)!=int(trade.seller) or int(target.owner)!=int(trade.buyer): continue
		result.append(trade)
	return result

func _material_trade_active_count(hi: int, contracts: Array) -> int:
	var count := 0
	for trade in contracts:
		if str(trade.status)=="active" and hi in [int(trade.seller),int(trade.buyer)]: count+=1
	return count

func _material_trade_hostilities() -> Dictionary:
	var result := {}
	for hi in houses.size():
		for army in houses[hi].get("armies",[]):
			var p := province(str(army.get("province","")))
			if p.is_empty() or int(p.owner)==hi or int(army.get("strength",0))<=0 or int(army.get("morale",0))<=0: continue
			result["%d|%d" % [mini(hi,int(p.owner)),maxi(hi,int(p.owner))]]=true
	for p in provinces:
		for pair in [["siege","siege_owner"],["blockade","blockade_owner"]]:
			var enemy := int(p.get(str(pair[1]),-1))
			if int(p.get(str(pair[0]),0))>0 and enemy>=0 and enemy!=int(p.owner):
				result["%d|%d" % [mini(enemy,int(p.owner)),maxi(enemy,int(p.owner))]]=true
	return result

func _material_trade_context(use_current: bool=false) -> Dictionary:
	# Protect original reserves, next local work and already useful own transport.
	# This is a read-only plan; quotes must never advance production or funding.
	var catalog := _construction_catalog()
	var offers := {}
	var needs := {}
	var npc_needs := {}
	var demands: Array = []
	var blocked := _production_blocked()
	for p in provinces:
		var id := str(p.id)
		var tasks: Array = catalog.tasks[id]
		var next_need := _material_horizon(p,tasks,int(MATERIAL_TRADE_RULES.protected_local_work_months),blocked.has(id),use_current)
		var two_need := _material_horizon(p,tasks,int(MATERIAL_TRADE_RULES.own_demand_months),blocked.has(id),use_current)
		var stock := int(p.production.materials_u)
		offers[id]=maxi(0,stock-int(MATERIAL_TRADE_RULES.source_reserve_weights)*ProductionScript.weight_u(p)-next_need)
		needs[id]=maxi(0,two_need-stock)
		if not is_human_house(int(p.owner)): npc_needs[id]=int(needs[id])
		if int(needs[id])>0:
			var priority := 0
			var project_id := ProductionScript.MAX_SERIAL
			for task in tasks:
				priority=maxi(priority,int(task.priority))
				project_id=mini(project_id,int(task.id))
			demands.append({"province":id,"house":int(p.owner),"amount_u":int(needs[id]),"priority":priority,"project_id":project_id})
	var own_plan: Dictionary = MaterialTransportScript.plan(provinces,roads,demands,offers,calendar_index(),blocked)
	for flow in own_plan.flows:
		var source := str(flow.from)
		offers[source]=maxi(0,int(offers[source])-int(flow.amount_u))
	var funds := {}
	for hi in houses.size():
		var reserve := 0 if is_human_house(hi) else maxi(int(EconomyPlannerScript.RULES.minimum_military_reserve),NavalCampaignScript.military_reserve(self,hi))
		funds[str(hi)]=maxi(0,int(houses[hi].gold)-reserve)
	return {"offers":offers,"needs":needs,"npc_needs":npc_needs,"funds":funds,"blocked":blocked,"hostile_pairs":_material_trade_hostilities()}

func material_trade_preview(from_id: String, to_id: String, house_index: int = -1) -> Dictionary:
	var hi := player if house_index<0 else house_index
	return _material_trade_preview(from_id,to_id,hi,_material_trade_context())

func _material_trade_preview(from_id: String, to_id: String, hi: int, context: Dictionary, ignore_id: int = -1) -> Dictionary:
	var result := {"ok":false,"reason":"","from":from_id,"to":to_id,"seller":-1,"buyer":-1,"counterparty":-1,"lot_u":0,"lot_gold":0,"expires_month":calendar_index()+int(MaterialTradeScript.RULES.expiry_months),"counterparty_is_human":false}
	if hi<0 or hi>=houses.size() or game_over:
		result.reason="Kein handlungsfähiges Haus."; return result
	var source := province(from_id)
	var target := province(to_id)
	if source.is_empty() or target.is_empty() or from_id==to_id or not neighbours(from_id).has(to_id):
		result.reason="Handel benötigt zwei direkt landbenachbarte Regionen."; return result
	var seller := int(source.owner)
	var buyer := int(target.owner)
	result.seller=seller; result.buyer=buyer
	if seller==buyer or not hi in [seller,buyer]:
		result.reason="Eine eigene und eine fremde Grenzregion auswählen."; return result
	result.counterparty=buyer if hi==seller else seller
	result.counterparty_is_human=is_human_house(int(result.counterparty))
	var quote: Dictionary = MaterialTradeScript.quote(source,target)
	if quote.is_empty(): result.reason="Ungültiges Wirtschaftsgewicht."; return result
	result.lot_u=int(quote.lot_u); result.lot_gold=int(quote.lot_gold)
	var live := _material_trade_live()
	if ignore_id<0 and (trade_serial>=int(MaterialTradeScript.RULES.max_serial) or live.size()>=int(MaterialTradeScript.RULES.max_contracts)):
		result.reason="Die Handelsverwaltung ist ausgelastet."; return result
	for trade in live:
		if int(trade.id)==ignore_id: continue
		if str(trade.from)==from_id and str(trade.to)==to_id:
			result.reason="Für diese Richtung besteht bereits ein Vertrag oder Angebot."; return result
		if ignore_id<0 and str(trade.status)=="offered" and int(trade.proposer)==hi:
			result.reason="Zuerst das eigene offene Angebot klären."; return result
	for party in [seller,buyer]:
		if _material_trade_active_count(int(party),live)>=int(MaterialTradeScript.RULES.max_active_per_house):
			result.reason="Ein beteiligtes Haus hat bereits zwei aktive Verträge."; return result
	var pair := "%d|%d" % [mini(seller,buyer),maxi(seller,buyer)]
	if bool(context.hostile_pairs.get(pair,false)):
		result.reason="Feindliche Heere, Belagerung oder Blockade verhindern diesen Handel."; return result
	for id in [from_id,to_id]:
		if context.blocked.has(id): result.reason=str(context.blocked[id]); return result
	if int(context.offers.get(from_id,0))<int(result.lot_u):
		result.reason="Der Verkäufer benötigt seinen Vorrat noch für Reserve, eigene Bauten oder Lieferungen."; return result
	if ProductionScript.stock_capacity_u(target)-int(target.production.materials_u)<int(result.lot_u):
		result.reason="Im Ziellager ist keine vollständige Charge frei."; return result
	if int(context.funds.get(str(buyer),0))<int(result.lot_gold):
		result.reason="Dem Käufer fehlt verfügbares Gold; NPCs behalten ihre Militärreserve."; return result
	if not is_human_house(buyer) and int(context.needs.get(to_id,0))<int(result.lot_u):
		result.reason="Der NPC-Käufer benötigt diese Charge derzeit nicht für eine Baustelle."; return result
	result.ok=true
	return result

func offer_material_trade(from_id: String, to_id: String, house_index: int = -1) -> Dictionary:
	var hi := player if house_index<0 else house_index
	var preview := material_trade_preview(from_id,to_id,hi)
	if not bool(preview.ok): return _res(false,str(preview.reason))
	var accepted := not bool(preview.counterparty_is_human)
	trade_serial+=1
	material_trades=_material_trade_live().duplicate(true)
	material_trades.append({"id":trade_serial,"seller":int(preview.seller),"buyer":int(preview.buyer),"from":from_id,"to":to_id,"proposer":hi,
		"lot_u":int(preview.lot_u),"lot_gold":int(preview.lot_gold),"created_month":calendar_index(),"expires_month":int(preview.expires_month),
		"accepted_month":calendar_index() if accepted else -1,"last_delivery_month":-1,"delivered_lots":0,"status":"active" if accepted else "offered"})
	var message := "Baustoffvertrag geschlossen; bis zu drei bezahlte Chargen in sechs Monaten." if accepted else "Baustoffangebot gesendet; die Gegenseite muss zustimmen."
	_note_for_houses([int(preview.seller),int(preview.buyer)],message)
	return _res(true,message)

func _material_trade_find(id: int) -> Dictionary:
	for trade in material_trades:
		if int(trade.id)==id: return trade
	return {}

func accept_material_trade(id: int, house_index: int = -1) -> Dictionary:
	var hi := player if house_index<0 else house_index
	var trade := _material_trade_find(id)
	if trade.is_empty() or str(trade.status)!="offered" or hi==int(trade.proposer) or not hi in [int(trade.seller),int(trade.buyer)]:
		return _res(false,"Dieses Angebot kann nur die Gegenseite annehmen.")
	if calendar_index()>int(trade.expires_month): return _res(false,"Das Angebot ist abgelaufen.")
	if calendar_index()==int(trade.expires_month): return _res(false,"Es bleibt kein künftiger Liefermonat; bitte ein neues Angebot erstellen.")
	if int(province(str(trade.from)).get("owner",-1))!=int(trade.seller) or int(province(str(trade.to)).get("owner",-1))!=int(trade.buyer):
		return _res(false,"Ein beteiligter Ort hat inzwischen den Besitzer gewechselt.")
	var preview := _material_trade_preview(str(trade.from),str(trade.to),hi,_material_trade_context(),id)
	if not bool(preview.ok): return _res(false,str(preview.reason))
	# Historic expired contracts are valid on load, but must not turn the newly
	# accepted state into three persisted active contracts for one participant.
	material_trades=_material_trade_live().duplicate(true)
	trade=_material_trade_find(id)
	trade.status="active"
	trade.accepted_month=calendar_index()
	_note_for_houses([int(trade.seller),int(trade.buyer)],"Baustoffangebot angenommen; Lieferung frühestens im nächsten Monat.")
	return _res(true,"Baustoffangebot angenommen.")

func cancel_material_trade(id: int, house_index: int = -1) -> Dictionary:
	var hi := player if house_index<0 else house_index
	var trade := _material_trade_find(id)
	if game_over or trade.is_empty() or not hi in [int(trade.seller),int(trade.buyer)]:
		return _res(false,"Nur eine Vertragspartei darf diesen Handel beenden.")
	material_trades=material_trades.filter(func(item):return int(item.id)!=id)
	_note_for_houses([int(trade.seller),int(trade.buyer)],"Baustoffhandel beendet; bereits bezahlte Ware bleibt übergeben.")
	return _res(true,"Künftige Lieferungen beendet.")

func material_trade_options(region_id: String, house_index: int = -1) -> Array:
	var hi := player if house_index<0 else house_index
	if hi<0 or hi>=houses.size() or province(region_id).is_empty(): return []
	var context := _material_trade_context()
	var forecast: Dictionary = MaterialTradeScript.plan(provinces,material_trades,context.offers,context.funds,calendar_index()+1,_material_trade_blocks(context),context.hostile_pairs,adjacency,context.npc_needs)
	var rows: Array = []
	for trade in _material_trade_live():
		if not hi in [int(trade.seller),int(trade.buyer)] or not region_id in [str(trade.from),str(trade.to)]: continue
		var can_accept := str(trade.status)=="offered" and hi!=int(trade.proposer)
		var reason := ""
		if can_accept:
			if calendar_index()>=int(trade.expires_month):
				can_accept=false; reason="Es bleibt kein künftiger Liefermonat; bitte ein neues Angebot erstellen."
			else:
				var preview := _material_trade_preview(str(trade.from),str(trade.to),hi,context,int(trade.id))
				can_accept=bool(preview.ok); reason=str(preview.reason)
		elif str(trade.status)=="active":
			var ready: bool=forecast.deliveries.any(func(delivery):return int(delivery.trade_id)==int(trade.id))
			reason="Nach heutigem Stand lieferbar; erneute Prüfung am Monatswechsel." if ready else str(forecast.statuses.get(str(trade.id),"Die nächste Lieferung wird am Monatswechsel geprüft."))
		rows.append({"kind":"contract","contract":trade.duplicate(true),"can_accept":can_accept,"can_cancel":not game_over,"reason":reason})
	var region := province(region_id)
	for neighbor in neighbours(region_id):
		var other := province(str(neighbor))
		if other.is_empty() or int(other.owner)==int(region.owner) or not hi in [int(region.owner),int(other.owner)]: continue
		for ends in [[region_id,str(neighbor)],[str(neighbor),region_id]]:
			var duplicate := false
			for row in rows:
				if row.kind=="contract" and str(row.contract.from)==str(ends[0]) and str(row.contract.to)==str(ends[1]): duplicate=true
			if duplicate: continue
			var preview := _material_trade_preview(str(ends[0]),str(ends[1]),hi,context)
			rows.append({"kind":"offer","from":str(ends[0]),"to":str(ends[1]),"preview":preview})
	return rows

func _material_trade_blocks(context: Dictionary) -> Dictionary:
	var trade_blocks: Dictionary = context.blocked.duplicate(true)
	for trade in material_trades:
		if not is_human_house(int(trade.buyer)) and int(context.needs.get(str(trade.to),0))<int(trade.lot_u):
			trade_blocks["trade:%d" % int(trade.id)]="Die NPC-Baustelle benötigt derzeit keine vollständige Charge."
	return trade_blocks

func _tick_material_trade() -> void:
	if _material_trade_settled_month==calendar_index(): return
	_material_trade_settled_month=calendar_index()
	_last_material_trade={}
	if material_trades.is_empty(): return
	var context := _material_trade_context(true)
	var trade_blocks := _material_trade_blocks(context)
	var plan: Dictionary = MaterialTradeScript.plan(provinces,material_trades,context.offers,context.funds,calendar_index(),trade_blocks,context.hostile_pairs,adjacency,context.npc_needs)
	for id in plan.stock_deltas:
		var p := province(str(id))
		p.production.materials_u=int(p.production.materials_u)+int(plan.stock_deltas[id])
	for hi in plan.gold_deltas:
		houses[int(hi)].gold=int(houses[int(hi)].gold)+int(plan.gold_deltas[hi])
	var old: Array = material_trades
	material_trades=plan.contracts
	_last_material_trade=plan.duplicate(true)
	for delivery in plan.deliveries:
		var amount := str(float(delivery.amount_u)/ProductionScript.UNIT).replace(".",",")
		_note_for_houses([int(delivery.seller),int(delivery.buyer)],"Baustoffhandel: %s → %s · %s Baustoffe gegen %d Gold." % [str(province(str(delivery.from)).name),str(province(str(delivery.to)).name),amount,int(delivery.gold)])
	for trade in old:
		var exists := material_trades.any(func(item):return int(item.id)==int(trade.id))
		if not exists:
			_note_for_houses([int(trade.seller),int(trade.buyer)],"Baustoffvertrag abgeschlossen oder abgelaufen.")

func _run_ai_trade() -> void:
	var context := _material_trade_context()
	for buyer in houses.size():
		if is_human_house(buyer) or bool(houses[buyer].get("defeated",false)): continue
		if _material_trade_active_count(buyer,_material_trade_live())>=int(MaterialTradeScript.RULES.max_active_per_house): continue
		var best := {}
		var score := -INF
		for target in provinces:
			if int(target.owner)!=buyer or int(context.needs.get(str(target.id),0))<=0: continue
			for source_id in neighbours(str(target.id)):
				var source := province(str(source_id))
				if source.is_empty() or int(source.owner)==buyer or is_human_house(int(source.owner)): continue
				var preview := _material_trade_preview(str(source.id),str(target.id),buyer,context)
				if not bool(preview.ok): continue
				var value := float(context.needs[str(target.id)])/maxf(1.0,float(preview.lot_u))-float(preview.lot_gold)/1000.0
				var key := str(source.id)+"|"+str(target.id)
				if value>score or (is_equal_approx(value,score) and key<str(best.get("key","~"))):
					score=value; best={"from":str(source.id),"to":str(target.id),"key":key}
		if not best.is_empty(): offer_material_trade(str(best.from),str(best.to),buyer)

func _tick_regional_economy(transport_roads: Array) -> void:
	var blocked := _production_blocked()
	var catalog := _construction_catalog()
	var old_stocks := {}
	var ledger := {}
	var ids: Array=catalog.tasks.keys()
	ids.sort()
	for id in ids:
		var p := province(str(id))
		old_stocks[id]=int(p.production.materials_u)
		var legacy_work := false
		for road in transport_roads:
			if str(road.state)=="building" and road.get("construction",{}).is_empty() and id in [str(road.from),str(road.to)] and int(road.builder)==int(p.owner) and int(province(str(road.from)).owner)==int(road.builder) and int(province(str(road.to)).owner)==int(road.builder): legacy_work=true
		var available:=_industry_budget(str(id),0,blocked.has(id))
		var result: Dictionary=ProductionScript.plan_local(p,catalog.tasks[id],calendar_index(),blocked.has(id) or legacy_work,available)
		p.production={"materials_u":int(result.materials_u),"rate_carry":int(result.rate_carry)}
		for update in result.task_updates:
			var reference: Dictionary=catalog.references[str(update.token)]
			reference.work_done_u=int(update.work_done_u)
			reference.material_spent_u=int(update.material_spent_u)
		ledger[id]={"owner":int(p.owner),"before_u":int(old_stocks[id]),"produced_u":int(result.produced_u),"used_u":int(result.used_u),"wasted_u":int(result.wasted_u),"work_u":int(result.work_u),"production_work_u":int(result.production_work_u),"legacy_work_u":available if legacy_work and not blocked.has(id) else 0,"import_u":0,"export_u":0}
	# Eingetroffene Mengen werden erst nach sämtlicher örtlicher Arbeit gebucht.
	var offers := {}
	var demands: Array=[]
	catalog=_construction_catalog()
	for id in ids:
		var p := province(str(id))
		var next_need := _material_horizon(p,catalog.tasks[id],1,blocked.has(id))
		var two_month_need := _material_horizon(p,catalog.tasks[id],2,blocked.has(id))
		var priority := 0
		var project_id := ProductionScript.MAX_SERIAL
		for task in catalog.tasks[id]:
			priority=maxi(priority,int(task.priority))
			project_id=mini(project_id,int(task.id))
		var stock: int=p.production.materials_u
		offers[id]=maxi(0,stock-2*ProductionScript.weight_u(p)-next_need)
		var demand: int=maxi(0,two_month_need-stock)
		if demand>0: demands.append({"province":id,"house":int(p.owner),"amount_u":demand,"priority":priority,"project_id":project_id})
	var reserved:=CivicFreightScript.used_space(_last_provisioning.get("flows",[]))
	var transport: Dictionary=MaterialTransportScript.plan(provinces,transport_roads,demands,offers,calendar_index(),blocked,{},reserved)
	for id in transport.deltas:
		var delta: int=transport.deltas[id]
		var p := province(str(id))
		p.production.materials_u=int(p.production.materials_u)+delta
	for flow in transport.flows:
		ledger[str(flow.from)]["export_u"]+=int(flow.amount_u)
		ledger[str(flow.to)]["import_u"]+=int(flow.amount_u)
	for id in ids:
		var p := province(str(id))
		ledger[id]["after_u"]=int(p.production.materials_u)
		if not p.regional_project.is_empty() and int(p.regional_project.work_done_u)>=int(p.regional_project.work_total_u):
			var completed: Dictionary=p.regional_project.duplicate(true)
			p.regional_project={}
			_finish_regional_project(p,completed)
	for road in roads:
		var project: Dictionary=road.get("construction",{})
		if str(road.state)!="building" or project.is_empty(): continue
		var complete := true
		var months_left := 0
		for leg in project.legs:
			var remaining: int=int(leg.work_total_u)-int(leg.work_done_u)
			if remaining>0: complete=false
			months_left=maxi(months_left,ceili(float(remaining)/float(maxi(1,_industry_budget(str(leg.province))))))
		road.months=clampi(months_left,1,3) if not complete else 0
		if complete:
			road.state="complete"
			road.construction={}
			_note_for_house(int(road.builder),"Eine Straßenverbindung ist mit örtlichen Baustoffen und Arbeit fertiggestellt.")
	_last_production={"month_index":calendar_index(),"regions":ledger,"flows":transport.flows,"edges":transport.edges}

func _finish_regional_project(p: Dictionary, project: Dictionary) -> void:
	var hi: int=project.builder
	var kind: String=project.kind
	if int(p.owner)!=hi: return
	if kind=="develop":
		var capacity := region_capacity(p)
		# Ereignisse dürfen die während des Baus erhaltene Entwicklung nicht verlieren.
		if int(p.dev)<10: p.dev=int(p.dev)+1
		p.levy=maxi(int(p.levy),mini(int(capacity.maximum),int(p.levy)+int(capacity.develop)))
	elif kind in ["depot","irrigation_works"]:
		p.logistics_sites[kind]=1
	else:
		var level: int=p.buildings.get(kind,0)
		if level>=int(project.target_level): return
		var effects: Array=[{"source":"Herrschaft","target":"Herrschaft","state":"provinces[%s].buildings.%s" % [p.id,kind],"kind":"building","house":hi,"province":p.id,"building":kind,"amount":int(project.target_level)-level,"reason":"Bauvorhaben fertig"}]
		if kind=="barracks": effects.append({"edge":"H5","source":"Herrschaft","target":"Krieg","state":"provinces[%s].levy" % p.id,"kind":"levy","house":hi,"province":p.id,"amount":maxi(1,roundi((60+level*35)*float(p.get("economic_share",1.0)))),"reason":"Kaserne"})
		elif kind=="walls": effects.append({"edge":"H5","source":"Herrschaft","target":"Krieg","state":"provinces[%s].defense" % p.id,"kind":"defense","house":hi,"province":p.id,"amount":10+level*5,"reason":"Mauern"})
		_resolve(effects)
	_note_for_house(hi,"%s in %s fertiggestellt." % [_construction_name(kind),p.name])

func construction_sites() -> Array:
	var result: Array=[]
	var blocked := _production_blocked()
	for p in provinces:
		var project: Dictionary=p.regional_project
		if project.is_empty(): continue
		result.append({"id":int(project.id),"province":str(p.id),"kind":str(project.kind),"name":_construction_name(str(project.kind)),"owner":int(p.owner),"priority":int(project.priority),"progress":float(project.work_done_u)/float(project.work_total_u),"material_progress":float(project.material_spent_u)/float(project.material_total_u),"blocked":blocked.has(str(p.id)),"from":"","to":""})
	for road in roads:
		var project: Dictionary=road.get("construction",{})
		if project.is_empty(): continue
		var work := 0
		var done := 0
		var material := 0
		var spent := 0
		for leg in project.legs:
			work+=int(leg.work_total_u); done+=int(leg.work_done_u); material+=int(leg.material_total_u); spent+=int(leg.material_spent_u)
		result.append({"id":int(project.id),"province":str(road.from),"kind":"road","name":"Straße","owner":int(road.builder),"priority":int(project.priority),"progress":float(done)/float(work),"material_progress":float(spent)/float(material),"blocked":blocked.has(str(road.from)) or blocked.has(str(road.to)),"from":str(road.from),"to":str(road.to)})
	result.sort_custom(func(a,b):return int(a.id)<int(b.id))
	return result

func regional_production_report(house_index: int = -1) -> Dictionary:
	var hi: int=player if house_index<0 else house_index
	var result := {"regions":{},"roads":[],"flows":[],"ledger":{},"sites":[]}
	if hi<0 or hi>=houses.size(): return result
	var blocked := _production_blocked()
	var catalog := _construction_catalog()
	for p in provinces:
		if int(p.owner)!=hi: continue
		var id := str(p.id)
		var available:int=_industry_budget(id,1,blocked.has(id))
		var rate: int=ProductionScript.mul_div_floor(available,ProductionScript.yield_numerator(p),32)
		result.regions[id]={"materials_u":int(p.production.materials_u),"storage_capacity_u":ProductionScript.stock_capacity_u(p),"production_per_month_u":rate,"labor_capacity_u":available,"project":p.regional_project.duplicate(true),"tasks":catalog.tasks[id].duplicate(true),"blocked_reason":str(blocked.get(id,"")),"depot":int(p.logistics_sites.depot)}
		if _last_production.get("regions",{}).has(id) and int(_last_production.regions[id].owner)==hi: result.ledger[id]=_last_production.regions[id].duplicate(true)
	for road in roads:
		if int(province(str(road.from)).owner)==hi and int(province(str(road.to)).owner)==hi: result.roads.append(road.duplicate(true))
	for flow in _last_production.get("flows",[]):
		if int(province(str(flow.from)).get("owner",-1))==hi: result.flows.append(flow.duplicate(true))
	for site in construction_sites():
		if int(site.owner)==hi: result.sites.append(site)
	return result

func _run_ai_economy() -> void:
	for hi in houses.size():
		if is_human_house(hi) or int(_last_economy_month.get(hi,-1))==calendar_index(): continue
		var order: Dictionary=EconomyPlannerScript.next_order(self,hi)
		if order.is_empty(): continue
		var before: int=houses[hi].gold
		var result := {"ok":false}
		match str(order.get("id","")):
			"province_focus": result=set_province_focus(str(order.get("province","")),str(order.get("focus","")),hi)
			"research": result=start_research(str(order.get("innovation","")),hi)
			"road": result=build_road(str(order.get("province","")),str(order.get("to","")),hi)
			"build": result=build(str(order.get("province","")),str(order.get("key","")),hi)
			"develop": result=develop(str(order.get("province","")),hi)
		if not bool(result.ok): continue
		_last_economy_month[hi]=calendar_index()
		_last_economy_orders[hi]={"month_index":calendar_index(),"intent":order.duplicate(true),"gold_before":before,"gold_after":int(houses[hi].gold)}
		if str(order.id)=="research": _note_for_house(hi,str(result.get("msg","Forschung begonnen.")))

func can_develop(id: String, house_index: int = -1) -> bool:
	return bool(regional_project_preview(id,"develop",house_index).ok)

func develop(id: String, house_index: int = -1) -> Dictionary:
	return start_regional_project(id,"develop",house_index)

func can_recruit(id: String) -> bool:
	var p := province(id)
	return not p.is_empty() and int(p["owner"]) == player and int(p["levy"]) < int(region_capacity(p).maximum) and int(house()["gold"]) >= int(region_capacity(p).recruit_cost)

func recruit(id: String) -> Dictionary:
	if not can_recruit(id):
		return _res(false, "Werbung nicht möglich: eigenes Land, freie Aufgebotskapazität und genügend Gold erforderlich.")
	var p := province(id)
	var capacity := region_capacity(p)
	house()["gold"] = int(house()["gold"]) - int(capacity.recruit_cost)
	var before := int(p["levy"])
	p["levy"] = mini(int(capacity.maximum), before + int(capacity.recruit))
	note("In %s werden %d Mann angeworben." % [p["name"], maxi(0, int(p["levy"]) - before)])
	return _res(true, "Truppen verstärkt.")

func attack_preview(id: String, house_index: int = -1) -> Dictionary:
	return FieldBattleRulesScript.assault_preview(self,id,player if house_index==-1 else house_index)

func relief_preview(id: String, house_index: int = -1) -> Dictionary:
	return FieldBattleRulesScript.relief_preview(self,id,player if house_index==-1 else house_index)

func can_attack(id: String, house_index: int = -1) -> bool:
	return bool(attack_preview(id,house_index).ok)

func attack_in_range(id: String, house_index: int = -1) -> bool:
	var hi := player if house_index==-1 else house_index
	if hi<0 or hi>=houses.size(): return false
	var p := province(id)
	var army := army_for(hi)
	if p.is_empty() or int(p.owner)==hi or army.is_empty(): return false
	if int(army.get("strength",0))<=0 or int(army.get("morale",0))<=0: return false
	var origin := str(army.get("province",""))
	return origin==id or neighbours(origin).has(id)

func attack(id: String, house_index: int = -1) -> Dictionary:
	var preview := attack_preview(id,house_index)
	if not bool(preview.ok): return _res(false,str(preview.reason))
	return _resolve_field_battle(preview)

func relieve(id: String, house_index: int = -1) -> Dictionary:
	var preview := relief_preview(id,house_index)
	if not bool(preview.ok): return _res(false,str(preview.reason))
	return _resolve_field_battle(preview)

func _battle_units(hi: int, ids: Array) -> Array:
	var units: Array = []
	for army in houses[hi].get("armies",[]):
		if ids.has(int(army.get("id",-1))): units.append(army)
	return units

func _apply_battle_losses(units: Array, fraction: float, winner: bool) -> int:
	var losses := 0
	for row in FieldBattleRulesScript.loss_plan(units,fraction,winner):
		for army in units:
			if int(army.id)!=int(row.id): continue
			army.strength = int(row.remaining)
			losses += int(row.loss)
			if int(army.strength)>0:
				army.morale = mini(100,int(army.get("morale",0))+int(FieldBattleRulesScript.RULES.winner_morale_gain)) if winner else maxi(int(FieldBattleRulesScript.RULES.loser_minimum_morale),int(army.get("morale",0))-int(FieldBattleRulesScript.RULES.loser_morale_loss))
	return losses

func _retreat_battle_group(hi: int, origin: String, units: Array) -> Dictionary:
	var survivors: Array = []
	for army in units:
		if int(army.get("strength",0))>0: survivors.append(army)
	if survivors.is_empty(): return {}
	var plan: Dictionary = FieldBattleRulesScript.retreat_plan(self,hi,origin,survivors)
	plan["house"] = hi
	plan["strength"] = 0
	for army in survivors: plan.strength += int(army.strength)
	if str(plan.kind)=="surrender":
		for army in survivors: army.strength=0
	else:
		if str(plan.kind)=="sea":
			# Pin the actual escort before ending its blockade changes station.
			var escort: Dictionary = {}
			escort = houses[hi].fleets[int(plan.fleet_index)]
			if bool(plan.cancel_blockade): _release_blockade(province(origin))
			escort.province = str(plan.to)
			escort.station = str(plan.to)
			escort.last_naval_month = _now()
		for army in survivors:
			army.province = str(plan.to)
			army.last_siege_month = _now()
	_end_unsupported_siege(origin,hi)
	return plan

func _resolve_field_battle(preview: Dictionary) -> Dictionary:
	var hi := int(preview.attacker_house)
	var enemy := int(preview.defender_house)
	var target := province(str(preview.target))
	var attacker := army_for(hi)
	var origin := str(attacker.province)
	var defenders := _battle_units(enemy,preview.defender_army_ids)
	houses[hi].gold = int(houses[hi].gold)-int(preview.cost)
	attacker.last_siege_month = _now()
	var roll := randf_range(float(FieldBattleRulesScript.RULES.attack_roll_min),float(FieldBattleRulesScript.RULES.attack_roll_max))
	if attack_roll_override>=0.0: roll=attack_roll_override
	var won := float(preview.attack_power)*roll*float(preview.naval_bonus)>float(preview.defense)
	var attacker_loss := float(FieldBattleRulesScript.RULES.attack_win_attacker_loss if won else FieldBattleRulesScript.RULES.attack_loss_attacker_loss)
	var defender_loss := float(FieldBattleRulesScript.RULES.attack_win_defender_loss if won else FieldBattleRulesScript.RULES.attack_loss_defender_loss)
	var own_lost := _apply_battle_losses([attacker],attacker_loss,won)
	var enemy_lost := _apply_battle_losses(defenders,defender_loss,not won)
	var retreats: Array = []
	var actor_retreat: Dictionary = {}
	if won:
		var enemy_retreat := _retreat_battle_group(enemy,str(target.id),defenders)
		if not enemy_retreat.is_empty(): retreats.append(enemy_retreat)
		attacker.province = str(target.id)
		_end_unsupported_siege(origin,hi)
		if str(preview.kind)=="assault":
			# Assault retains its existing 60% garrison/development effects;
			# siege-specific building damage belongs to the siege capture path.
			_capture_province(str(target.id),hi,false,false)
			houses[hi].prestige = int(houses[hi].prestige)+15
	else:
		if str(preview.kind)=="assault":
			var fraction := minf(float(FieldBattleRulesScript.RULES.max_garrison_loss_fraction),float(FieldBattleRulesScript.RULES.max_garrison_loss_fraction)*float(preview.attack_power)*float(preview.naval_bonus)/maxf(1.0,float(preview.defense)))
			target.levy = maxi(0,int(target.levy)-floori(int(target.levy)*fraction))
		# A sortie from home remains at its real origin; a defeated landing
		# must use an actual retreat, never a teleport to the capital.
		if int(province(origin).get("owner",-1))!=hi:
			actor_retreat = _retreat_battle_group(hi,origin,[attacker])
			if not actor_retreat.is_empty(): retreats.append(actor_retreat)
	_remove_empty_armies(hi)
	_remove_empty_armies(enemy)
	var besieger := int(target.get("siege_owner",-1))
	if besieger>=0: _end_unsupported_siege(str(target.id),besieger)
	var kind := "Sturm" if str(preview.kind)=="assault" else "Entsatz"
	var msg := "%s bei %s: %s. Eigene Verluste %d, gegnerische Feldverluste %d." % [kind,str(target.name),"Sieg" if won else "Niederlage",own_lost,enemy_lost]
	for retreat in retreats:
		if str(retreat.kind)=="surrender":
			msg += " %s: %d Überlebende ohne Ausweg aufgegeben." % [str(houses[int(retreat.house)].name),int(retreat.strength)]
		else:
			msg += " %s zieht nach %s zurück." % [str(houses[int(retreat.house)].name),str(province(str(retreat.to)).name)]
	_note_for_houses([hi,enemy],msg)
	var result := _res(true,msg)
	result["won"] = won
	result["retreat"] = actor_retreat.duplicate(true)
	result["retreats"] = retreats.duplicate(true)
	return result

func army_recovery_preview(location: String, house_index: int = -1) -> Dictionary:
	return ArmyRecoveryScript.preview(self,location,house_index)

func recover_army(location: String, house_index: int = -1) -> Dictionary:
	var preview := army_recovery_preview(location,house_index)
	if not bool(preview.ok): return _res(false,str(preview.reason))
	var hi := player if house_index==-1 else house_index
	var army := army_for(hi)
	houses[hi].gold = int(houses[hi].gold)-int(preview.cost)
	province(location).levy = int(preview.levy_after)
	army.strength = int(preview.new_strength)
	army.morale = int(preview.new_morale)
	army.upkeep = int(preview.upkeep_after)
	army.last_siege_month = _now()
	var msg := "Feldlager %s: +%d Soldaten, Moral %d%%, %d Gold. Jahresunterhalt des Hauses: %d." % [str(province(location).name),int(preview.added),int(preview.new_morale),int(preview.cost),int(preview.house_upkeep_after)]
	_note_for_house(hi,msg)
	return _res(true,msg)

func disband_preview(location: String, house_index: int = -1) -> Dictionary:
	return ArmyRecoveryScript.disband_preview(self,location,house_index)

func disband_army(location: String, army_id: int, house_index: int = -1) -> Dictionary:
	var preview := disband_preview(location,house_index)
	if not bool(preview.ok): return _res(false,str(preview.reason))
	if army_id!=int(preview.army_id): return _res(false,"Die bestätigte Armee ist nicht mehr ausgewählt.")
	var hi := player if house_index==-1 else house_index
	var kept: Array = []
	for army in houses[hi].armies:
		if int(army.get("id",-1))!=army_id: kept.append(army)
	houses[hi].armies = kept
	_end_unsupported_siege(location,hi)
	var msg := "Feldarmee %d in %s aufgelöst; keine Erstattung." % [army_id,str(province(location).name)]
	_note_for_house(hi,msg)
	return _res(true,msg)

func can_court() -> bool:
	return int(house()["gold"]) >= 40

func court() -> Dictionary:
	if not can_court():
		return _res(false, "Hof halten kostet 40 Gold.")
	house()["gold"] = int(house()["gold"]) - 40
	house()["prestige"] = int(house()["prestige"]) + 12
	note("Der Hof gibt sich prächtig (+12 Prestige).")
	return _res(true, "Prestige gewonnen.")

# --- Hofpracht und Reliquien ---------------------------------------------

func court_grandeur(house_index: int = -1) -> int:
	var hi: int = player if house_index < 0 else house_index
	if hi < 0 or hi >= houses.size():
		return 0
	return clampi(int((houses[hi].get("court", {}) as Dictionary).get("grandeur", 0)), 0, 100)

func court_relics(house_index: int = -1) -> Array:
	var hi: int = player if house_index < 0 else house_index
	if hi < 0 or hi >= houses.size():
		return []
	var c: Dictionary = houses[hi].get("court", {})
	var raw = c.get("relics", [])
	return raw.duplicate() if raw is Array else []

func has_relic(relic_id: String, house_index: int = -1) -> bool:
	return court_relics(house_index).has(relic_id)

func court_hall_level(house_index: int = -1) -> int:
	var hi: int = player if house_index < 0 else house_index
	if hi < 0 or hi >= houses.size():
		return 0
	return clampi(int((houses[hi].get("court", {}) as Dictionary).get("hall", 0)), 0, COURT_MAX_HALL)

func court_hall_cost(house_index: int = -1) -> int:
	var level := court_hall_level(house_index)
	if level >= COURT_MAX_HALL:
		return 0
	return int(COURT_HALL_COSTS[level])

func court_hall_prestige_cost(house_index: int = -1) -> int:
	var level := court_hall_level(house_index)
	if level >= COURT_MAX_HALL:
		return 0
	return int(COURT_HALL_PRESTIGE[level])

func court_amenities(house_index: int = -1) -> Dictionary:
	var hi: int = player if house_index < 0 else house_index
	if hi < 0 or hi >= houses.size():
		return {}
	var c: Dictionary = houses[hi].get("court", {})
	var raw = c.get("amenities", {})
	var out: Dictionary = {}
	for key in COURT_AMENITY_ORDER:
		out[key] = clampi(int((raw as Dictionary).get(key, 0)) if raw is Dictionary else 0, 0, COURT_AMENITY_MAX)
	return out

func court_amenity_level(amenity_id: String, house_index: int = -1) -> int:
	return int(court_amenities(house_index).get(amenity_id, 0))

func court_amenity_total(house_index: int = -1) -> int:
	var total := 0
	for key in COURT_AMENITY_ORDER:
		total += court_amenity_level(str(key), house_index)
	return total

func court_amenity_upkeep(house_index: int = -1) -> int:
	return court_amenity_total(house_index) * COURT_AMENITY_UPKEEP

func court_amenity_cost(amenity_id: String, house_index: int = -1) -> int:
	if not COURT_AMENITY_ORDER.has(amenity_id):
		return 0
	var level := court_amenity_level(amenity_id, house_index)
	if level >= COURT_AMENITY_MAX:
		return 0
	return int(COURT_AMENITY_COSTS[level])

func court_expected_grandeur(house_index: int = -1) -> int:
	var hi: int = player if house_index < 0 else house_index
	if hi < 0 or hi >= houses.size():
		return 0
	var owned_count := owned_capacity(hi)
	var legitimacy: int = clampi(int(houses[hi].get("legitimacy", 50)), 0, 100)
	return clampi(COURT_EXPECTATION_BASE + roundi(owned_count * COURT_EXPECTATION_PROVINCE) + int(legitimacy / COURT_EXPECTATION_LEGITIMACY_DIV), 0, 100)

func court_expectation_delta(house_index: int = -1) -> int:
	return court_grandeur(house_index) - court_expected_grandeur(house_index)

func court_expectation_effect(house_index: int = -1) -> Dictionary:
	var delta := court_expectation_delta(house_index)
	var magnitude := mini(5, 1 + int(absi(delta) / 15))
	return {
		"delta": delta,
		"prestige": magnitude if delta >= 0 else -magnitude,
		"opinion": 1 if delta >= 0 else -1,
	}

func court_amenity_info(amenity_id: String, house_index: int = -1) -> Dictionary:
	if not COURT_AMENITY_DEFS.has(amenity_id):
		return {}
	var def: Dictionary = COURT_AMENITY_DEFS[amenity_id]
	var level := court_amenity_level(amenity_id, house_index)
	var cost := court_amenity_cost(amenity_id, house_index)
	var maxed := level >= COURT_AMENITY_MAX
	return {
		"id": amenity_id, "name": str(def["name"]), "effect": str(def["effect"]),
		"level": level, "max": COURT_AMENITY_MAX, "cost": cost,
		"upkeep": COURT_AMENITY_UPKEEP, "maxed": maxed,
		"button_text": "Maximal" if maxed else "Ausbauen · %d G" % cost,
		"can_upgrade": not maxed and can_upgrade_court_amenity(amenity_id, house_index),
	}

func court_prestige_gain(house_index: int = -1) -> int:
	return int(court_grandeur(house_index) / 25)

func court_opinion_gain(house_index: int = -1) -> int:
	var g := court_grandeur(house_index)
	if g >= 80:
		return 2
	if g >= 60:
		return 1
	return 0

func relic_info(relic_id: String, house_index: int = -1) -> Dictionary:
	if not RELIC_DEFS.has(relic_id):
		return {}
	var d: Dictionary = RELIC_DEFS[relic_id]
	return {
		"id": relic_id, "name": str(d["name"]), "effect": str(d["effect"]),
		"icon": "relic_%s" % relic_id,
		"cost_gold": int(d["cost_gold"]), "cost_prestige": int(d["cost_prestige"]),
		"owned": has_relic(relic_id, house_index),
		"can_forge": can_forge_relic(relic_id, house_index),
	}

func _relic_reason(relic_id: String, hi: int) -> String:
	if hi < 0 or hi >= houses.size():
		return "Ungültiges Haus."
	if not RELIC_DEFS.has(relic_id):
		return "Unbekannte Reliquie."
	var h: Dictionary = houses[hi]
	if has_relic(relic_id, hi):
		return "Diese Reliquie ist bereits im Besitz."
	var d: Dictionary = RELIC_DEFS[relic_id]
	if int(h.get("gold", 0)) < int(d["cost_gold"]):
		return "Zu wenig Gold (%d benötigt)." % int(d["cost_gold"])
	if int(h.get("prestige", 0)) < int(d["cost_prestige"]):
		return "Zu wenig Prestige (%d benötigt)." % int(d["cost_prestige"])
	var edge: String = str(RELIC_EDGES.get(relic_id, ""))
	if edge != "" and bool(disabled_edges.get(edge, false)):
		return "Die Reliquienkante %s ist deaktiviert." % edge
	if relic_id == "crown" and int(h.get("legitimacy", 0)) >= 100:
		return "Die Legitimität ist bereits am Maximum."
	if relic_id == "seal" and int((h.get("council_effects", {}) as Dictionary).get("intrigue", 0)) >= 10:
		return "Der Intrigenbonus ist bereits am Maximum."
	if relic_id == "blade":
		var capital := province(str(h.get("capital", "")))
		if capital.is_empty():
			return "Keine Hauptstadt für das Aufgebot."
		if int(capital.get("levy", 0)) >= 4000:
			return "Das Aufgebot der Hauptstadt ist bereits am Maximum."
	return ""

func can_forge_relic(relic_id: String, house_index: int = -1) -> bool:
	var hi: int = player if house_index < 0 else house_index
	return _relic_reason(relic_id, hi) == ""

func forge_relic(relic_id: String, house_index: int = -1) -> Dictionary:
	var hi: int = player if house_index < 0 else house_index
	var reason := _relic_reason(relic_id, hi)
	if reason != "":
		return _res(false, "Reliquie nicht schmiedbar: " + reason)
	var h: Dictionary = houses[hi]
	var d: Dictionary = RELIC_DEFS[relic_id]
	var edge: String = str(RELIC_EDGES[relic_id])
	var effects: Array = [
		{"edge": "", "source": "Hof", "target": "Herrschaft",
			"state": "houses[%d].gold" % hi, "kind": "gold", "house": hi,
			"amount": -int(d["cost_gold"]), "reason": "Reliquie %s" % str(d["name"])},
		{"edge": "", "source": "Hof", "target": "Herrschaft",
			"state": "houses[%d].prestige" % hi, "kind": "prestige", "house": hi,
			"amount": -int(d["cost_prestige"]), "reason": "Reliquie %s" % str(d["name"])},
	]
	match relic_id:
		"crown":
			effects.append({"edge": edge, "source": "Hof", "target": "Herrschaft",
				"state": "houses[%d].legitimacy" % hi, "kind": "legitimacy", "house": hi,
				"amount": 10, "reason": "Krone der Ahnen"})
		"blade":
			var capital := province(str(h.get("capital", "")))
			effects.append({"edge": edge, "source": "Hof", "target": "Krieg",
				"state": "provinces[%s].levy" % str(capital["id"]), "kind": "levy",
				"province": str(capital["id"]), "house": hi, "amount": 80,
				"reason": "Klinge des ersten Königs"})
		"seal":
			effects.append({"edge": edge, "source": "Hof", "target": "Intrige",
				"state": "houses[%d].council_effects.intrigue" % hi, "kind": "council_intrigue",
				"house": hi, "amount": 2, "reason": "Siegel des Schattenrats"})
	effects.append({"edge": edge, "source": "Hof", "target": "Hof",
		"state": "houses[%d].court.grandeur" % hi, "kind": "court_grandeur", "house": hi,
		"amount": COURT_GRANDEUR_RELIC, "reason": "Reliquie %s" % str(d["name"])})
	var applied := _resolve(effects)
	if applied.is_empty():
		return _res(false, "Reliquie konnte nicht gebucht werden.")
	var c: Dictionary = h["court"]
	var relics: Array = c.get("relics", [])
	relics.append(relic_id)
	c["relics"] = relics
	_normalize_court(h)
	_refresh_faith_power(hi)
	if hi == player:
		note("%s wird in die Hofhalle überführt (+%d Hofpracht)." % [str(d["name"]), COURT_GRANDEUR_RELIC])
	return _res(true, "%s erworben." % str(d["name"]))

func _hall_reason(hi: int) -> String:
	if hi < 0 or hi >= houses.size():
		return "Ungültiges Haus."
	var level := court_hall_level(hi)
	if level >= COURT_MAX_HALL:
		return "Die Hofhalle ist bereits vollendet."
	var h: Dictionary = houses[hi]
	var cost: int = int(COURT_HALL_COSTS[level])
	var prestige_cost: int = int(COURT_HALL_PRESTIGE[level])
	if int(h.get("gold", 0)) < cost:
		return "Zu wenig Gold (%d benötigt)." % cost
	if int(h.get("prestige", 0)) < prestige_cost:
		return "Zu wenig Prestige (%d benötigt)." % prestige_cost
	if bool(disabled_edges.get("R4", false)):
		return "Die Hofkante R4 ist deaktiviert."
	return ""

func can_upgrade_court_hall(house_index: int = -1) -> bool:
	var hi: int = player if house_index < 0 else house_index
	return _hall_reason(hi) == ""

func upgrade_court_hall(house_index: int = -1) -> Dictionary:
	var hi: int = player if house_index < 0 else house_index
	var reason := _hall_reason(hi)
	if reason != "":
		return _res(false, "Hofhalle nicht ausbaubar: " + reason)
	var h: Dictionary = houses[hi]
	var level := court_hall_level(hi)
	var cost: int = int(COURT_HALL_COSTS[level])
	var prestige_cost: int = int(COURT_HALL_PRESTIGE[level])
	var applied := _resolve([
		{"edge": "", "source": "Hof", "target": "Herrschaft",
			"state": "houses[%d].gold" % hi, "kind": "gold", "house": hi,
			"amount": -cost, "reason": "Hofhalle Stufe %d" % (level + 1)},
		{"edge": "", "source": "Hof", "target": "Herrschaft",
			"state": "houses[%d].prestige" % hi, "kind": "prestige", "house": hi,
			"amount": -prestige_cost, "reason": "Hofhalle Stufe %d" % (level + 1)},
		{"edge": "R4", "source": "Hof", "target": "Hof",
			"state": "houses[%d].court.grandeur" % hi, "kind": "court_grandeur", "house": hi,
			"amount": COURT_GRANDEUR_HALL, "reason": "Hofhalle Stufe %d" % (level + 1)},
	])
	if applied.is_empty():
		return _res(false, "Hofhalle konnte nicht gebucht werden.")
	var c: Dictionary = h["court"]
	c["hall"] = level + 1
	_normalize_court(h)
	if hi == player:
		note("Die Hofhalle erreicht Stufe %d (+%d Hofpracht)." % [level + 1, COURT_GRANDEUR_HALL])
	return _res(true, "Hofhalle ausgebaut.")

func _apply_court_prestige(i: int) -> void:
	var amount := court_prestige_gain(i)
	if amount <= 0:
		return
	_resolve([{"edge": "R5", "source": "Hof", "target": "Herrschaft",
		"state": "houses[%d].prestige" % i, "kind": "prestige", "house": i,
		"amount": amount, "reason": "Hofpracht"}])

func _apply_court_opinion(i: int) -> void:
	var amount := court_opinion_gain(i)
	if amount <= 0:
		return
	for vi in houses[i].get("vassals", []).size():
		_resolve([{"edge": "R6", "source": "Hof", "target": "Vasall",
			"state": "houses[%d].vassals[%d].opinion" % [i, vi], "kind": "vassal_opinion",
			"house": i, "index": vi, "amount": amount, "reason": "Hofpracht"}])

func _apply_court_amenities(i: int) -> void:
	var upkeep := court_amenity_upkeep(i)
	if upkeep <= 0:
		return
	_resolve([{"edge": "R7", "source": "Hof", "target": "Herrschaft",
		"state": "houses[%d].gold" % i, "kind": "gold", "house": i,
		"amount": -upkeep, "reason": "Hofausstattung Unterhalt"}])

func _apply_court_expectation(i: int) -> void:
	var effect: Dictionary = court_expectation_effect(i)
	var effects: Array = []
	var prestige_amount := int(effect.get("prestige", 0))
	if prestige_amount != 0:
		effects.append({"edge": "R8", "source": "Hof", "target": "Herrschaft",
			"state": "houses[%d].prestige" % i, "kind": "prestige", "house": i,
			"amount": prestige_amount, "reason": "Hofpracht-Erwartung"})
	var opinion_amount := int(effect.get("opinion", 0))
	if opinion_amount != 0:
		for vi in houses[i].get("vassals", []).size():
			effects.append({"edge": "R8", "source": "Hof", "target": "Vasall",
				"state": "houses[%d].vassals[%d].opinion" % [i, vi], "kind": "vassal_opinion",
				"house": i, "index": vi, "amount": opinion_amount,
				"reason": "Hofpracht-Erwartung"})
	if not effects.is_empty():
		_resolve(effects)

func _amenity_reason(amenity_id: String, house_index: int) -> String:
	if house_index < 0 or house_index >= houses.size():
		return "Ungültiges Haus."
	if not COURT_AMENITY_ORDER.has(amenity_id):
		return "Unbekannte Hofausstattung."
	var level := court_amenity_level(amenity_id, house_index)
	if level >= COURT_AMENITY_MAX:
		return "Diese Ausstattung ist bereits vollendet."
	var cost := court_amenity_cost(amenity_id, house_index)
	if int(houses[house_index].get("gold", 0)) < cost:
		return "Zu wenig Gold (%d benötigt)." % cost
	if bool(disabled_edges.get("R7", false)):
		return "Die Hofkante R7 ist deaktiviert."
	if amenity_id == "retinue" and str(houses[house_index].get("capital", "")) == "":
		return "Keine Hauptstadt für das Gefolge."
	return ""

func can_upgrade_court_amenity(amenity_id: String, house_index: int = -1) -> bool:
	var hi: int = player if house_index < 0 else house_index
	return _amenity_reason(amenity_id, hi) == ""

func upgrade_court_amenity(amenity_id: String, house_index: int = -1) -> Dictionary:
	var hi: int = player if house_index < 0 else house_index
	var reason := _amenity_reason(amenity_id, hi)
	if reason != "":
		return _res(false, "Hofausstattung nicht ausbaubar: " + reason)
	var h: Dictionary = houses[hi]
	var level := court_amenity_level(amenity_id, hi)
	var cost := court_amenity_cost(amenity_id, hi)
	var def: Dictionary = COURT_AMENITY_DEFS[amenity_id]
	var effects: Array = [
		{"edge": "R7", "source": "Hof", "target": "Herrschaft",
			"state": "houses[%d].gold" % hi, "kind": "gold", "house": hi,
			"amount": -cost, "reason": "Hofausstattung %s" % str(def["name"])},
		{"edge": "R7", "source": "Hof", "target": "Hof",
			"state": "houses[%d].court.grandeur" % hi, "kind": "court_grandeur", "house": hi,
			"amount": COURT_AMENITY_GRANDEUR, "reason": "Hofausstattung %s" % str(def["name"])},
	]
	match amenity_id:
		"table":
			for vi in h.get("vassals", []).size():
				effects.append({"edge": "R7", "source": "Hof", "target": "Vasall",
					"state": "houses[%d].vassals[%d].opinion" % [hi, vi], "kind": "vassal_opinion",
					"house": hi, "index": vi, "amount": 2,
					"reason": "Tafel"})
		"chambers":
			effects.append({"edge": "R7", "source": "Hof", "target": "Herrschaft",
				"state": "houses[%d].ruler.diplomacy" % hi, "kind": "ruler_stat", "house": hi,
				"stat": "diplomacy", "amount": 1, "reason": "Gemächer"})
		"retinue":
			var capital := province(str(h.get("capital", "")))
			effects.append({"edge": "R7", "source": "Hof", "target": "Krieg",
				"state": "provinces[%s].levy" % str(capital["id"]), "kind": "levy",
				"province": str(capital["id"]), "house": hi, "amount": 40,
				"reason": "Gefolge"})
	var applied := _resolve(effects)
	if applied.is_empty():
		return _res(false, "Hofausstattung konnte nicht gebucht werden.")
	var c: Dictionary = h["court"]
	var amenities: Dictionary = c.get("amenities", {}).duplicate(true)
	amenities[amenity_id] = level + 1
	c["amenities"] = amenities
	_normalize_court(h)
	if hi == player:
		note("%s erreicht Stufe %d (+%d Hofpracht)." % [str(def["name"]), level + 1, COURT_AMENITY_GRANDEUR])
	return _res(true, "%s ausgebaut." % str(def["name"]))

func _ai_court(house_index: int) -> void:
	var h: Dictionary = houses[house_index]
	if int(h.get("gold", 0)) < 100 or int(h.get("prestige", 0)) < 8:
		return
	if court_grandeur(house_index) < court_expected_grandeur(house_index) and _ai_upgrade_amenity(house_index):
		return
	var preferred: Array = ["crown", "blade", "seal"]
	if int(h["ruler"].get("martial", 0)) > int(h["ruler"].get("diplomacy", 0)):
		preferred = ["blade", "crown", "seal"]
	elif int(h["ruler"].get("intrigue", 0)) > int(h["ruler"].get("stewardship", 0)):
		preferred = ["seal", "crown", "blade"]
	for relic_id in preferred:
		var info: Dictionary = RELIC_DEFS[relic_id]
		if can_forge_relic(str(relic_id), house_index) and int(h["gold"]) > int(info["cost_gold"]) + 80:
			forge_relic(str(relic_id), house_index)
			return
	if can_upgrade_court_hall(house_index) and int(h["gold"]) > court_hall_cost(house_index) + 80 and int(h["prestige"]) > court_hall_prestige_cost(house_index) + 4:
		upgrade_court_hall(house_index)
		return
	_ai_upgrade_amenity(house_index)

func _ai_upgrade_amenity(house_index: int) -> bool:
	var h: Dictionary = houses[house_index]
	if court_amenity_upkeep(house_index) + COURT_AMENITY_UPKEEP > 6 * COURT_AMENITY_UPKEEP:
		return false
	if int(h.get("gold", 0)) < 220:
		return false
	var best_id := ""
	var best_cost := 9999
	for key in COURT_AMENITY_ORDER:
		var level := court_amenity_level(str(key), house_index)
		if level >= COURT_AMENITY_MAX:
			continue
		var cost := court_amenity_cost(str(key), house_index)
		if cost <= 0 or int(h["gold"]) < cost + 120:
			continue
		if cost < best_cost:
			best_cost = cost
			best_id = str(key)
	if best_id == "":
		return false
	return bool(upgrade_court_amenity(best_id, house_index).get("ok", false))

# --- Glaube und Kirche ---------------------------------------------------

func faith(house_index: int = -1) -> Dictionary:
	var hi: int = player if house_index < 0 else house_index
	if hi < 0 or hi >= houses.size():
		return {}
	var f = houses[hi].get("faith", {})
	return f.duplicate(true) if f is Dictionary else {}

func faith_confession(house_index: int = -1) -> String:
	return str(faith(house_index).get("confession", "sun"))

func faith_piety(house_index: int = -1) -> int:
	return clampi(int(faith(house_index).get("piety", 0)), 0, FAITH_MAX_PIETY)

func faith_church_power(house_index: int = -1) -> int:
	return clampi(int(faith(house_index).get("church_power", 0)), 0, 100)

func faith_holy_sites(house_index: int = -1) -> Array:
	var raw = faith(house_index).get("holy_sites", [])
	return raw.duplicate() if raw is Array else []

func faith_site_count(house_index: int = -1) -> int:
	return faith_holy_sites(house_index).size()

func faith_heresy(house_index: int = -1) -> int:
	return clampi(int(faith(house_index).get("heresy", 0)), 0, FAITH_MAX_HERESY)

func faith_reform(house_index: int = -1) -> int:
	return clampi(int(faith(house_index).get("reform", 0)), 0, FAITH_MAX_REFORM)

func faith_holy_war(house_index: int = -1) -> Dictionary:
	var raw = faith(house_index).get("holy_war", {})
	return raw.duplicate(true) if raw is Dictionary else {}

func faith_holy_war_target(house_index: int = -1) -> int:
	var war := faith_holy_war(house_index)
	var target := int(war.get("target", -1))
	if int(war.get("months", 0)) <= 0 or target < 0 or target >= houses.size():
		return -1
	var capital_id := str(houses[target].get("capital", ""))
	if capital_id == "" or not claim_active(capital_id, house_index):
		return -1
	return target

func faith_holy_war_claim_months(house_index: int = -1) -> int:
	var target := faith_holy_war_target(house_index)
	if target < 0:
		return 0
	var capital_id := str(houses[target].get("capital", ""))
	var expiry := claim_expiry(capital_id, house_index)
	return maxi(0, expiry - _now()) if expiry >= 0 else 0

func claim_expiry(province_id: String, house_index: int = -1) -> int:
	var hi: int = player if house_index < 0 else house_index
	if hi < 0 or hi >= houses.size():
		return -1
	for claim in houses[hi].get("claims", []):
		if str(claim.get("province", "")) == province_id:
			return int(claim.get("expires", -1))
	return -1

func claim_active(province_id: String, house_index: int = -1) -> bool:
	var hi: int = player if house_index < 0 else house_index
	if hi < 0 or hi >= houses.size():
		return false
	for claim in houses[hi].get("claims", []):
		if str(claim.get("province", "")) != province_id:
			continue
		if not claim.has("expires") or int(claim["expires"]) >= _now():
			return true
	return false

func faith_is_heretic(house_index: int = -1) -> bool:
	return faith_heresy(house_index) >= FAITH_HERESY_WAR_THRESHOLD

func faith_heresy_growth(house_index: int = -1) -> int:
	var hi: int = player if house_index < 0 else house_index
	if hi < 0 or hi >= houses.size():
		return 0
	var growth := 0
	var power := faith_church_power(hi)
	if power < FAITH_HERESY_LOW_POWER:
		growth += FAITH_HERESY_GROWTH
	elif power >= FAITH_HERESY_HIGH_POWER:
		growth -= FAITH_HERESY_DECAY
	if int(houses[hi].get("legitimacy", 50)) < FAITH_HERESY_LEGITIMACY_LOW:
		growth += FAITH_HERESY_LEGITIMACY_GROWTH
	if not bool(disabled_edges.get("F11", false)):
		growth -= faith_reform(hi) * FAITH_REFORM_HERESY_DRIFT
	return growth

func faith_heresy_legitimacy_penalty(house_index: int = -1) -> int:
	var heresy := faith_heresy(house_index)
	if heresy >= 70:
		return 2
	if heresy >= 40:
		return 1
	return 0

func faith_heresy_opinion_penalty(house_index: int = -1) -> int:
	var heresy := faith_heresy(house_index)
	if heresy < 30:
		return 0
	return clampi(int(heresy / FAITH_HERESY_OPINION_DIV), 1, 3)

func reform_cost(house_index: int = -1) -> Dictionary:
	var level := clampi(faith_reform(house_index), 0, FAITH_MAX_REFORM - 1)
	return {
		"level": faith_reform(house_index),
		"gold": int(FAITH_REFORM_COST_GOLD[level]),
		"piety": int(FAITH_REFORM_COST_PIETY[level]),
		"prestige": int(FAITH_REFORM_COST_PRESTIGE[level]),
	}

func _reform_reason(house_index: int) -> String:
	if house_index < 0 or house_index >= houses.size():
		return "Ungültiges Haus."
	if game_over:
		return "Das Spiel ist beendet."
	if faith_reform(house_index) >= FAITH_MAX_REFORM:
		return "Die Reformbewegung ist bereits abgeschlossen."
	if faith_heresy(house_index) > 60:
		return "Zu viel Ketzerei für eine Reform (höchstens 60)."
	var cost := reform_cost(house_index)
	if int(houses[house_index].get("gold", 0)) < int(cost["gold"]):
		return "Zu wenig Gold (%d benötigt)." % int(cost["gold"])
	if faith_piety(house_index) < int(cost["piety"]):
		return "Zu wenig Frömmigkeit (%d benötigt)." % int(cost["piety"])
	if int(houses[house_index].get("prestige", 0)) < int(cost["prestige"]):
		return "Zu wenig Prestige (%d benötigt)." % int(cost["prestige"])
	return ""

func can_reform_faith(house_index: int = -1) -> bool:
	var hi: int = player if house_index < 0 else house_index
	return _reform_reason(hi) == ""

func reform_faith(house_index: int = -1) -> Dictionary:
	var hi: int = player if house_index < 0 else house_index
	var reason := _reform_reason(hi)
	if reason != "":
		return _res(false, "Reform nicht möglich: " + reason)
	var cost := reform_cost(hi)
	var effects: Array = [
		{"edge": "", "source": "Glaube", "target": "Herrschaft",
			"state": "houses[%d].gold" % hi, "kind": "gold", "house": hi,
			"amount": -int(cost["gold"]), "reason": "Reform"},
		{"edge": "", "source": "Glaube", "target": "Glaube",
			"state": "houses[%d].faith.piety" % hi, "kind": "faith_piety", "house": hi,
			"amount": -int(cost["piety"]), "reason": "Reform"},
		{"edge": "", "source": "Glaube", "target": "Herrschaft",
			"state": "houses[%d].prestige" % hi, "kind": "prestige", "house": hi,
			"amount": -int(cost["prestige"]), "reason": "Reform"},
		{"edge": "", "source": "Glaube", "target": "Glaube",
			"state": "houses[%d].faith.reform" % hi, "kind": "faith_reform", "house": hi,
			"amount": 1, "reason": "Reform"},
	]
	for vi in houses[hi].get("vassals", []).size():
		effects.append({"edge": "", "source": "Glaube", "target": "Vasall",
			"state": "houses[%d].vassals[%d].opinion" % [hi, vi],
			"kind": "vassal_opinion", "house": hi, "index": vi,
			"amount": FAITH_REFORM_OPINION, "reason": "Reform"})
	if not bool(disabled_edges.get("F11", false)):
		effects.append({"edge": "F11", "source": "Glaube", "target": "Glaube",
			"state": "houses[%d].faith.heresy" % hi, "kind": "faith_heresy", "house": hi,
			"amount": FAITH_REFORM_HERESY, "reason": "Reform"})
	var applied := _resolve(effects)
	if applied.is_empty():
		return _res(false, "Reform konnte nicht gebucht werden.")
	_refresh_faith_power(hi)
	if hi == player:
		note("Die Reformbewegung steigt auf Stufe %d. Die Kirche ist geeint, die Traditionalisten murren." % faith_reform(hi))
	return _res(true, "Reform beschlossen.")

func can_suppress_heresy(house_index: int = -1) -> bool:
	var hi: int = player if house_index < 0 else house_index
	if hi < 0 or hi >= houses.size() or game_over:
		return false
	if faith_heresy(hi) <= 0:
		return false
	return int(houses[hi].get("gold", 0)) >= FAITH_SUPPRESS_COST_GOLD and int(houses[hi].get("prestige", 0)) >= FAITH_SUPPRESS_COST_PRESTIGE

func suppress_heresy(house_index: int = -1) -> Dictionary:
	var hi: int = player if house_index < 0 else house_index
	if not can_suppress_heresy(hi):
		return _res(false, "Ketzergericht nicht möglich (Ketzerei, 50 Gold, 10 Prestige).")
	var applied := _resolve([
		{"edge": "", "source": "Glaube", "target": "Herrschaft",
			"state": "houses[%d].gold" % hi, "kind": "gold", "house": hi,
			"amount": -FAITH_SUPPRESS_COST_GOLD, "reason": "Ketzergericht"},
		{"edge": "", "source": "Glaube", "target": "Herrschaft",
			"state": "houses[%d].prestige" % hi, "kind": "prestige", "house": hi,
			"amount": -FAITH_SUPPRESS_COST_PRESTIGE, "reason": "Ketzergericht"},
		{"edge": "", "source": "Glaube", "target": "Glaube",
			"state": "houses[%d].faith.heresy" % hi, "kind": "faith_heresy", "house": hi,
			"amount": FAITH_SUPPRESS_HERESY, "reason": "Ketzergericht"},
	])
	if applied.is_empty():
		return _res(false, "Ketzergericht konnte nicht gebucht werden.")
	if hi == player:
		note("Das Ketzergericht reinigt die Kirche (%d Ketzerei)." % FAITH_SUPPRESS_HERESY)
	return _res(true, "Ketzerei zurückgedrängt.")

func _apply_faith_heresy(house_index: int) -> void:
	var growth := faith_heresy_growth(house_index)
	if growth != 0:
		_resolve([{"edge": "", "source": "Glaube", "target": "Glaube",
			"state": "houses[%d].faith.heresy" % house_index, "kind": "faith_heresy",
			"house": house_index, "amount": growth, "reason": "Ketzerez"}])
	var legitimacy_penalty := faith_heresy_legitimacy_penalty(house_index)
	if legitimacy_penalty > 0 and not bool(disabled_edges.get("F8", false)):
		_resolve([{"edge": "F8", "source": "Glaube", "target": "Herrschaft",
			"state": "houses[%d].legitimacy" % house_index, "kind": "legitimacy",
			"house": house_index, "amount": -legitimacy_penalty, "reason": "Ketzerei"}])
	var opinion_penalty := faith_heresy_opinion_penalty(house_index)
	if opinion_penalty > 0 and not bool(disabled_edges.get("F9", false)):
		for vi in houses[house_index].get("vassals", []).size():
			_resolve([{"edge": "F9", "source": "Glaube", "target": "Vasall",
				"state": "houses[%d].vassals[%d].opinion" % [house_index, vi],
				"kind": "vassal_opinion", "house": house_index, "index": vi,
				"amount": -opinion_penalty, "reason": "Ketzerei"}])

func _holy_war_reason(target_house: int, house_index: int) -> String:
	if house_index < 0 or house_index >= houses.size():
		return "Ungültiges Haus."
	if target_house < 0 or target_house >= houses.size() or target_house == house_index:
		return "Ungültiges Ziel für einen heiligen Krieg."
	if game_over:
		return "Das Spiel ist beendet."
	if faith_holy_war_target(house_index) >= 0:
		return "Es läuft bereits ein heiliger Krieg."
	var target: Dictionary = houses[target_house]
	var capital_id := str(target.get("capital", ""))
	var capital := province(capital_id)
	if capital.is_empty() or int(capital.get("owner", -1)) != target_house:
		return "Das Ziel hält seine Hauptstadt nicht."
	if faith_confession(target_house) == faith_confession(house_index) and not faith_is_heretic(target_house):
		return "Das Ziel ist weder andersgläubig noch ketzerisch."
	if truce_until(target_house, house_index) > _now():
		return "Es gilt ein Waffenstillstand."
	if int(houses[house_index].get("gold", 0)) < FAITH_HOLY_WAR_COST_GOLD:
		return "Zu wenig Gold (%d benötigt)." % FAITH_HOLY_WAR_COST_GOLD
	if faith_piety(house_index) < FAITH_HOLY_WAR_COST_PIETY:
		return "Zu wenig Frömmigkeit (%d benötigt)." % FAITH_HOLY_WAR_COST_PIETY
	if int(houses[house_index].get("prestige", 0)) < FAITH_HOLY_WAR_COST_PRESTIGE:
		return "Zu wenig Prestige (%d benötigt)." % FAITH_HOLY_WAR_COST_PRESTIGE
	return ""

func can_declare_holy_war(target_house: int, house_index: int = -1) -> bool:
	var hi: int = player if house_index < 0 else house_index
	return _holy_war_reason(target_house, hi) == ""

func declare_holy_war(target_house: int, house_index: int = -1) -> Dictionary:
	var hi: int = player if house_index < 0 else house_index
	var reason := _holy_war_reason(target_house, hi)
	if reason != "":
		return _res(false, "Heiliger Krieg nicht möglich: " + reason)
	var target_capital := str(houses[target_house].get("capital", ""))
	var effects: Array = [
		{"edge": "", "source": "Glaube", "target": "Herrschaft",
			"state": "houses[%d].gold" % hi, "kind": "gold", "house": hi,
			"amount": -FAITH_HOLY_WAR_COST_GOLD, "reason": "Heiliger Krieg"},
		{"edge": "", "source": "Glaube", "target": "Glaube",
			"state": "houses[%d].faith.piety" % hi, "kind": "faith_piety", "house": hi,
			"amount": -FAITH_HOLY_WAR_COST_PIETY, "reason": "Heiliger Krieg"},
		{"edge": "", "source": "Glaube", "target": "Herrschaft",
			"state": "houses[%d].prestige" % hi, "kind": "prestige", "house": hi,
			"amount": -FAITH_HOLY_WAR_COST_PRESTIGE, "reason": "Heiliger Krieg"},
	]
	for vi in houses[hi].get("vassals", []).size():
		effects.append({"edge": "", "source": "Glaube", "target": "Vasall",
			"state": "houses[%d].vassals[%d].opinion" % [hi, vi],
			"kind": "vassal_opinion", "house": hi, "index": vi,
			"amount": FAITH_HOLY_WAR_OPINION, "reason": "Heiliger Krieg"})
	var applied := _resolve(effects)
	if applied.is_empty():
		return _res(false, "Heiliger Krieg konnte nicht gebucht werden.")
	_add_claim(hi, target_capital, 3)
	var f: Dictionary = houses[hi]["faith"]
	f["holy_war"] = {"target": target_house, "months": FAITH_HOLY_WAR_MONTHS}
	houses[hi]["faith"] = f
	_refresh_faith_power(hi)
	if hi == player:
		note("Ein heiliger Krieg gegen %s beginnt. Der Anspruch auf die Hauptstadt ist erhoben." % str(houses[target_house]["name"]))
	return _res(true, "Heiliger Krieg erklärt.")

func _apply_faith_holy_war(house_index: int) -> void:
	var f: Dictionary = houses[house_index].get("faith", {})
	var war: Dictionary = f.get("holy_war", {}) if f.get("holy_war", {}) is Dictionary else {}
	var target := int(war.get("target", -1))
	var months := int(war.get("months", 0))
	if target < 0 or months <= 0:
		return
	if target >= houses.size():
		f["holy_war"] = {"target": -1, "months": 0}
		houses[house_index]["faith"] = f
		return
	var capital_id := str(houses[target].get("capital", ""))
	var capital := province(capital_id)
	if not claim_active(capital_id, house_index):
		f["holy_war"] = {"target": -1, "months": 0}
		houses[house_index]["faith"] = f
		_note_for_house(house_index, "Der Anspruch im heiligen Krieg ist erloschen; der Krieg endet.")
		return
	if not capital.is_empty() and int(capital.get("owner", -1)) == house_index:
		_resolve([
			{"edge": "F12", "source": "Glaube", "target": "Herrschaft",
				"state": "houses[%d].prestige" % house_index, "kind": "prestige",
				"house": house_index, "amount": FAITH_HOLY_WAR_PRESTIGE, "reason": "Heiliger Krieg gewonnen"},
			{"edge": "F12", "source": "Glaube", "target": "Herrschaft",
				"state": "houses[%d].legitimacy" % house_index, "kind": "legitimacy",
				"house": house_index, "amount": FAITH_HOLY_WAR_LEGITIMACY, "reason": "Heiliger Krieg gewonnen"},
		])
		f["holy_war"] = {"target": -1, "months": 0}
		houses[house_index]["faith"] = f
		_note_for_house(house_index, "Der heilige Krieg ist gewonnen: +%d Prestige, +%d Legitimität." % [FAITH_HOLY_WAR_PRESTIGE, FAITH_HOLY_WAR_LEGITIMACY])
		return
	months -= 1
	if months <= 0:
		f["holy_war"] = {"target": -1, "months": 0}
		_note_for_house(house_index, "Der heilige Krieg gegen %s ist versandet." % str(houses[target]["name"]))
	else:
		f["holy_war"] = {"target": target, "months": months}
	houses[house_index]["faith"] = f

func faith_piety_gain(house_index: int = -1) -> int:
	var gain: int = 1 + int(court_grandeur(house_index) / 50)
	if faith_site_count(house_index) > 0:
		gain += 1
	return gain

func faith_church_opinion_gain(house_index: int = -1) -> int:
	var power := faith_church_power(house_index)
	if power >= 80:
		return 2
	if power >= 60:
		return 1
	return 0

func faith_confession_info(confession: String) -> Dictionary:
	if not FAITH_DEFS.has(confession):
		return {}
	var d: Dictionary = FAITH_DEFS[confession]
	return {
		"id": confession, "name": str(d["name"]), "doctrine": str(d["doctrine"]),
		"effect": str(d["effect"]), "church_bonus": int(d["church_bonus"]),
		"icon": "faith_%s" % confession,
	}

func pilgrimage_cost(house_index: int = -1) -> int:
	return FAITH_PILGRIMAGE_COST

func pilgrimage_piety(house_index: int = -1) -> int:
	return FAITH_PILGRIMAGE_PIETY

func can_pilgrimage(house_index: int = -1) -> bool:
	var hi: int = player if house_index < 0 else house_index
	if hi < 0 or hi >= houses.size() or game_over:
		return false
	return int(houses[hi].get("gold", 0)) >= FAITH_PILGRIMAGE_COST and faith_piety(hi) < FAITH_MAX_PIETY

func pilgrimage(house_index: int = -1) -> Dictionary:
	var hi: int = player if house_index < 0 else house_index
	if not can_pilgrimage(hi):
		return _res(false, "Wallfahrt nicht möglich (30 Gold, Frömmigkeit nicht am Maximum).")
	var f: Dictionary = houses[hi]["faith"]
	var applied := _resolve([
		{"edge": "", "source": "Glaube", "target": "Herrschaft",
			"state": "houses[%d].gold" % hi, "kind": "gold", "house": hi,
			"amount": -FAITH_PILGRIMAGE_COST, "reason": "Wallfahrt"},
		{"edge": "", "source": "Glaube", "target": "Glaube",
			"state": "houses[%d].faith.piety" % hi, "kind": "faith_piety", "house": hi,
			"amount": FAITH_PILGRIMAGE_PIETY, "reason": "Wallfahrt"},
	])
	if applied.is_empty():
		return _res(false, "Wallfahrt konnte nicht gebucht werden.")
	_refresh_faith_power(hi)
	if hi == player:
		note("Die Wallfahrt mehrt die Frömmigkeit (+%d)." % FAITH_PILGRIMAGE_PIETY)
	return _res(true, "Die Wallfahrt ist vollendet.")

func _site_reason(province_id: String, hi: int) -> String:
	if hi < 0 or hi >= houses.size():
		return "Ungültiges Haus."
	var p: Dictionary = province(province_id)
	if p.is_empty():
		return "Unbekannte Provinz."
	if int(p.get("owner", -1)) != hi:
		return "Die heilige Stätte muss dem Haus gehören."
	if faith_holy_sites(hi).has(province_id):
		return "Diese Stätte ist bereits geweiht."
	if faith_site_count(hi) >= FAITH_MAX_SITES:
		return "Es sind bereits %d heilige Stätten geweiht." % FAITH_MAX_SITES
	if int(houses[hi].get("gold", 0)) < FAITH_SITE_COST_GOLD:
		return "Zu wenig Gold (%d benötigt)." % FAITH_SITE_COST_GOLD
	if faith_piety(hi) < FAITH_SITE_COST_PIETY:
		return "Zu wenig Frömmigkeit (%d benötigt)." % FAITH_SITE_COST_PIETY
	if bool(disabled_edges.get("F4", false)):
		return "Die Glaubenskante F4 ist deaktiviert."
	return ""

func can_consecrate_site(province_id: String, house_index: int = -1) -> bool:
	var hi: int = player if house_index < 0 else house_index
	return _site_reason(province_id, hi) == ""

func consecrate_site(province_id: String, house_index: int = -1) -> Dictionary:
	var hi: int = player if house_index < 0 else house_index
	var reason := _site_reason(province_id, hi)
	if reason != "":
		return _res(false, "Stätte nicht weihbar: " + reason)
	var h: Dictionary = houses[hi]
	var applied := _resolve([
		{"edge": "", "source": "Glaube", "target": "Herrschaft",
			"state": "houses[%d].gold" % hi, "kind": "gold", "house": hi,
			"amount": -FAITH_SITE_COST_GOLD, "reason": "Heilige Stätte"},
		{"edge": "", "source": "Glaube", "target": "Glaube",
			"state": "houses[%d].faith.piety" % hi, "kind": "faith_piety", "house": hi,
			"amount": -FAITH_SITE_COST_PIETY, "reason": "Heilige Stätte"},
		{"edge": "F4", "source": "Glaube", "target": "Herrschaft",
			"state": "houses[%d].prestige" % hi, "kind": "prestige", "house": hi,
			"amount": FAITH_SITE_PRESTIGE, "reason": "Heilige Stätte"},
	])
	if applied.is_empty():
		return _res(false, "Heilige Stätte konnte nicht gebucht werden.")
	var f: Dictionary = h["faith"]
	var sites: Array = f.get("holy_sites", [])
	sites.append(province_id)
	f["holy_sites"] = sites
	_refresh_faith_power(hi)
	if hi == player:
		note("%s wird zur heiligen Stätte geweiht (+%d Prestige)." % [str(province(province_id)["name"]), FAITH_SITE_PRESTIGE])
	return _res(true, "Heilige Stätte geweiht.")

func _convert_reason(confession: String, hi: int) -> String:
	if hi < 0 or hi >= houses.size():
		return "Ungültiges Haus."
	if not FAITH_DEFS.has(confession):
		return "Unbekannte Konfession."
	if faith_confession(hi) == confession:
		return "Diese Konfession ist bereits aktiv."
	if int(houses[hi].get("gold", 0)) < FAITH_CONVERT_COST_GOLD:
		return "Zu wenig Gold (%d benötigt)." % FAITH_CONVERT_COST_GOLD
	if int(houses[hi].get("prestige", 0)) < FAITH_CONVERT_COST_PRESTIGE:
		return "Zu wenig Prestige (%d benötigt)." % FAITH_CONVERT_COST_PRESTIGE
	return ""

func can_convert_faith(confession: String, house_index: int = -1) -> bool:
	var hi: int = player if house_index < 0 else house_index
	return _convert_reason(confession, hi) == ""

func convert_faith(confession: String, house_index: int = -1) -> Dictionary:
	var hi: int = player if house_index < 0 else house_index
	var reason := _convert_reason(confession, hi)
	if reason != "":
		return _res(false, "Bekehrung nicht möglich: " + reason)
	var h: Dictionary = houses[hi]
	var effects: Array = [
		{"edge": "", "source": "Glaube", "target": "Herrschaft",
			"state": "houses[%d].gold" % hi, "kind": "gold", "house": hi,
			"amount": -FAITH_CONVERT_COST_GOLD, "reason": "Bekehrung"},
		{"edge": "", "source": "Glaube", "target": "Herrschaft",
			"state": "houses[%d].prestige" % hi, "kind": "prestige", "house": hi,
			"amount": -FAITH_CONVERT_COST_PRESTIGE, "reason": "Bekehrung"},
	]
	for vi in h.get("vassals", []).size():
		effects.append({"edge": "", "source": "Glaube", "target": "Vasall",
			"state": "houses[%d].vassals[%d].opinion" % [hi, vi],
			"kind": "vassal_opinion", "house": hi, "index": vi,
			"amount": FAITH_CONVERT_OPINION, "reason": "Bekehrung"})
	var applied := _resolve(effects)
	if applied.is_empty():
		return _res(false, "Bekehrung konnte nicht gebucht werden.")
	var f: Dictionary = h["faith"]
	f["confession"] = confession
	_refresh_faith_power(hi)
	if hi == player:
		note("Das Haus bekennt sich zu %s. Die Vasallen sind beunruhigt (%d Meinung)." % [str(FAITH_DEFS[confession]["name"]), FAITH_CONVERT_OPINION])
	return _res(true, "Konfession gewechselt.")

func _refresh_faith_power(house_index: int) -> void:
	if house_index < 0 or house_index >= houses.size():
		return
	var h: Dictionary = houses[house_index]
	var f: Dictionary = h.get("faith", {})
	f["church_power"] = _faith_church_power_from_parts(f, h)
	h["faith"] = f

func _apply_faith_piety(i: int) -> void:
	var amount := faith_piety_gain(i)
	if amount <= 0:
		return
	_resolve([{"edge": "", "source": "Glaube", "target": "Glaube",
		"state": "houses[%d].faith.piety" % i, "kind": "faith_piety", "house": i,
		"amount": amount, "reason": "Jährliche Andacht"}])
	_refresh_faith_power(i)

func _apply_faith_doctrine(i: int) -> void:
	match faith_confession(i):
		"sun":
			_resolve([{"edge": "F1", "source": "Glaube", "target": "Herrschaft",
				"state": "houses[%d].legitimacy" % i, "kind": "legitimacy", "house": i,
				"amount": 1, "reason": "Sonnenbund"}])
		"moon":
			_resolve([{"edge": "F2", "source": "Glaube", "target": "Intrige",
				"state": "houses[%d].council_effects.intrigue" % i, "kind": "council_intrigue", "house": i,
				"amount": 1, "reason": "Mondorakel"}])
		"earth":
			_resolve([{"edge": "F3", "source": "Glaube", "target": "Herrschaft",
				"state": "houses[%d].prestige" % i, "kind": "prestige", "house": i,
				"amount": 1, "reason": "Erdbund"}])

func _apply_faith_sites(i: int) -> void:
	for site_id in faith_holy_sites(i):
		_resolve([{"edge": "F4", "source": "Glaube", "target": "Herrschaft",
			"state": "houses[%d].prestige" % i, "kind": "prestige", "house": i,
			"amount": 1, "reason": "Heilige Stätte %s" % site_id}])

func _apply_faith_church(i: int) -> void:
	var amount := faith_church_opinion_gain(i)
	if amount <= 0:
		return
	for vi in houses[i].get("vassals", []).size():
		_resolve([{"edge": "F5", "source": "Glaube", "target": "Vasall",
			"state": "houses[%d].vassals[%d].opinion" % [i, vi], "kind": "vassal_opinion",
			"house": i, "index": vi, "amount": amount, "reason": "Kirchenmacht"}])

func _ai_faith(house_index: int, military_reserve: int = 0) -> void:
	# Eine Glaubenshandlung pro Jahr: Ketzerei bekämpfen, Reform, heiliger Krieg,
	# dann Bekehrung, Weihe und Wallfahrt.
	var h: Dictionary = houses[house_index]
	if faith_heresy(house_index) >= 50 and can_suppress_heresy(house_index) and int(h.gold)>=FAITH_SUPPRESS_COST_GOLD+military_reserve:
		suppress_heresy(house_index)
		return
	if int(h.get("gold", 0)) > 500 and can_reform_faith(house_index):
		reform_faith(house_index)
		return
	if int(h.get("gold", 0)) > 400 and faith_piety(house_index) >= 60 and int(h.get("prestige", 0)) >= 40 and faith_holy_war_target(house_index) < 0:
		for target in houses.size():
			if target != house_index and can_declare_holy_war(target, house_index):
				declare_holy_war(target, house_index)
				return
	if int(h.get("gold", 0)) > 500 and faith_piety(house_index) >= 80:
		var target := "sun" if int(h["ruler"].get("diplomacy", 0)) >= int(h["ruler"].get("intrigue", 0)) else "moon"
		if target != faith_confession(house_index) and can_convert_faith(target, house_index):
			convert_faith(target, house_index)
			return
	if int(h.get("gold", 0)) > 260 and faith_piety(house_index) >= 30:
		var site_id := ""
		for p in provinces:
			if int(p.get("owner", -1)) == house_index and not faith_holy_sites(house_index).has(str(p["id"])):
				site_id = str(p["id"])
				break
		if site_id != "" and can_consecrate_site(site_id, house_index):
			consecrate_site(site_id, house_index)
			return
	if int(h.get("gold", 0)) > 160 and faith_piety(house_index) < 50 and can_pilgrimage(house_index):
		pilgrimage(house_index)

# --- Systemische Welle 1 -------------------------------------------------

func _resolve(effects: Array) -> Array:
	return resolver.apply(self, effects)

func record_effect(entry: Dictionary) -> void:
	effect_log.append(entry)
	while effect_log.size() > 200:
		effect_log.pop_front()

func set_edge_enabled(edge: String, enabled: bool) -> void:
	disabled_edges[edge] = not enabled

# --- Vasallenverträge ----------------------------------------------------

func vassal_contract_level(vassal_index: int, house_index: int = -1) -> int:
	var hi: int = player if house_index < 0 else house_index
	if hi < 0 or hi >= houses.size():
		return 0
	var vassals: Array = houses[hi].get("vassals", [])
	if vassal_index < 0 or vassal_index >= vassals.size():
		return 0
	return clampi(int(vassals[vassal_index].get("level", 1)), 0, VASSAL_MAX_LEVEL)

func vassal_contract_info(vassal_index: int, house_index: int = -1) -> Dictionary:
	var hi: int = player if house_index < 0 else house_index
	if hi < 0 or hi >= houses.size():
		return {}
	var vassals: Array = houses[hi].get("vassals", [])
	if vassal_index < 0 or vassal_index >= vassals.size():
		return {}
	var v: Dictionary = vassals[vassal_index]
	var level: int = clampi(int(v.get("level", 1)), 0, VASSAL_MAX_LEVEL)
	var contract: Dictionary = VASSAL_CONTRACTS[level]
	var next_level: int = mini(VASSAL_MAX_LEVEL, level + 1)
	var lower_level: int = maxi(0, level - 1)
	return {
		"index": vassal_index, "name": str(v.get("name", "Vasall")), "level": level,
		"max": VASSAL_MAX_LEVEL, "contract": str(contract["name"]),
		"tax": int(contract["tax"]), "levy": int(contract["levy"]),
		"opinion": clampi(int(v.get("opinion", 50)), 0, 100),
		"next_level": next_level, "raise_cost": vassal_contract_cost(vassal_index, next_level, hi),
		"raise_legitimacy": 40 + 10 * next_level, "raise_prestige": 8 * next_level,
		"can_raise": can_change_vassal_contract(vassal_index, next_level, hi),
		"lower_level": lower_level, "lower_cost": 0,
		"can_lower": can_change_vassal_contract(vassal_index, lower_level, hi),
		"icon": "contract_%d" % level,
	}

func vassal_contract_cost(vassal_index: int, target_level: int, house_index: int = -1) -> int:
	var hi: int = player if house_index < 0 else house_index
	var current: int = vassal_contract_level(vassal_index, hi)
	var target: int = clampi(target_level, 0, VASSAL_MAX_LEVEL)
	if target <= current:
		return 0
	return 40 + 20 * target

func _vassal_contract_reason(vassal_index: int, target_level: int, hi: int) -> String:
	if hi < 0 or hi >= houses.size():
		return "Ungültiges Haus."
	var vassals: Array = houses[hi].get("vassals", [])
	if vassal_index < 0 or vassal_index >= vassals.size():
		return "Ungültiger Vasall."
	var target: int = clampi(target_level, 0, VASSAL_MAX_LEVEL)
	var current: int = vassal_contract_level(vassal_index, hi)
	if target == current:
		return "Vertragsstufe unverändert."
	if target > current:
		var cost: int = vassal_contract_cost(vassal_index, target, hi)
		if int(houses[hi].get("gold", 0)) < cost:
			return "Zu wenig Gold (%d benötigt)." % cost
		if int(houses[hi].get("legitimacy", 0)) < 40 + 10 * target:
			return "Legitimität zu niedrig (%d benötigt)." % (40 + 10 * target)
		if int(houses[hi].get("prestige", 0)) < 8 * target:
			return "Prestige zu niedrig (%d benötigt)." % (8 * target)
	return ""

func can_change_vassal_contract(vassal_index: int, target_level: int, house_index: int = -1) -> bool:
	var hi: int = player if house_index < 0 else house_index
	if hi < 0 or hi >= houses.size() or vassal_index < 0:
		return false
	return _vassal_contract_reason(vassal_index, target_level, hi) == ""

func change_vassal_contract(vassal_index: int, target_level: int, house_index: int = -1) -> Dictionary:
	var hi: int = player if house_index < 0 else house_index
	var reason := _vassal_contract_reason(vassal_index, target_level, hi)
	if reason != "":
		return _res(false, "Vertrag nicht änderbar: " + reason)
	if bool(disabled_edges.get("V3", false)):
		return _res(false, "Vertragskante V3 ist deaktiviert.")
	var h: Dictionary = houses[hi]
	var v: Dictionary = h["vassals"][vassal_index]
	var old_level: int = vassal_contract_level(vassal_index, hi)
	var target: int = clampi(target_level, 0, VASSAL_MAX_LEVEL)
	var cost: int = vassal_contract_cost(vassal_index, target, hi)
	var opinion_delta: int = -10 if target > old_level else 10
	var effects: Array = []
	if cost > 0:
		effects.append({"edge": "V3", "source": "Vasall", "target": "Herrschaft",
			"state": "houses[%d].gold" % hi, "kind": "gold", "house": hi,
			"amount": -cost, "reason": "Vertragsausgleich %s" % str(v["name"])})
	effects.append({"edge": "V3", "source": "Vasall", "target": "Herrschaft",
		"state": "houses[%d].vassals[%d].opinion" % [hi, vassal_index],
		"kind": "vassal_opinion", "house": hi, "index": vassal_index,
		"amount": opinion_delta, "reason": "Vertragsänderung %s" % str(v["name"])})
	var applied := _resolve(effects)
	if applied.is_empty():
		return _res(false, "Vertragsänderung konnte nicht gebucht werden.")
	v["level"] = target
	if hi == player:
		note("%s wechselt auf %s (Stufe %d): Meinung %+d." % [str(v["name"]), str(VASSAL_CONTRACTS[target]["name"]), target, opinion_delta])
	return _res(true, "Vertrag von %s geändert." % str(v["name"]))

func vassal_tax_income(house_index: int = -1) -> int:
	var hi: int = player if house_index < 0 else house_index
	if hi < 0 or hi >= houses.size():
		return 0
	var total: int = 0
	for vi in houses[hi].get("vassals", []).size():
		total += int(VASSAL_CONTRACTS[vassal_contract_level(vi, hi)]["tax"])
	return total

func vassal_levy_bonus(house_index: int = -1) -> int:
	var hi: int = player if house_index < 0 else house_index
	if hi < 0 or hi >= houses.size():
		return 0
	var total: int = 0
	for vi in houses[hi].get("vassals", []).size():
		total += int(VASSAL_CONTRACTS[vassal_contract_level(vi, hi)]["levy"])
	return total

func vassal_opinion_avg(house_index: int = -1) -> int:
	var hi: int = player if house_index < 0 else house_index
	if hi < 0 or hi >= houses.size():
		return 0
	var vassals: Array = houses[hi].get("vassals", [])
	if vassals.is_empty():
		return 0
	var total: int = 0
	for v in vassals:
		total += int(v.get("opinion", 50))
	return int(round(float(total) / float(vassals.size())))

func _apply_vassal_tax(i: int) -> void:
	var amount := vassal_tax_income(i)
	if amount <= 0:
		return
	_resolve([{"edge": "V1", "source": "Vasall", "target": "Herrschaft",
		"state": "houses[%d].gold" % i, "kind": "gold", "house": i,
		"amount": amount, "reason": "Vasallensteuern"}])

func _apply_vassal_politics(i: int) -> void:
	var av: int = vassal_opinion_avg(i)
	if av < 35:
		_resolve([{"edge": "V3", "source": "Vasall", "target": "Herrschaft",
			"state": "houses[%d].legitimacy" % i, "kind": "legitimacy", "house": i,
			"amount": -2, "reason": "Vasallenunmut"}])
	elif av > 65:
		_resolve([{"edge": "V3", "source": "Vasall", "target": "Herrschaft",
			"state": "houses[%d].legitimacy" % i, "kind": "legitimacy", "house": i,
			"amount": 2, "reason": "Vasallenloyalität"}])

# --- Rat -----------------------------------------------------------------

func council_member(house_index: int, office: String) -> Dictionary:
	if house_index < 0 or house_index >= houses.size():
		return {}
	var h: Dictionary = houses[house_index]
	var council: Dictionary = h.get("council", {})
	var idx: int = int(council.get(office, 0))
	var courtiers: Array = h.get("courtiers", [])
	if idx < 0 or idx >= courtiers.size():
		return {}
	return courtiers[idx]

func council_role_name(office: String) -> String:
	return str(COUNCIL_OFFICES.get(office, {}).get("name", office))

func council_seat_vote(office: String, resolution_id: String, house_index: int = -1, opinion_avg: int = -1) -> Dictionary:
	var hi: int = player if house_index < 0 else house_index
	var info = COUNCIL_RESOLUTIONS.get(resolution_id, {})
	var role: Dictionary = COUNCIL_OFFICES.get(office, {})
	var member := council_member(hi, office)
	if not (info is Dictionary) or info.is_empty() or role.is_empty() or member.is_empty():
		return {"office": office, "name": council_role_name(office), "member": "unbesetzt", "vote": false, "score": 0, "key": false}
	var stat: int = int(member.get(str(role["stat"]), 0))
	var avg: int = vassal_opinion_avg(hi) if opinion_avg < 0 else opinion_avg
	var score: int = int(member.get("loyalty", 50)) + stat * 2 + int(int(houses[hi].get("legitimacy", 50)) / 5) + int(avg / 10)
	return {
		"office": office, "name": council_role_name(office), "member": str(member.get("name", "?")),
		"vote": score >= 90, "score": score, "key": office == str(info["role"]),
	}

func council_vote_preview(resolution_id: String, house_index: int = -1) -> Dictionary:
	var hi: int = player if house_index < 0 else house_index
	var info = COUNCIL_RESOLUTIONS.get(resolution_id, {})
	if not (info is Dictionary) or info.is_empty():
		return {"votes": [], "yes": 0, "required": 3, "passed": false}
	var votes: Array = []
	var yes: int = 0
	var key_yes: bool = false
	var avg: int = vassal_opinion_avg(hi)
	for office in COUNCIL_ROLES:
		var vote := council_seat_vote(str(office), resolution_id, hi, avg)
		votes.append(vote)
		if bool(vote["vote"]):
			yes += 1
		if bool(vote["key"]):
			key_yes = bool(vote["vote"])
	var required: int = 3
	return {"votes": votes, "yes": yes, "required": required,
		"passed": yes >= required and key_yes, "key_yes": key_yes}

func can_enact_council_resolution(resolution_id: String, house_index: int = -1) -> bool:
	var hi: int = player if house_index < 0 else house_index
	var info = COUNCIL_RESOLUTIONS.get(resolution_id, {})
	if not (info is Dictionary) or info.is_empty() or hi < 0 or hi >= houses.size():
		return false
	if int(houses[hi].get("gold", 0)) < int(info["cost_gold"]):
		return false
	if int(houses[hi].get("prestige", 0)) < int(info["cost_prestige"]):
		return false
	return bool(council_vote_preview(resolution_id, hi).get("passed", false))

func enact_council_resolution(resolution_id: String, house_index: int = -1) -> Dictionary:
	var hi: int = player if house_index < 0 else house_index
	var info = COUNCIL_RESOLUTIONS.get(resolution_id, {})
	if not (info is Dictionary) or info.is_empty():
		return _res(false, "Unbekannter Ratsbeschluss.")
	if not can_enact_council_resolution(resolution_id, hi):
		return _res(false, "Ratsbeschluss nicht möglich: Kosten oder Mehrheit fehlen.")
	var h: Dictionary = houses[hi]
	var effects: Array = []
	if int(info["cost_gold"]) > 0:
		effects.append({"edge": "C5", "source": "Rat", "target": "Herrschaft",
			"state": "houses[%d].gold" % hi, "kind": "gold", "house": hi,
			"amount": -int(info["cost_gold"]), "reason": "Ratsbeschluss %s" % str(info["name"])})
	if int(info["cost_prestige"]) > 0:
		effects.append({"edge": "C5", "source": "Rat", "target": "Herrschaft",
			"state": "houses[%d].prestige" % hi, "kind": "prestige", "house": hi,
			"amount": -int(info["cost_prestige"]), "reason": "Ratsbeschluss %s" % str(info["name"])})
	match resolution_id:
		"war_levy":
			var capital := province(str(h.get("capital", "")))
			if capital.is_empty():
				return _res(false, "Keine Hauptstadt für das Aufgebot.")
			effects.append({"edge": "C1", "source": "Rat", "target": "Krieg",
				"state": "provinces[%s].levy" % str(capital["id"]), "kind": "levy",
				"house": hi, "province": str(capital["id"]), "amount": 80, "reason": "Kriegsaufgebot"})
			effects.append({"edge": "C1", "source": "Rat", "target": "Herrschaft",
				"state": "houses[%d].legitimacy" % hi, "kind": "legitimacy", "house": hi,
				"amount": 2, "reason": "Kriegsaufgebot"})
			for vi in h["vassals"].size():
				effects.append({"edge": "C1", "source": "Rat", "target": "Vasall",
					"state": "houses[%d].vassals[%d].opinion" % [hi, vi],
					"kind": "vassal_opinion", "house": hi, "index": vi,
					"amount": -3, "reason": "Kriegsaufgebot"})
		"land_frieden":
			for vi in h["vassals"].size():
				effects.append({"edge": "C2", "source": "Rat", "target": "Vasall",
					"state": "houses[%d].vassals[%d].opinion" % [hi, vi], "kind": "vassal_opinion",
					"house": hi, "index": vi, "amount": 6, "reason": "Landfrieden"})
			effects.append({"edge": "C2", "source": "Rat", "target": "Herrschaft",
				"state": "houses[%d].legitimacy" % hi, "kind": "legitimacy", "house": hi,
				"amount": 2, "reason": "Landfrieden"})
		"crown_tax":
			effects.append({"edge": "C3", "source": "Rat", "target": "Herrschaft",
				"state": "houses[%d].gold" % hi, "kind": "gold", "house": hi,
				"amount": 80, "reason": "Kronsteuer"})
			for vi in h["vassals"].size():
				effects.append({"edge": "C3", "source": "Rat", "target": "Vasall",
					"state": "houses[%d].vassals[%d].opinion" % [hi, vi], "kind": "vassal_opinion",
					"house": hi, "index": vi, "amount": -4, "reason": "Kronsteuer"})
		"shadow_network":
			effects.append({"edge": "C4", "source": "Rat", "target": "Intrige",
				"state": "houses[%d].council_effects.intrigue" % hi, "kind": "council_intrigue",
				"house": hi, "amount": 2, "reason": "Schattennetz"})
			for vi in h["vassals"].size():
				effects.append({"edge": "C4", "source": "Rat", "target": "Vasall",
					"state": "houses[%d].vassals[%d].opinion" % [hi, vi], "kind": "vassal_opinion",
					"house": hi, "index": vi, "amount": -1, "reason": "Schattennetz"})
	var applied := _resolve(effects)
	if applied.is_empty():
		return _res(false, "Ratsbeschluss konnte nicht gebucht werden.")
	h["council_effects"]["history"].append({"id": resolution_id, "name": str(info["name"]), "year": year, "month": month})
	while h["council_effects"]["history"].size() > 8:
		h["council_effects"]["history"].pop_front()
	if hi == player:
		note("Der Rat beschließt %s." % str(info["name"]))
	return _res(true, "Ratsbeschluss %s umgesetzt." % str(info["name"]))

func council_steward_income(house_index: int = -1) -> int:
	var hi: int = player if house_index < 0 else house_index
	var member := council_member(hi, "steward")
	if member.is_empty():
		return 0
	return 1 + int(int(member.get("stewardship", 0)) / 8)

func _apply_steward_income(i: int) -> void:
	var amount := council_steward_income(i)
	if amount <= 0:
		return
	_resolve([{"edge": "C3", "source": "Rat", "target": "Herrschaft",
		"state": "houses[%d].gold" % i, "kind": "gold", "house": i,
		"amount": amount, "reason": "Kämmerersteuer"}])

func chancellor_opinion_gain(house_index: int = -1) -> int:
	var hi: int = player if house_index < 0 else house_index
	var member := council_member(hi, "chancellor")
	if member.is_empty():
		return 0
	return 1 + int(int(member.get("diplomacy", 0)) / 8)

func _apply_chancellor_opinion(i: int) -> void:
	var amount := chancellor_opinion_gain(i)
	if amount <= 0:
		return
	for vi in houses[i].get("vassals", []).size():
		_resolve([{"edge": "C2", "source": "Rat", "target": "Vasall",
			"state": "houses[%d].vassals[%d].opinion" % [i, vi], "kind": "vassal_opinion",
			"house": i, "index": vi, "amount": amount, "reason": "Kanzler"}])

func spymaster_intrigue_bonus(house_index: int = -1) -> float:
	var hi: int = player if house_index < 0 else house_index
	var member := council_member(hi, "spymaster")
	var passive: float = 0.0
	if not member.is_empty():
		passive = 0.01 * (1.0 + float(int(member.get("intrigue", 0))) / 6.0)
	var active: float = 0.01 * float(int(houses[hi].get("council_effects", {}).get("intrigue", 0)))
	return clampf(passive + active, 0.0, 0.15)

func council_intrigue_percent(house_index: int = -1) -> int:
	return int(round(spymaster_intrigue_bonus(house_index) * 100.0))

func council_resolution_info(resolution_id: String, house_index: int = -1) -> Dictionary:
	var hi: int = player if house_index < 0 else house_index
	var info = COUNCIL_RESOLUTIONS.get(resolution_id, {})
	if not (info is Dictionary) or info.is_empty():
		return {}
	var preview := council_vote_preview(resolution_id, hi)
	return {
		"id": resolution_id, "name": str(info["name"]), "role": str(info["role"]),
		"role_name": council_role_name(str(info["role"])), "effect": str(info["effect"]),
		"cost_gold": int(info["cost_gold"]), "cost_prestige": int(info["cost_prestige"]),
		"votes": preview.get("votes", []), "yes": int(preview.get("yes", 0)),
		"required": int(preview.get("required", 3)), "passed": bool(preview.get("passed", false)),
		"can_enact": can_enact_council_resolution(resolution_id, hi),
	}

func council_training_amount(house_index: int) -> int:
	if house_index < 0 or house_index >= houses.size():
		return 0
	var marshal := council_member(house_index, "marshal")
	if marshal.is_empty():
		return 0
	var h: Dictionary = houses[house_index]
	return 4 + int(int(marshal.get("martial", 0)) / 3) + int(int(h.get("legitimacy", 50)) / 20)

func _apply_council_training(i: int) -> void:
	var h: Dictionary = houses[i]
	var marshal := council_member(i, "marshal")
	if marshal.is_empty():
		return
	var capital := province(str(h.get("capital", "")))
	if capital.is_empty():
		for p in provinces:
			if int(p["owner"]) == i:
				capital = p
				break
	if capital.is_empty():
		return
	var amount: int = council_training_amount(i)
	if amount <= 0:
		return
	var edge: String = "H1" if i == player else "AI1"
	var applied := _resolve([{
		"edge": edge, "source": "Rat", "target": "Krieg",
		"state": "provinces[%s].levy" % str(capital["id"]),
		"kind": "levy", "province": str(capital["id"]), "house": i,
		"amount": amount, "reason": "Marschallstraining",
	}])
	if not applied.is_empty():
		_note_for_house(i, "%s trainiert %s (+%d Truppen)." % [marshal["name"], capital["name"], amount])

func assign_council(office: String, courtier_index: int, house_index: int = -1) -> Dictionary:
	var hi: int = player if house_index < 0 else house_index
	if hi < 0 or hi >= houses.size():
		return _res(false, "Ungültiges Haus.")
	if not COUNCIL_ROLES.has(office):
		return _res(false, "Unbekanntes Ratsamt.")
	var h: Dictionary = houses[hi]
	var courtiers: Array = h.get("courtiers", [])
	if courtier_index < 0 or courtier_index >= courtiers.size():
		return _res(false, "Ungültiger Höfling.")
	h["council"][office] = courtier_index
	return _res(true, "%s übernimmt das Amt des %s." % [courtiers[courtier_index]["name"], office])

func _assign_best_ai(office: String, stat: String, house_index: int) -> void:
	var h: Dictionary = houses[house_index]
	var best: int = -1
	var best_value: int = -999
	for idx in h["courtiers"].size():
		var value: int = int(h["courtiers"][idx].get(stat, 0))
		if value > best_value:
			best_value = value
			best = idx
	if best >= 0 and int(h.get("council", {}).get(office, -1)) != best:
		assign_council(office, best, house_index)

func run_ai_turn(include_military: bool = true) -> void:
	for i in houses.size():
		if is_human_house(i):
			continue
		var h: Dictionary = houses[i]
		if h.get("courtiers", []).is_empty():
			continue
		_assign_best_council(i)
		# Inselreiche sparen für einen tatsächlich erreichbaren Feldzug. Die
		# Vorschau schenkt keine Mittel: alle fehlenden Teile werden regulär bezahlt.
		var preparation: Dictionary = NavalCampaignScript.preparation(self,i)
		if not preparation.is_empty():
			if bool(preparation.affordable):
				if bool(preparation.needs_fleet): raise_fleet(str(preparation.port),i)
				if bool(preparation.needs_army): raise_army(str(preparation.port),i)
				if bool(preparation.needs_claim): fabricate_claim(str(preparation.target),i)
			continue
		# Keep the actual next recovery/assault affordable while optional
		# annual purchases use only the remaining treasury.
		var military_reserve: int = NavalCampaignScript.military_reserve(self,i)
		_ai_court(i)
		_ai_faith(i,military_reserve)
		if int(h.get("gold", 0)) >= 220:
			var capital := province(str(h.get("capital", "")))
			if not capital.is_empty() and int((capital.get("buildings", {}) as Dictionary).get("barracks", 0)) < 2 and int(h.gold)>=building_cost("barracks",str(capital.id))+military_reserve:
				build(str(capital["id"]), "barracks", i)
		var desired_tax: int = 2 if int(h.get("gold", 0)) < 120 else 1
		if int(h["laws"].get("tax", 1)) != desired_tax:
			_resolve([{
				"edge": "AI2", "source": "KI", "target": "Herrschaft",
				"state": "houses[%d].laws.tax" % i, "kind": "law", "house": i,
				"law_key": "tax", "law_value": desired_tax, "reason": "KI-Steuerpolitik",
			}])
		if h["spouse"].is_empty() and int(h.get("gold", 0)) >= 30+military_reserve:
			for target in houses.size():
				if target == i:
					continue
				if bool(disabled_edges.get("AI3", false)):
					break
				if _settle_marriage_for(i, target, "AI3")["ok"]:
					h["gold"] = int(h["gold"]) - 30
					break
		if int(h.get("gold", 0)) >= 40+military_reserve:
			var claim_target: String = _ai_claim_target(i)
			if claim_target != "":
				fabricate_claim(claim_target, i)
		var capital2 := province(str(h.get("capital", "")))
		if h["armies"].is_empty() and not capital2.is_empty() and int(h.get("gold", 0)) >= 50+military_reserve:
			raise_army(str(capital2["id"]), i)
		if h["fleets"].is_empty() and int(h.get("gold", 0)) >= FLEET_COST+military_reserve:
			var port_id := _ai_port(i)
			if port_id != "":
				raise_fleet(port_id, i)
		if not h["fleets"].is_empty() and not _ai_has_blockade(i) and not bool(NavalCampaignScript.next_order(self,i).get("uses_sea",false)):
			var naval_target := _ai_naval_target(i)
			if naval_target != "":
				blockade(naval_target, i)
		if not h["secrets"].is_empty():
			var secret_target: int = int(h["secrets"][0].get("target", -1))
			if secret_target >= 0:
				expose_secret(secret_target, i)
		elif int(h.get("gold", 0)) >= 120:
			for target in houses.size():
				if target != i:
					discover_secret(target, i)
					break
		var legacy_track := _ai_legacy_choice(i)
		if legacy_track != "":
			unlock_legacy(legacy_track, i)
		var ai_resolution := _ai_council_choice(i)
		if ai_resolution != "":
			enact_council_resolution(ai_resolution, i)
		var ai_contract := _ai_vassal_contract(i)
		if ai_contract >= 0:
			change_vassal_contract(ai_contract, vassal_contract_level(ai_contract, i) + 1, i)
	if include_military:
		_run_ai_military()

## Der reguläre Monatswechsel bewegt bestehende NPC-Heere. Käufe, neue
## Ansprüche, Aufstellung und Hofentscheidungen bleiben im jährlichen Zug.
func _run_ai_military() -> void:
	for hi in houses.size():
		if is_human_house(hi):
			continue
		var h: Dictionary = houses[hi]
		if h["armies"].is_empty():
			continue
		var order: Dictionary = NavalCampaignScript.next_order(self,hi)
		if order.is_empty(): continue
		var destination := str(order.destination)
		match str(order.action):
			"siege": advance_siege(destination,hi)
			"march": march_army(destination,hi)
			"transport": transport_army(destination,hi)
			"relieve": relieve(destination,hi)
			"recover": recover_army(destination,hi)
			"attack": attack(destination,hi)

func _ai_march(target: String, hi: int) -> bool:
	var army := army_for(hi)
	if army.is_empty():
		return false
	var origin := str(army.province)
	var queue: Array = [origin]
	var previous: Dictionary = {origin: ""}
	while not queue.is_empty():
		var step: String = queue.pop_front()
		for n in neighbours(step):
			if previous.has(n):
				continue
			if int(province(n).owner) != hi and n != target:
				continue
			previous[n] = step
			if n == target:
				var next_step := str(n)
				while previous[next_step] != origin:
					next_step = str(previous[next_step])
				return march_army(next_step, hi).ok
			queue.append(n)
	return false

func _assign_best_council(house_index: int) -> void:
	var h: Dictionary = houses[house_index]
	var roles: Array = ["marshal", "chancellor", "steward", "spymaster"]
	var stats: Array = ["martial", "diplomacy", "stewardship", "intrigue"]
	var best: Array = [-1, -1, -1, -1]
	var best_values: Array = [-999, -999, -999, -999]
	for idx in h["courtiers"].size():
		var courtier: Dictionary = h["courtiers"][idx]
		for role_index in 4:
			var value: int = int(courtier.get(stats[role_index], 0))
			if value > int(best_values[role_index]):
				best_values[role_index] = value
				best[role_index] = idx
	var council: Dictionary = h.get("council", {})
	for role_index in 4:
		var candidate: int = int(best[role_index])
		if candidate >= 0 and int(council.get(roles[role_index], -1)) != candidate:
			assign_council(str(roles[role_index]), candidate, house_index)

func _ai_council_choice(house_index: int) -> String:
	var h: Dictionary = houses[house_index]
	if int(h.get("gold", 0)) < 220:
		return ""
	var preferred: Array = ["land_frieden", "crown_tax", "war_levy", "shadow_network"]
	if int(h["ruler"].get("martial", 0)) > int(h["ruler"].get("diplomacy", 0)):
		preferred = ["war_levy", "crown_tax", "land_frieden", "shadow_network"]
	elif int(h["ruler"].get("intrigue", 0)) > int(h["ruler"].get("stewardship", 0)):
		preferred = ["shadow_network", "land_frieden", "crown_tax", "war_levy"]
	for resolution_id in preferred:
		if can_enact_council_resolution(str(resolution_id), house_index):
			return str(resolution_id)
	return ""

func _ai_vassal_contract(house_index: int) -> int:
	var h: Dictionary = houses[house_index]
	if int(h.get("gold", 0)) < 260:
		return -1
	var best: int = -1
	var best_level: int = 99
	for vi in h["vassals"].size():
		var level := vassal_contract_level(vi, house_index)
		if level < VASSAL_MAX_LEVEL and can_change_vassal_contract(vi, level + 1, house_index):
			if level < best_level and int(h["gold"]) > vassal_contract_cost(vi, level + 1, house_index) + 40:
				best = vi
				best_level = level
	return best

func _ai_legacy_choice(house_index: int) -> String:
	var h: Dictionary = houses[house_index]
	var preferred: Array = ["crown", "war", "guile"]
	if int(h["ruler"].get("martial", 0)) > int(h["ruler"].get("stewardship", 0)):
		preferred = ["war", "crown", "guile"]
	elif int(h["ruler"].get("intrigue", 0)) > int(h["ruler"].get("diplomacy", 0)):
		preferred = ["guile", "crown", "war"]
	for track in preferred:
		if can_unlock_legacy(track, house_index):
			return str(track)
	return ""
func _ai_port(house_index: int) -> String:
	var capital := province(str(houses[house_index].get("capital", "")))
	if not capital.is_empty() and is_coastal(str(capital["id"])):
		return str(capital["id"])
	for p in provinces:
		if int(p["owner"]) == house_index and is_coastal(str(p["id"])):
			return str(p["id"])
	return ""

func _ai_has_blockade(house_index: int) -> bool:
	for p in provinces:
		if int(p.get("blockade_owner", -1)) == house_index and int(p.get("blockade", 0)) > 0:
			return true
	return false

func _ai_naval_target(house_index: int) -> String:
	for claim in houses[house_index].get("claims", []):
		var claimed: String = str(claim.get("province", ""))
		if claimed != "" and can_blockade(claimed, house_index):
			return claimed
	# Eine Blockade der eigenen Küste wird mit einer Gegenblockade beantwortet.
	var player_is_blockading := false
	for p in provinces:
		if int(p["owner"]) == house_index and int(p.get("blockade_owner", -1)) == player and int(p.get("blockade", 0)) > 0:
			player_is_blockading = true
			break
	if not player_is_blockading:
		return ""
	for p in provinces:
		if int(p["owner"]) == player and can_blockade(str(p["id"]), house_index):
			return str(p["id"])
	return ""

func legacy_level(track: String, house_index: int = -1) -> int:
	var hi: int = player if house_index < 0 else house_index
	if hi < 0 or hi >= houses.size() or not LEGACY_TRACKS.has(track):
		return 0
	var legacies = houses[hi].get("legacies", {})
	if not (legacies is Dictionary):
		return 0
	return clampi(int(legacies.get(track, 0)), 0, LEGACY_MAX_LEVEL)

func legacy_cost(track: String, house_index: int = -1) -> int:
	if not LEGACY_TRACKS.has(track):
		return -1
	var level := legacy_level(track, house_index)
	if level >= LEGACY_MAX_LEVEL:
		return -1
	return int((LEGACY_TRACKS[track]["costs"] as Array)[level])

func can_unlock_legacy(track: String, house_index: int = -1) -> bool:
	var hi: int = player if house_index < 0 else house_index
	if hi < 0 or hi >= houses.size() or not LEGACY_TRACKS.has(track):
		return false
	var cost := legacy_cost(track, hi)
	return cost >= 0 and int(houses[hi].get("renown", 0)) >= cost

func unlock_legacy(track: String, house_index: int = -1) -> Dictionary:
	var hi: int = player if house_index < 0 else house_index
	if not can_unlock_legacy(track, hi):
		return _res(false, "Vermächtnis nicht verfügbar (Ruhm oder Maximalstufe).")
	var cost := legacy_cost(track, hi)
	var edge: String = {"war": "L1", "crown": "L2", "guile": "L3"}[track]
	var effects: Array = [
		{"edge": edge, "source": "Dynastie", "target": "Dynastie",
			"state": "houses[%d].renown" % hi, "kind": "renown", "house": hi,
			"amount": -cost, "reason": "Vermächtnis %s" % str(LEGACY_TRACKS[track]["name"])},
		{"edge": edge, "source": "Dynastie", "target": "Dynastie",
			"state": "houses[%d].legacies.%s" % [hi, track], "kind": "legacy",
			"house": hi, "legacy": track, "amount": 1,
			"reason": "Vermächtnis %s" % str(LEGACY_TRACKS[track]["name"])},
	]
	if track == "crown":
		effects.append({"edge": "L2", "source": "Dynastie", "target": "Herrschaft",
			"state": "houses[%d].legitimacy" % hi, "kind": "legitimacy", "house": hi,
			"amount": 2, "reason": "Kronvermächtnis"})
	var applied := _resolve(effects)
	if applied.is_empty():
		return _res(false, "Vermächtnis konnte nicht freigeschaltet werden.")
	if hi == player:
		note("%s freigeschaltet: Stufe %d." % [str(LEGACY_TRACKS[track]["name"]), legacy_level(track, hi)])
	return _res(true, "%s freigeschaltet." % str(LEGACY_TRACKS[track]["name"]))

func legacy_war_multiplier(house_index: int = -1) -> float:
	return 1.0 + 0.10 * float(legacy_level("war", house_index))

func renown_gain(house_index: int = -1) -> int:
	var hi: int = player if house_index < 0 else house_index
	if hi < 0 or hi >= houses.size():
		return 0
	var h: Dictionary = houses[hi]
	var owned_count := owned_capacity(hi)
	var gain: int = 2 + int(int(h["prestige"]) / 80) + int((owned_count + 0.000001) / 6) + int(int(h["ruler"]["diplomacy"]) / 12)
	return clampi(gain, 1, 12)

func _tick_dynasty() -> void:
	for i in houses.size():
		var gain := renown_gain(i)
		_resolve([{
			"source": "Dynastie", "target": "Dynastie",
			"state": "houses[%d].renown" % i, "kind": "renown", "house": i,
			"amount": gain, "reason": "Dynastischer Ruhm",
		}])

func legacy_track_info(track: String) -> Dictionary:
	return LEGACY_TRACKS.get(track, {})

func building_cost(key: String, id: String = "") -> int:
	var base := int({"barracks":70,"walls":80,"market":60}.get(key, 0))
	if base == 0:
		return 0
	var p := province(id)
	var weighted := maxi(1, roundi(base * float(p.get("economic_share", 1.0))))
	return maxi(1, roundi(weighted * (1.0 - minf(30.0, research_bonus("build_discount", int(p.get("owner", player)), p)) / 100.0)))

func owned_capacity(hi: int) -> float:
	var total := 0.0
	for p in provinces:
		if int(p.get("owner", -1)) == hi:
			total += float(p.get("economic_share", 1.0))
	return total

func building_effect_units(p: Dictionary, key: String) -> float:
	var level := int(p.get("buildings", {}).get(key, 0))
	var weight := float(p.get("economic_share", 1.0))
	if not p.has("building_effects"):
		return level * weight
	var original := float(p.building_effects.get(key, 0.0))
	var initial := int(p.get("initial_buildings", {}).get(key, 0))
	return maxf(0.0, original + (level - initial) * weight)

func can_build(id: String, key: String, house_index: int = -1) -> bool:
	return bool(regional_project_preview(id,key,house_index).ok)

func build(id: String, key: String, house_index: int = -1) -> Dictionary:
	return start_regional_project(id,key,house_index)

func set_law(key: String, value: String, house_index: int = -1) -> Dictionary:
	var hi: int = player if house_index < 0 else house_index
	if hi < 0 or hi >= houses.size():
		return _res(false, "Ungültiges Haus.")
	var h: Dictionary = houses[hi]
	if key == "tax":
		var tax_value: int = clampi(int(value), 0, 2)
		if int(h["laws"]["tax"]) == tax_value:
			return _res(false, "Steuersatz unverändert.")
		h["laws"]["tax"] = tax_value
		if hi == player:
			note("Steuersatz: %d." % tax_value)
		return _res(true, "Steuersatz geändert.")
	if key != "succession":
		return _res(false, "Unbekanntes Gesetz.")
	if not ["eldest", "youngest"].has(value):
		return _res(false, "Unbekannte Erbfolge.")
	h["laws"]["succession"] = value
	_resolve([{
		"edge": "H2", "source": "Herrschaft", "target": "Dynastie",
		"state": "houses[%d].heir" % hi, "kind": "heir", "house": hi,
		"reason": "Erbfolgegesetz",
	}])
	if hi == player:
		note("Erbfolgegesetz: %s." % ("Ältester" if value == "eldest" else "Jüngster"))
	return _res(true, "Erbfolge geändert.")

func settle_marriage(target: int) -> Dictionary:
	return _settle_marriage_for(player, target, "D5")

func _settle_marriage_for(hi: int, target: int, edge: String) -> Dictionary:
	if hi < 0 or hi >= houses.size() or target < 0 or target >= houses.size() or target == hi:
		return _res(false, "Ungültiges Heiratsziel.")
	var h: Dictionary = houses[hi]
	if not h["spouse"].is_empty():
		return _res(false, "Bereits vermählt.")
	h["spouse"] = _make_spouse_for(hi, target)
	_resolve([
		{"source": "Dynastie", "target": "Dynastie",
			"state": "houses[%d].renown" % hi, "kind": "renown", "house": hi,
			"amount": 12, "reason": "Eheverbindung"},
		{"edge": edge, "source": "Dynastie", "target": "Herrschaft",
			"state": "houses[%d].legitimacy" % hi, "kind": "legitimacy",
			"house": hi, "amount": 5, "reason": "Eheverbindung"},
		{"edge": edge, "source": "Dynastie", "target": "Herrschaft",
			"state": "houses[%d].prestige" % hi, "kind": "prestige",
			"house": hi, "amount": 10, "reason": "Eheverbindung"},
		{"edge": edge, "source": "Dynastie", "target": "Herrschaft",
			"state": "opinion[%d]" % target, "kind": "opinion",
			"house": hi, "index": target, "amount": 20, "reason": "Eheverbindung"},
	])
	if hi == player:
		var s: Dictionary = h["spouse"]
		note("%s vermählt sich mit %s aus %s. Legitimität +5." % [h["ruler"]["name"], s["name"], houses[target]["name"]])
	return _res(true, "Die Hochzeit wird gefeiert.")

# --- Systemische Wellen 2/3 ---------------------------------------------

func faction_power(house_index: int = -1) -> int:
	var hi: int = player if house_index < 0 else house_index
	if hi < 0 or hi >= houses.size():
		return 0
	var power: int = 0
	for faction in houses[hi].get("factions", []):
		power = maxi(power, int(faction.get("power", 0)))
	return power

func region_capacity(region: Dictionary) -> Dictionary:
	var share := maxf(0.0, float(region.get("economic_share", 1.0)))
	var hi := int(region.get("owner", player))
	return {"maximum":maxi(1, roundi(4000 * share)), "recruit":maxi(1, roundi(160 * share)),
		"recruit_cost":maxi(1, roundi(roundi(30 * share) * (1.0 - minf(30.0, research_bonus("recruit_discount", hi, region)) / 100.0))), "develop":maxi(1, roundi(120 * share)),
		"develop_cost":maxi(1, roundi(roundi(50 * share) * (1.0 - minf(30.0, research_bonus("develop_discount", hi, region)) / 100.0))), "annual_flat":maxi(0, roundi(5 * share))}

func _regenerate_province_levies() -> void:
	for p in provinces:
		var capacity := region_capacity(p)
		var replenishment:int=roundi(float(int(p["levy"]*0.02)+int(capacity.annual_flat))*float(_civil_income_percent(p))/100.0)
		p["levy"]=maxi(int(p["levy"]),mini(int(capacity.maximum),int(p["levy"])+replenishment))

func region_income(region: Dictionary) -> int:
	return roundi(_region_income_value(region))

func _region_income_value(region: Dictionary) -> float:
	var development_delta := int(region["dev"]) - int(region.get("initial_dev", region["dev"]))
	var base: int = maxi(0, int(region.get("base_income", int(region.dev) * 4)) + roundi(development_delta * 4.0 * float(region.get("economic_share", 1.0))))
	var researched := roundi(base * (1.0 + minf(40.0, research_bonus("income_percent", int(region.get("owner", player)), region)) / 100.0))
	var base_income:=roundi(researched * ProvinceEconomyScript.income_multiplier(str(region.get("economic_focus","balanced"))))
	return base_income * _civil_income_percent(region) / 100.0

func region_income_total() -> int:
	var total := 0.0
	for region in provinces:
		total += _region_income_value(region)
	for h in houses:
		total += int(int(h["ruler"]["stewardship"]) / 4)
	return roundi(total)

func _apply_house_economy(i: int) -> void:
	var h: Dictionary = houses[i]
	var r: Dictionary = h["ruler"]
	var weighted_base:float=float(int(int(r["stewardship"])/4))
	for p in provinces:
		if int(p["owner"])==i:
			weighted_base+=_region_income_value(p)
	var base:int=roundi(weighted_base)
	h["gold"] = int(h["gold"]) + base
	_apply_tax_income(i, base)
	_apply_market_income(i)
	_apply_legacy_income(i)
	_apply_vassal_tax(i)
	_apply_steward_income(i)

func _apply_legacy_income(i: int) -> void:
	var crown_level := legacy_level("crown", i)
	if crown_level <= 0:
		return
	_resolve([{
		"edge": "L2", "source": "Dynastie", "target": "Herrschaft",
		"state": "houses[%d].gold" % i, "kind": "gold", "house": i,
		"amount": crown_level * 2, "reason": "Kronvermächtnis %d" % crown_level,
	}])

func _apply_tax_income(i: int, base: int) -> void:
	var tax: int = int(houses[i]["laws"].get("tax", 1))
	var delta: int = int(round(base * (float(tax) - 1.0) * 0.15))
	if delta == 0:
		return
	var edge: String = "H3" if i == player else "AI2"
	_resolve([{
		"edge": edge, "source": "Herrschaft", "target": "Herrschaft",
		"state": "houses[%d].gold" % i, "kind": "gold", "house": i,
		"amount": delta, "reason": "Steuersatz %d" % tax,
	}])

func _province_market_income(p: Dictionary, focus: String) -> float:
	var hi := int(p.owner)
	return building_effect_units(p,"market") * 4.0 * (1.0 + research_bonus("market_percent",hi) / 100.0) * ProvinceEconomyScript.income_multiplier(focus) * _civil_income_percent(p) / 100.0

## Gewichtete Effekte werden wie bisher hausweit summiert, danach Forschung
## angewandt und genau einmal gerundet. Provinzvorschauen bleiben ungerundet.
func _market_income(hi: int) -> int:
	var income := 0.0
	for p in provinces:
		if int(p.owner) == hi:
			income += _province_market_income(p,str(p.get("economic_focus","balanced")))
	return roundi(income)

func _apply_market_income(i: int) -> void:
	var amount := _market_income(i)
	if amount <= 0:
		return
	_resolve([{
		"edge": "H4", "source": "Herrschaft", "target": "Herrschaft",
		"state": "houses[%d].gold" % i, "kind": "gold", "house": i,
		"amount": amount, "reason": "Marktsteuer",
	}])

func army_upkeep(house_index: int = -1) -> int:
	var hi := player if house_index < 0 else house_index
	if hi < 0 or hi >= houses.size():
		return 0
	var total: int = 0
	for army in houses[hi].get("armies", []):
		total += int(army.get("upkeep", 0))
	return int(ceil(total * float(doctrine_info(hi).upkeep_multiplier)))

func army_supply_capacity(province_id: String, house_index: int = -1) -> int:
	var p := province(province_id)
	if p.is_empty():
		return 0
	var hi := player if house_index < 0 else house_index
	return _province_local_supply(p,hi)

func _province_supply_base(p: Dictionary, hi: int) -> int:
	return roundi(int(p.get("terrain_supply",6)) * 100 * (1.0 + research_bonus("supply_percent",hi,p) / 100.0))

func _province_local_supply(p: Dictionary, hi: int) -> int:
	return roundi(_province_supply_base(p,hi) * ProvinceEconomyScript.supply_multiplier(str(p.get("economic_focus","balanced"))))

func _apply_army_upkeep(i: int) -> void:
	_remove_empty_armies(i)
	var total := army_upkeep(i)
	if total <= 0:
		return
	_resolve([{
		"edge": "K3", "source": "Krieg", "target": "Herrschaft",
		"state": "houses[%d].gold" % i, "kind": "gold", "house": i,
		"amount": -total, "reason": "Armeeunterhalt",
	}])

func supply_report(hi: int = -1) -> Dictionary:
	hi = player if hi < 0 else hi
	if hi < 0 or hi >= houses.size():
		return {"regions":{},"roads":[],"networks":[]}
	return _supply_report_with_armies(hi,houses[hi].get("armies",[]))

func _supply_report_with_armies(hi: int, armies: Array) -> Dictionary:
	var capacities := {}
	var bonuses := {}
	for p in provinces:
		var local := _province_local_supply(p,hi)
		capacities[str(p.id)] = local
		bonuses[str(p.id)] = maxi(0,local - _province_supply_base(p,hi)) if str(p.get("economic_focus","balanced")) == "agriculture" else 0
	var blocked := _supply_blocked(hi)
	var report: Dictionary=SupplyNetworkScript.calculate(provinces,roads,armies,hi,capacities,bonuses,blocked)
	return DepotSupplyScript.apply(report,provinces,adjacency,armies,hi,blocked)

func _supply_blocked(hi: int) -> Dictionary:
	# Zivile Besetzung und militärische Empfänger sind verschiedene Perspektiven:
	# das eigene Frontheer sperrt fremde Produktion, aber nicht seinen Nachschub.
	var result := {}
	for p in provinces:
		if int(p.get("siege",0))>0 and int(p.get("siege_owner",-1))>=0 and int(p.siege_owner)!=hi:
			result[str(p.id)]="Feindliche Belagerung."
	for other in houses.size():
		if other==hi: continue
		for army in houses[other].get("armies",[]):
			if int(army.get("strength",0))>0 and int(army.get("morale",0))>0:
				result[str(army.get("province",""))]="Feindliches Feldheer."
	return result

static func _annual_supply_loss(demand: int, shortfall: int) -> int:
	if demand <= 0 or shortfall <= 0: return 0
	return mini(maxi(1,roundi(shortfall * 0.02)),maxi(1,int(demand / 20)))

## Ein jährliches Verlustbudget je Standort. Kein Mindestverlust je Verband:
## kleine und große Heere teilen Deckung, Import und Verluste proportional.
func _apply_army_supply(i: int) -> void:
	var report := supply_report(i)
	for id in report.regions:
		var region: Dictionary = report.regions[id]
		var demand := int(region.demand)
		var shortfall := int(region.shortfall)
		var loss := _annual_supply_loss(demand,shortfall)
		if loss == 0:
			continue
		var entries: Array = []
		var allocated := 0
		for army in houses[i].get("armies",[]):
			if str(army.province) != str(id) or int(army.strength) <= 0:
				continue
			var numerator: int = int(army.strength) * loss
			var amount: int = numerator / demand
			entries.append({"army":army,"loss":amount,"remainder":numerator % demand,"id":int(army.id)})
			allocated += amount
		entries.sort_custom(func(a,b):return a.remainder > b.remainder if a.remainder != b.remainder else a.id < b.id)
		for index in loss - allocated:
			entries[index].loss = int(entries[index].loss) + 1
		for entry in entries:
			entry.army.strength = maxi(0,int(entry.army.strength) - int(entry.loss))
		_note_for_house(i,"%s: Jährliche Versorgung reicht um %d Mann nicht; %d Mann gehen verloren." % [province(str(id)).name,shortfall,loss])
	_remove_empty_armies(i)

func _apply_trait_effects(i: int) -> void:
	var h: Dictionary = houses[i]
	var traits: Array = h["ruler"].get("traits", [])
	if traits.has("Gelehrsam"):
		_resolve([{
			"edge": "D1", "source": "Dynastie", "target": "Herrschaft",
			"state": "houses[%d].gold" % i, "kind": "gold", "house": i,
			"amount": 2, "reason": "Trait Gelehrsam",
		}])
	if traits.has("Kriegserprobt"):
		var capital: Dictionary = province(str(h.get("capital", "")))
		if not capital.is_empty():
			_resolve([{
				"edge": "D2", "source": "Dynastie", "target": "Krieg",
				"state": "provinces[%s].levy" % str(capital["id"]), "kind": "levy",
				"province": str(capital["id"]), "house": i, "amount": 5,
				"reason": "Trait Kriegserprobt",
			}])

func _apply_legitimacy_effects(i: int) -> void:
	if not is_human_house(i) or int(houses[i]["legitimacy"]) >= 40:
		return
	for j in opinion.size():
		if j == i:
			continue
		_resolve([{
			"edge": "H6", "source": "Herrschaft", "target": "Herrschaft",
			"state": "opinion[%d]" % j, "kind": "opinion", "house": i,
			"index": j, "amount": -2, "reason": "niedrige Legitimität",
		}])
	_resolve([{
		"edge": "H6", "source": "Herrschaft", "target": "Herrschaft",
		"state": "houses[%d].factions[0].loyalty" % i, "kind": "faction_loyalty",
		"house": i, "index": 0, "amount": -5, "reason": "niedrige Legitimität",
	}])

func _apply_faction_pressure(i: int) -> void:
	if faction_power(i) < 60:
		return
	var h: Dictionary = houses[i]
	if int(h["laws"].get("tax", 1)) != 2:
		_resolve([{
			"edge": "H7", "source": "Herrschaft", "target": "Herrschaft",
			"state": "houses[%d].laws.tax" % i, "kind": "law", "house": i,
			"law_key": "tax", "law_value": 2, "reason": "Faktionsdruck",
		}])
	var capital: Dictionary = province(str(h.get("capital", "")))
	if not capital.is_empty():
		_resolve([{
			"edge": "H8", "source": "Herrschaft", "target": "Krieg",
			"state": "provinces[%s].levy" % str(capital["id"]), "kind": "levy",
			"house": i, "province": str(capital["id"]), "amount": -10,
			"reason": "Faktionsunruhe",
		}])

func _apply_education_succession(i: int, education: String) -> void:
	if education not in ["martial", "diplomacy", "stewardship", "intrigue"]:
		return
	_resolve([{
		"edge": "D3", "source": "Dynastie", "target": "Herrschaft",
		"state": "houses[%d].ruler.%s" % [i, education], "kind": "ruler_stat",
		"house": i, "stat": education, "amount": 4, "reason": "Erziehung",
	}])
	if education != "martial":
		return
	var capital: Dictionary = province(str(houses[i].get("capital", "")))
	if not capital.is_empty():
		_resolve([{
			"edge": "D4", "source": "Dynastie", "target": "Krieg",
			"state": "provinces[%s].levy" % str(capital["id"]), "kind": "levy",
			"house": i, "province": str(capital["id"]), "amount": 12,
			"reason": "militärische Erziehung",
		}])

func has_claim(province_id: String, house_index: int = -1) -> bool:
	return claim_active(province_id,house_index)

func _add_claim(house_index: int, province_id: String, strength: int = 1) -> bool:
	if province(province_id).is_empty() or has_claim(province_id, house_index):
		return false
	_remove_claim(province_id,house_index)
	var before: int = houses[house_index].get("claims", []).size()
	houses[house_index]["claims"].append({
		"province": province_id, "strength": clampi(strength, 1, 5),
		"expires": _now() + 240,
	})
	if house_index == player:
		record_effect({"edge": "K2", "source": "Krieg", "target": "Herrschaft",
			"state": "houses[%d].claims" % house_index, "kind": "claim",
			"house": house_index, "before": before, "after": before + 1,
			"delta": 1, "reason": "Anspruch"})
	return true

func _remove_claim(province_id: String, house_index: int = -1) -> void:
	var hi: int = player if house_index < 0 else house_index
	if hi < 0 or hi >= houses.size():
		return
	var kept: Array = []
	for claim in houses[hi].get("claims", []):
		if str(claim.get("province", "")) != province_id:
			kept.append(claim)
	houses[hi]["claims"] = kept

func fabricate_claim(province_id: String, house_index: int = -1) -> Dictionary:
	var reason := claim_reason(province_id,house_index)
	if not reason.is_empty(): return _res(false,reason)
	var hi: int = player if house_index < 0 else house_index
	var p := province(province_id)
	houses[hi]["gold"] = int(houses[hi]["gold"]) - 40
	_add_claim(hi, province_id)
	if hi == player:
		note("Ein Anspruch auf %s wird geschmiedet." % p["name"])
	return _res(true, "Anspruch auf %s." % p["name"])

func claim_reason(province_id: String, house_index: int = -1) -> String:
	var hi: int = player if house_index < 0 else house_index
	if hi < 0 or hi >= houses.size():
		return "Ungültiges Haus."
	if has_claim(province_id, hi):
		return "Ein aktiver Anspruch besteht bereits."
	var p := province(province_id)
	if p.is_empty() or int(p["owner"]) == hi:
		return "Anspruch nur auf fremdes Land."
	if int(houses[hi]["gold"]) < 40:
		return "Anspruch schmieden kostet 40 Gold."
	if _is_border_province(hi, province_id): return ""
	return coastal_claim_reason(province_id,hi)

func coastal_claim_reason(province_id: String, house_index: int = -1) -> String:
	return NavalTransportScript.coastal_claim_reason(self,province_id,player if house_index<0 else house_index)

func press_claim(province_id: String, house_index: int = -1) -> Dictionary:
	var hi: int = player if house_index < 0 else house_index
	if not has_claim(province_id, hi):
		return _res(false, "Kein Anspruch vorhanden.")
	_resolve([
		{"edge": "K1", "source": "Krieg", "target": "Herrschaft",
			"state": "houses[%d].legitimacy" % hi, "kind": "legitimacy",
			"house": hi, "amount": 3, "reason": "Anspruch erhoben"},
		{"edge": "K1", "source": "Krieg", "target": "Herrschaft",
			"state": "houses[%d].factions[0].power" % hi, "kind": "faction_power",
			"house": hi, "index": 0, "amount": 5, "reason": "Anspruch erhoben"},
	])
	return _res(true, "Der Anspruch wird öffentlich erhoben.")

func army_raise_strength(province_id: String, house_index: int = -1) -> int:
	var hi: int = player if house_index<0 else house_index
	if hi<0 or hi>=houses.size(): return 0
	var p := province(province_id)
	if p.is_empty() or int(p.owner)!=hi: return 0
	return mini(CampaignLimitsScript.MAX_ARMY_STRENGTH,maxi(100,int(round(float(int(p.levy)/2)*legacy_war_multiplier(hi))))+vassal_levy_bonus(hi))

func raise_army(province_id: String, house_index: int = -1) -> Dictionary:
	var hi: int = player if house_index < 0 else house_index
	if hi < 0 or hi >= houses.size(): return _res(false,"Ungültiges Haus.")
	_remove_empty_armies(hi)
	if not army_for(hi).is_empty(): return _res(false,"Es besteht bereits eine Feldarmee. Marschiere mit ihr weiter.")
	var p := province(province_id)
	if p.is_empty() or int(p["owner"]) != hi:
		return _res(false, "Armee nur im eigenen Land.")
	if int(houses[hi]["gold"]) < 50:
		return _res(false, "Armeeaufstellung kostet 50 Gold.")
	var vassal_levy := vassal_levy_bonus(hi)
	var strength := army_raise_strength(province_id,hi)
	var base_strength: int = strength-vassal_levy
	houses[hi]["gold"] = int(houses[hi]["gold"]) - 50
	houses[hi]["armies"].append({
		"id": houses[hi]["armies"].size() + 1, "province": province_id,
		"strength": strength, "upkeep": maxi(1, int(strength / 250)), "morale": 100,
	})
	if vassal_levy > 0:
		record_effect({"edge": "V2", "source": "Vasall", "target": "Krieg",
			"state": "houses[%d].armies[%d].strength" % [hi, houses[hi]["armies"].size() - 1],
			"kind": "army_strength", "house": hi, "before": base_strength, "after": strength,
			"delta": vassal_levy, "reason": "Vasallenaufgebot"})
	if hi == player:
		note("In %s wird eine Armee von %d Mann aufgestellt." % [p["name"], strength])
	return _res(true, "Armee aufgestellt.")

func _remove_empty_armies(house_index: int) -> void:
	var kept: Array = []
	for army in houses[house_index].get("armies", []):
		if int(army.get("strength", 0)) > 0:
			kept.append(army)
	houses[house_index]["armies"] = kept
	for p in provinces:
		if int(p.get("siege_owner",-1)) == house_index:
			_end_unsupported_siege(str(p.id),house_index)

func army_for(house_index: int = -1) -> Dictionary:
	var hi: int = player if house_index < 0 else house_index
	if hi < 0 or hi >= houses.size() or houses[hi]["armies"].is_empty():
		return {}
	return houses[hi]["armies"][0]

## Alte Spielstände dürfen mehrere Armeen enthalten. Die aktive Armee ist die
## erste der unverändert erhaltenen Liste; Umordnen ist keine Monatsaktion.
func select_army(army_id: int, house_index: int = -1) -> Dictionary:
	var hi: int = player if house_index < 0 else house_index
	if hi < 0 or hi >= houses.size() or army_id <= 0:
		return _res(false, "Ungültige Armeeauswahl.")
	var armies: Array = houses[hi]["armies"]
	var found := -1
	for index in armies.size():
		if int(armies[index].get("id", -1)) == army_id:
			if found >= 0:
				return _res(false, "Armee-ID ist nicht eindeutig.")
			found = index
	if found < 0:
		return _res(false, "Diese Armee gehört nicht zu deinem Haus.")
	if found > 0:
		var army: Dictionary = armies.pop_at(found)
		armies.push_front(army)
	return _res(true, "Feldarmee ausgewählt.")

func march_reason(province_id: String, house_index: int = -1) -> String:
	var hi: int = player if house_index < 0 else house_index
	if hi < 0 or hi >= houses.size(): return "Ungültiges Haus."
	var army := army_for(hi)
	if army.is_empty(): return "Keine Feldarmee aufgestellt."
	if int(army.strength) <= 0: return "Die Armee ist nicht kampffähig."
	var p := province(province_id)
	if p.is_empty(): return "Ungültiges Ziel."
	if str(army.province) == province_id: return "Die Armee steht bereits hier."
	if not neighbours(str(army.province)).has(province_id): return "Nur unmittelbar benachbarte Regionen sind erreichbar."
	if int(army.get("last_siege_month",-1)) == _now(): return "Die Armee hat diesen Monat bereits gehandelt."
	if int(p.owner) != hi:
		if int(army.morale)<=0: return "Ein demoralisiertes Heer kann nur ins eigene Land zurückkehren."
		if not has_claim(province_id,hi): return "Fremdes Land braucht einen Anspruch."
		if opinion_value(hi,int(p.owner)) >= 60: return "Die gute Beziehung verhindert feindlichen Einmarsch."
		if truce_until(int(p.owner),hi)>_now(): return "Ein Waffenstillstand gilt."
	return ""

func can_march(province_id: String, house_index: int = -1) -> bool:
	return march_reason(province_id,house_index)==""

## Versorgung am Ziel bei unveränderter Weltlage und gemeinsamem Standort.
func march_preview(province_id: String, house_index: int = -1) -> Dictionary:
	var hi := player if house_index < 0 else house_index
	var reason := march_reason(province_id,hi)
	if not reason.is_empty(): return {"ok":false,"reason":reason}
	var armies: Array = houses[hi].armies.duplicate()
	var advancing: Dictionary = armies[0].duplicate()
	var origin := str(advancing.province)
	advancing.province = province_id
	armies[0] = advancing
	var report := _supply_report_with_armies(hi,armies)
	var supply: Dictionary = report.regions[province_id]
	var depots: Array[String] = []
	for delivery in report.frontier_deliveries:
		var depot := str(delivery.depot)
		if delivery.to == province_id and not depots.has(depot):
			depots.append(depot)
	return {"ok":true,"origin":origin,"target":province_id,"supply":supply,
		"depots":depots,"annual_loss":_annual_supply_loss(int(supply.demand),int(supply.shortfall)),
		"annual_in_months":int(SiegeRulesScript.RULES.annual_months)-month+1}

func march_army(province_id: String, house_index: int = -1) -> Dictionary:
	var hi: int = player if house_index < 0 else house_index
	var reason := march_reason(province_id, hi)
	if reason != "":
		return _res(false, reason)
	var army := army_for(hi)
	var origin := str(army.province)
	army.province = province_id
	army.last_siege_month = _now()
	_end_unsupported_siege(origin,hi)
	_note_for_house(hi, "Feldarmee marschiert nach %s." % province(province_id).name)
	return _res(true, "Feldarmee ist in %s eingetroffen." % province(province_id).name)

# --- Seekrieg ------------------------------------------------------------

func is_coastal(province_id: String) -> bool:
	if not province(province_id).is_empty() and naval_routes().is_port(province_id): return true
	return data.is_coastal(province_id)

func naval_routes() -> RefCounted:
	return NavalTransportScript.shared_routes()

func naval_transport_preview(target_id: String, house_index: int = -1) -> Dictionary:
	return NavalTransportScript.preview(self,target_id,player if house_index<0 else house_index)

func transport_army(target_id: String, house_index: int = -1) -> Dictionary:
	var hi: int = player if house_index<0 else house_index
	var preview := naval_transport_preview(target_id,hi)
	if not preview.ok: return _res(false,str(preview.reason))
	var army := army_for(hi)
	var fleet := fleet_for(hi)
	var origin := str(army.province)
	var target := province(target_id)
	army.last_siege_month = _now()
	fleet.last_naval_month = _now()
	var battle_text := ""
	if int(target.owner)!=hi:
		var defender := _defending_fleet(target_id,int(target.owner))
		if not defender.is_empty():
			var battle := _naval_battle(fleet,hi,defender,int(target.owner))
			battle_text = str(battle.get("msg",""))
			if not bool(battle.get("won",false)):
				return _transport_resolved(hi,false,battle_text+" Keine Landung; das Heer bleibt am Abfahrtsufer.")
	# Die ursprüngliche Referenz bleibt maßgeblich, auch wenn die Flottenliste
	# nach Versenkung eine andere erste Legacy-Flotte enthalten sollte.
	if int(fleet.get("ships",0))<=0 or int(fleet.get("ships",0))*int(NavalTransportScript.RULES.soldiers_per_ship)<int(army.strength) or int(fleet.get("morale",0))<int(NavalTransportScript.RULES.minimum_fleet_morale):
		return _transport_resolved(hi,false,battle_text+" Das verbliebene Geleit reicht nicht für die Landung; das Heer bleibt am Abfahrtsufer.")
	army.province = target_id
	fleet.province = target_id
	fleet.station = target_id
	_end_unsupported_siege(origin,hi)
	return _transport_resolved(hi,true,battle_text+" Heer und Geleit sind in %s gelandet. Belagerung frühestens im nächsten Monat." % str(target.name))

func _transport_resolved(hi: int, landed: bool, text: String) -> Dictionary:
	_note_for_house(hi,text.strip_edges())
	var result := _res(true,text.strip_edges())
	result.landed = landed
	return result

func _supported_siege_owner(province_id: String) -> int:
	var p := province(province_id)
	if p.is_empty() or int(p.get("siege",0))<=0: return -1
	var hi := int(p.get("siege_owner",-1))
	if hi<0 or hi>=houses.size() or int(p.owner)==hi: return -1
	for army in houses[hi].get("armies",[]):
		if str(army.get("province",""))==province_id and int(army.get("strength",0))>0 and int(army.get("morale",0))>0: return hi
	return -1

func _end_unsupported_siege(origin: String, hi: int) -> void:
	var p := province(origin)
	if p.is_empty() or int(p.get("siege_owner",-1))!=hi or int(p.get("siege",0))<=0: return
	if _supported_siege_owner(origin)==hi: return
	p.siege = 0
	p.siege_owner = -1

func fleet_for(house_index: int = -1) -> Dictionary:
	var hi: int = player if house_index < 0 else house_index
	if hi < 0 or hi >= houses.size() or houses[hi].get("fleets", []).is_empty():
		return {}
	return houses[hi]["fleets"][0]

func can_raise_fleet(province_id: String, house_index: int = -1) -> bool:
	var hi: int = player if house_index < 0 else house_index
	if hi < 0 or hi >= houses.size():
		return false
	var p := province(province_id)
	if p.is_empty() or int(p["owner"]) != hi:
		return false
	if not is_coastal(province_id):
		return false
	if not fleet_for(hi).is_empty():
		return false
	return int(houses[hi]["gold"]) >= FLEET_COST

func fleet_raise_ships(province_id: String, house_index: int = -1) -> int:
	var hi: int = player if house_index<0 else house_index
	if hi<0 or hi>=houses.size(): return 0
	var p := province(province_id)
	if p.is_empty() or int(p.owner)!=hi or not is_coastal(province_id): return 0
	return clampi(8+int(p.dev)+int(int(p.levy)/180)+int(int(houses[hi].ruler.get("martial",0))/3),8,24)

func raise_fleet(province_id: String, house_index: int = -1) -> Dictionary:
	var hi: int = player if house_index < 0 else house_index
	if not can_raise_fleet(province_id, hi):
		return _res(false, "Flotte nur in einer eigenen Küstenprovinz ohne bestehende Flotte (60 Gold).")
	var p := province(province_id)
	var h: Dictionary = houses[hi]
	var ships := fleet_raise_ships(province_id,hi)
	h["gold"] = int(h["gold"]) - FLEET_COST
	h["fleets"].append({
		"id": h["fleets"].size() + 1, "province": province_id, "station": province_id,
		"ships": ships, "upkeep": maxi(1, int(ceil(float(ships) / 10.0))), "morale": 100,
		"last_naval_month":-1,
	})
	if hi == player:
		note("In %s wird eine Flotte von %d Schiffen aufgestellt." % [p["name"], ships])
	return _res(true, "Flotte aufgestellt.")

## Eine Flotte kann nur in benachbarten Küstengewässern operieren. Die
## Königreichsnachbarschaft bildet dabei die Seekarte ab, ohne einen zweiten
## Seazonen-Graphen zu pflegen.
func _maritime_reachable(origin_id: String, target_id: String) -> bool:
	var origin := province(origin_id)
	var target := province(target_id)
	if origin.is_empty() or target.is_empty():
		return false
	if str(origin["kingdom"]) == str(target["kingdom"]):
		return true
	var neighbours: Array = data.kingdom_neighbours().get(str(origin["kingdom"]), [])
	return neighbours.has(str(target["kingdom"]))

func can_blockade(province_id: String, house_index: int = -1) -> bool:
	return blockade_reason(province_id,house_index).is_empty()

func blockade_reason(province_id: String, house_index: int = -1) -> String:
	var hi: int = player if house_index < 0 else house_index
	if hi < 0 or hi >= houses.size():
		return "Ungültiges Haus."
	var target := province(province_id)
	if target.is_empty() or int(target["owner"]) == hi:
		return "Blockade nur an einer fremden Küste."
	if not is_coastal(province_id):
		return "Das Ziel hat keine Küste."
	var fleet := fleet_for(hi)
	var reason := NavalTransportScript.fleet_availability_reason(self,fleet,hi)
	if not reason.is_empty(): return reason
	if int(fleet.get("last_naval_month",-1))==_now(): return "Die Flotte hat diesen Monat bereits gehandelt."
	if not _maritime_reachable(str(fleet.get("province", "")), province_id):
		return "Das Blockadeziel ist außer Reichweite."
	if truce_until(int(target["owner"]), hi) > _now():
		return "Ein Waffenstillstand sperrt die Blockade."
	if int(target.get("blockade", 0)) > 0 and int(target.get("blockade_owner", -1)) != hi:
		return "Eine andere Flotte blockiert diese Küste bereits."
	return ""

func blockade(province_id: String, house_index: int = -1) -> Dictionary:
	var hi: int = player if house_index < 0 else house_index
	var reason := blockade_reason(province_id,hi)
	if not reason.is_empty(): return _res(false,reason)
	var h: Dictionary = houses[hi]
	var target := province(province_id)
	var fleet := fleet_for(hi)
	fleet.last_naval_month = _now()
	var defender: int = int(target["owner"])
	var defending_fleet := _defending_fleet(province_id, defender)
	var battle_text := ""
	if not defending_fleet.is_empty():
		var battle := _naval_battle(fleet, hi, defending_fleet, defender)
		battle_text = str(battle.get("msg", ""))
		if not bool(battle.get("won", false)):
			_note_for_houses([hi, defender], "Seeschlacht vor %s: %s" % [target["name"], battle_text])
			var repelled := _res(true,battle_text)
			repelled.blockaded = false
			return repelled
	target["blockade"] = BLOCKADE_MONTHS
	target["blockade_owner"] = hi
	target["levy"] = maxi(40, int(int(target["levy"]) * 0.9))
	fleet["station"] = province_id
	fleet["morale"] = mini(100, int(fleet.get("morale", 100)) + 3)
	var loot: int = mini(8 + int(target["dev"]) * 3, int(houses[defender]["gold"]))
	if loot > 0:
		houses[defender]["gold"] = int(houses[defender]["gold"]) - loot
		h["gold"] = int(h["gold"]) + loot
	h["prestige"] = int(h["prestige"]) + 3
	var prefix := ""
	if battle_text != "":
		prefix = battle_text + " "
	_note_for_houses([hi, defender], "%sDie Küste von %s wird blockiert (%d Monate, %d Gold Beute)." % [prefix, target["name"], BLOCKADE_MONTHS, loot])
	var result := _res(true, "Küste von %s blockiert." % target["name"])
	result.blockaded = true
	return result

func _defending_fleet(province_id: String, house_index: int) -> Dictionary:
	if house_index < 0 or house_index >= houses.size():
		return {}
	for fleet in houses[house_index].get("fleets", []):
		if int(fleet.get("ships", 0)) <= 0:
			continue
		if str(fleet.get("station", fleet.get("province", ""))) == province_id:
			return fleet
	return {}

func _naval_battle(attacker: Dictionary, attacker_house: int, defender: Dictionary, defender_house: int) -> Dictionary:
	var attack_roll: float = randf_range(0.85, 1.15)
	if attack_roll_override >= 0.0:
		attack_roll = attack_roll_override
	var attack_power: float = float(attacker.get("ships", 0)) * (0.8 + float(attacker.get("morale", 100)) / 200.0 + float(houses[attacker_house]["ruler"].get("martial", 8)) / 40.0) * attack_roll
	var defense_power: float = float(defender.get("ships", 0)) * (0.8 + float(defender.get("morale", 100)) / 200.0 + float(houses[defender_house]["ruler"].get("martial", 8)) / 40.0) * randf_range(0.85, 1.15)
	if attack_power >= defense_power:
		var defender_before: int = int(defender.get("ships", 0))
		var defender_loss: int = maxi(2, int(round(float(defender_before) * 0.55)))
		var attacker_loss: int = maxi(1, int(round(float(defender_before) * 0.25)))
		defender["ships"] = maxi(0, defender_before - defender_loss)
		attacker["ships"] = maxi(0, int(attacker.get("ships", 0)) - attacker_loss)
		defender["morale"] = maxi(0, int(defender.get("morale", 100)) - 25)
		attacker["morale"] = mini(100, int(attacker.get("morale", 100)) + 5)
		var msg := "Seesieg: %d Schiffe verloren, %d feindliche versenkt." % [attacker_loss, defender_loss]
		if int(defender["ships"]) <= 0:
			_sink_fleet(defender_house, defender)
		if int(attacker["ships"]) <= 0:
			_sink_fleet(attacker_house, attacker)
		return {"won": int(attacker["ships"]) > 0, "msg": msg}
	var attacker_before: int = int(attacker.get("ships", 0))
	var attacker_loss: int = maxi(2, int(round(float(attacker_before) * 0.5)))
	var defender_loss: int = maxi(1, int(round(float(attacker_before) * 0.15)))
	attacker["ships"] = maxi(0, attacker_before - attacker_loss)
	defender["ships"] = maxi(1, int(defender.get("ships", 0)) - defender_loss)
	attacker["morale"] = maxi(0, int(attacker.get("morale", 100)) - 25)
	defender["morale"] = mini(100, int(defender.get("morale", 100)) + 3)
	var lost_msg := "Seeniederlage: %d Schiffe verloren." % attacker_loss
	if int(attacker["ships"]) <= 0:
		_sink_fleet(attacker_house, attacker)
	return {"won": false, "msg": lost_msg}

func _sink_fleet(house_index: int, fleet: Dictionary) -> void:
	if house_index < 0 or house_index >= houses.size():
		return
	var kept: Array = []
	for item in houses[house_index].get("fleets", []):
		if int(item.get("id", -1)) != int(fleet.get("id", -2)):
			kept.append(item)
	houses[house_index]["fleets"] = kept
	for p in provinces:
		if int(p.get("blockade_owner",-1))==house_index and int(p.get("blockade",0))>0 and _defending_fleet(str(p.id),house_index).is_empty():
			_release_blockade(p)
	_note_for_house(house_index, "Die eigene Flotte ist versenkt worden.")

func _clear_blockades(house_index: int) -> void:
	for p in provinces:
		if int(p.get("blockade_owner", -1)) == house_index and int(p.get("blockade", 0)) > 0:
			_release_blockade(p)

func _release_blockade(p: Dictionary) -> void:
	var province_id: String = str(p.get("id", ""))
	var blockader: int = int(p.get("blockade_owner", -1))
	p["blockade"] = 0
	p["blockade_owner"] = -1
	if blockader < 0 or blockader >= houses.size():
		return
	for fleet in houses[blockader].get("fleets", []):
		if str(fleet.get("station", "")) == province_id:
			fleet["station"] = str(fleet.get("province", province_id))

func _tick_naval() -> void:
	for p in provinces:
		var months: int = int(p.get("blockade", 0))
		if months <= 0:
			continue
		var blockader: int = int(p.get("blockade_owner", -1))
		var target_owner: int = int(p["owner"])
		if blockader < 0 or blockader >= houses.size() or blockader == target_owner:
			_release_blockade(p)
			continue
		months -= 1
		p["blockade"] = months
		if months <= 0:
			_release_blockade(p)
			_note_for_houses([blockader, target_owner], "Die Blockade von %s endet." % str(p["name"]))
			continue
		var loot: int = mini(3 + int(p.get("dev", 1)), int(houses[target_owner]["gold"]))
		if loot > 0:
			houses[target_owner]["gold"] = int(houses[target_owner]["gold"]) - loot
			houses[blockader]["gold"] = int(houses[blockader]["gold"]) + loot
		p["levy"] = maxi(40, int(p["levy"]) - maxi(5, int(int(p["levy"]) * 0.02)))

func _apply_fleet_upkeep(i: int) -> void:
	var h: Dictionary = houses[i]
	var kept: Array = []
	for fleet in h.get("fleets", []):
		var cost: int = int(fleet.get("upkeep", 1))
		if int(h["gold"]) >= cost:
			h["gold"] = int(h["gold"]) - cost
			fleet["morale"] = mini(100, int(fleet.get("morale", 100)) + 5)
			kept.append(fleet)
		else:
			fleet["morale"] = maxi(0, int(fleet.get("morale", 100)) - 20)
			fleet["ships"] = maxi(0, int(fleet.get("ships", 0)) - 1)
			_note_for_house(i, "Der Flottenunterhalt ist nicht bezahlt; Schiffe desertieren.")
			if int(fleet["ships"]) > 0:
				kept.append(fleet)
	h["fleets"] = kept
	if kept.is_empty():
		_clear_blockades(i)

func siege_preview(province_id: String, house_index: int = -1) -> Dictionary:
	return SiegeRulesScript.preview(self,province_id,player if house_index==-1 else house_index)

func can_siege(province_id: String, house_index: int = -1) -> bool:
	return bool(siege_preview(province_id,house_index).ok)

func siege_reason(province_id: String, house_index: int = -1) -> String:
	return str(siege_preview(province_id,house_index).reason)

func advance_siege(province_id: String, house_index: int = -1) -> Dictionary:
	var preview := siege_preview(province_id,house_index)
	if not bool(preview.ok): return _res(false,str(preview.reason))
	var hi := player if house_index==-1 else house_index
	var p := province(province_id)
	var army := army_for(hi)
	var origin := str(army.province)
	p.siege = int(preview.current)
	army.province = province_id
	army.last_siege_month = _now()
	if origin!=province_id: _end_unsupported_siege(origin,hi)
	_resolve([{
		"edge":"K4" if hi==player else "AI4","source":"Krieg","target":"Krieg",
		"state":"provinces[%s].siege" % province_id,"kind":"siege","house":hi,
		"province":province_id,"amount":int(preview.progress),
		"reason":"Feldheer %d, Festungsbonus %d, Versorgung %d%%" % [int(preview.effective_strength),int(preview.fort_bonus),roundi(float(preview.coverage)*100.0)]
	}])
	if int(p.siege)>=100:
		_capture_province(province_id,hi)
		return _res(true,"%s fällt." % str(p.name))
	var msg := "Belagerung von %s: %d%% (+%d)." % [str(p.name),int(p.siege),int(preview.progress)]
	_note_for_house(hi,msg)
	return _res(true,msg)

func _capture_reaction(owner: int, attacker: int) -> void:
	if owner == attacker:
		return
	if human_houses.is_empty():
		# Einzelspieler besitzt nur die Beziehungstabelle der aktiven Perspektive.
		if owner == player:
			set_opinion_value(player, attacker, maxi(-100, opinion_value(player, attacker) - 30))
		elif attacker == player:
			set_opinion_value(player, owner, maxi(-100, opinion_value(player, owner) - 30))
	else:
		set_opinion_value(owner, attacker, maxi(-100, opinion_value(owner, attacker) - 30))
		set_opinion_value(attacker, owner, maxi(-100, opinion_value(attacker, owner) - 30))
	_note_for_houses([owner, attacker], "Eroberung: Die Beziehung zwischen %s und %s verschlechtert sich um 30." % [houses[owner].name, houses[attacker].name])

func _capture_province(province_id: String, new_owner: int, announce: bool = true, building_damage: bool = true) -> void:
	var p := province(province_id)
	if p.is_empty():
		return
	if int(p.owner)!=new_owner:
		p.regional_project={}
		for trade in material_trades.duplicate(true):
			if province_id in [str(trade.from),str(trade.to)]:
				material_trades=material_trades.filter(func(item):return int(item.id)!=int(trade.id))
				_note_for_houses([int(trade.seller),int(trade.buyer)],"Baustoffvertrag durch Besitzerwechsel beendet.")
		for index in range(roads.size()-1,-1,-1):
			var road: Dictionary=roads[index]
			if not road.get("construction",{}).is_empty() and province_id in [str(road.from),str(road.to)]:
				_note_for_house(int(road.builder),"Straßenbaustelle durch Besitzverlust aufgegeben; örtliche Vorräte bleiben erhalten.")
				roads.remove_at(index)
	_capture_reaction(int(p.owner), new_owner)
	if int(p.get("blockade", 0)) > 0:
		_release_blockade(p)
	p["owner"] = new_owner
	p["levy"] = int(int(p["levy"]) * 0.6)
	p["siege"] = 0
	p["siege_owner"] = -1
	_remove_claim(province_id, new_owner)
	_resolve([{
		"edge": "K5", "source": "Krieg", "target": "Welt",
		"state": "provinces[%s].dev" % province_id, "kind": "dev",
		"house": new_owner, "province": province_id, "amount": -1,
		"reason": "Belagerungsschaden",
	}])
	for key in BUILDING_KEYS:
		if building_damage and int((p.get("buildings", {}) as Dictionary).get(key, 0)) > 0:
			var old_level := int(p.buildings[key])
			_resolve([{
				"edge": "K5", "source": "Krieg", "target": "Welt",
				"state": "provinces[%s].buildings.%s" % [province_id, key], "kind": "building",
				"house": new_owner, "province": province_id, "building": key, "amount": -1,
				"reason": "Belagerungsschaden",
			}])
			if key=="walls" and int(p.buildings.walls)<old_level:
				_resolve([{"edge":"K5","source":"Krieg","target":"Welt",
					"state":"provinces[%s].defense" % province_id,"kind":"defense",
					"house":new_owner,"province":province_id,"amount":-(5+old_level*5),
					"reason":"Zerstörte Mauerstufe"}])
			break
	if announce: _note_for_house(new_owner, "Die Belagerung nimmt %s ein." % p["name"])

func peace_reason(target_house: int, house_index: int = -1) -> String:
	var hi: int = player if house_index < 0 else house_index
	if hi < 0 or hi >= houses.size():
		return "Ungültiges Haus."
	if target_house < 0 or target_house >= houses.size() or target_house == hi:
		return "Ungültiger Friedenspartner."
	if truce_until(target_house, hi) > _now():
		return "Es gilt bereits ein Waffenstillstand; noch %d Monate." % (truce_until(target_house, hi) - _now())
	return ""

func make_peace(target_house: int, house_index: int = -1) -> Dictionary:
	var reason := peace_reason(target_house, house_index)
	if reason != "":
		return _res(false, reason)
	var hi: int = player if house_index < 0 else house_index
	var h: Dictionary = houses[hi]
	_resolve([
		{"edge": "K6", "source": "Krieg", "target": "Diplomatie",
			"state": "houses[%d].truces[%d]" % [hi, target_house], "kind": "truce",
			"house": hi, "target_house": target_house, "amount": 24, "reason": "Frieden"},
		{"edge": "K6", "source": "Krieg", "target": "Herrschaft",
			"state": "opinion[%d]" % target_house, "kind": "opinion", "house": hi,
			"index": target_house, "amount": 10, "reason": "Frieden"},
	])
	for p in provinces:
		var besieger := int(p.get("siege_owner",-1))
		if (besieger==hi and int(p.owner)==target_house) or (besieger==target_house and int(p.owner)==hi):
			p.siege = 0
			p.siege_owner = -1
		var blockader: int = int(p.get("blockade_owner", -1))
		if int(p.get("blockade", 0)) <= 0:
			continue
		if (blockader == hi and int(p["owner"]) == target_house) or (blockader == target_house and int(p["owner"]) == hi):
			_release_blockade(p)
	if h["spouse"].is_empty() and randf() < 0.5:
		h["spouse"] = _make_spouse_for(hi, target_house)
	if hi == player:
		note("Frieden mit %s; die Grenzen beruhigen sich." % houses[target_house]["name"])
	return _res(true, "Frieden geschlossen.")

func truce_until(target_house: int, house_index: int = -1) -> int:
	var hi: int = player if house_index < 0 else house_index
	if hi < 0 or hi >= houses.size():
		return 0
	return int(houses[hi].get("truces", {}).get(str(target_house), 0))

func discover_secret(target_house: int, house_index: int = -1) -> Dictionary:
	var hi: int = player if house_index < 0 else house_index
	if target_house < 0 or target_house >= houses.size() or target_house == hi:
		return _res(false, "Ungültiges Ziel für ein Geheimnis.")
	for secret in houses[hi]["secrets"]:
		if int(secret.get("target", -1)) == target_house:
			return _res(false, "Geheimnis bereits bekannt.")
	houses[hi]["secrets"].append({
		"id": "secret_%d_%d" % [hi, target_house], "target": target_house,
		"kind": "scandal", "known": true,
	})
	return _res(true, "Ein Geheimnis wird aufgedeckt.")

func expose_secret(target_house: int, house_index: int = -1) -> Dictionary:
	var hi: int = player if house_index < 0 else house_index
	var found: Dictionary = {}
	for secret in houses[hi]["secrets"]:
		if int(secret.get("target", -1)) == target_house:
			found = secret
			break
	if found.is_empty():
		return _res(false, "Kein Geheimnis vorhanden.")
	houses[hi]["secrets"].erase(found)
	var edge: String = "D7" if hi == player else "AI5"
	_resolve([
		{"edge": edge, "source": "Dynastie", "target": "Herrschaft",
			"state": "scandal", "kind": "scandal", "house": hi,
			"amount": 1, "reason": "Geheimnis veröffentlicht"},
		{"edge": edge, "source": "Dynastie", "target": "Herrschaft",
			"state": "opinion[%d]" % target_house, "kind": "opinion",
			"house": hi, "index": target_house, "amount": -15,
			"reason": "Geheimnis veröffentlicht"},
	])
	if not bool(disabled_edges.get("D8", false)):
		var target_capital: String = str(houses[target_house].get("capital", ""))
		if target_capital != "" and _add_claim(hi, target_capital):
			record_effect({"edge": "D8", "source": "Dynastie", "target": "Krieg",
				"state": "houses[%d].claims" % hi, "kind": "claim", "house": hi,
				"before": 0, "after": 1, "delta": 1, "reason": "Geheimnis als Anspruch"})
	return _res(true, "Das Geheimnis wird ausgenutzt.")

func is_border_province(house_index: int, province_id: String) -> bool:
	return _is_border_province(house_index, province_id)

func _is_border_province(house_index: int, province_id: String) -> bool:
	for p in provinces:
		if int(p["owner"]) == house_index and neighbours(str(p["id"])).has(province_id):
			return true
	return false

func _ai_claim_target(house_index: int) -> String:
	return NavalCampaignScript.claim_target(self,house_index)

# --- Familie -------------------------------------------------------------

func _now() -> int:
	# Einsbasierte Altfristen und Chronikwerte behalten ihre Bedeutung.
	return calendar_index() + 1

func _cooldown_left(key: String) -> int:
	return int(cooldowns.get(key, 0)) - _now()

func _set_cooldown(key: String, months: int) -> void:
	cooldowns[key] = _now() + months

func _chance(kind: String, target: int) -> float:
	var r: Dictionary = house()["ruler"]
	var guile_bonus: float = 0.03 * float(legacy_level("guile", player)) + spymaster_intrigue_bonus(player)
	match kind:
		"marry":
			return clampf(0.45 + int(r["diplomacy"]) * 0.02 + int(house()["prestige"]) * 0.0015 + int(opinion[target]) * 0.004, 0.10, 0.95)
		"seduce":
			var t: Dictionary = houses[target]["ruler"]
			return clampf(0.25 + int(r["diplomacy"]) * 0.02 + int(r["intrigue"]) * 0.025 - int(t["intrigue"]) * 0.015 + int(opinion[target]) * 0.002 + guile_bonus, 0.05, 0.90)
		"murder":
			var m: Dictionary = houses[target]["ruler"]
			return clampf(0.12 + int(r["intrigue"]) * 0.035 - int(m["intrigue"]) * 0.02 + (100 - int(m["health"])) * 0.002 + guile_bonus, 0.05, 0.85)
		"kidnap":
			var k: Dictionary = houses[target]["ruler"]
			return clampf(0.20 + int(r["martial"]) * 0.02 + int(r["intrigue"]) * 0.02 - int(k["martial"]) * 0.01 + guile_bonus, 0.05, 0.85)
	return 0.0

func action_chance(kind: String, target: int) -> float:
	return _chance(kind, target)

func action_cost(kind: String) -> int:
	match kind:
		"marry":
			return 30
		"seduce":
			return 20
		"murder":
			return 60
		"kidnap":
			return 45
	return 0

func can_action(kind: String, target: int) -> bool:
	match kind:
		"marry":
			return can_marry(target)
		"seduce":
			return can_seduce(target)
		"murder":
			return can_murder(target)
		"kidnap":
			return can_kidnap(target)
	return false

func do_action(kind: String, target: int) -> Dictionary:
	match kind:
		"marry":
			return marry(target)
		"seduce":
			return seduce(target)
		"murder":
			return murder(target)
		"kidnap":
			return kidnap(target)
	return _res(false, "Unbekannte Aktion.")

func _make_spouse(target: int) -> Dictionary:
	return _make_spouse_for(player, target)

func _make_spouse_for(house_index: int, target: int) -> Dictionary:
	var g: String = "f" if str(houses[house_index]["ruler"].get("gender", "m")) == "m" else "m"
	return {
		"name": _random_name(), "age": randi_range(18, 30), "gender": g,
		"martial": randi_range(4, 14), "diplomacy": randi_range(4, 14),
		"stewardship": randi_range(4, 14), "intrigue": randi_range(4, 14),
		"health": randi_range(70, 95), "portrait": _random_portrait(g), "house": target,
	}

func can_marry(target: int) -> bool:
	if game_over or target < 0 or target >= houses.size() or target == player:
		return false
	if not house()["spouse"].is_empty():
		return false
	if int(house()["gold"]) < 30:
		return false
	return _cooldown_left("marry") <= 0

func marry(target: int) -> Dictionary:
	if not can_marry(target):
		return _res(false, "Heirat nicht möglich (unverheiratet, 30 Gold, kein laufender Antrag).")
	house()["gold"] = int(house()["gold"]) - 30
	_set_cooldown("marry", 12)
	if randf() < _chance("marry", target):
		return settle_marriage(target)
	opinion[target] = int(opinion[target]) - 5
	house()["prestige"] = maxi(0, int(house()["prestige"]) - 5)
	note("%s lehnt die Verbindung ab." % houses[target]["name"])
	return _res(false, "Der Antrag wurde abgelehnt.")

func can_bed() -> bool:
	return not game_over and not house()["spouse"].is_empty() and int(house()["pregnant"]) == 0 and _cooldown_left("bed") <= 0

func bed() -> Dictionary:
	if not can_bed():
		return _res(false, "Beilager nicht möglich (Gemahl/in nötig, keine bestehende Schwangerschaft).")
	_set_cooldown("bed", 6)
	var s: Dictionary = house()["spouse"]
	var chance: float = clampf(0.35 + (30 - absi(int(s["age"]) - 26)) * 0.02 + int(house()["ruler"]["health"]) * 0.001, 0.15, 0.85)
	note("%s teilt das Lager mit %s." % [house()["ruler"]["name"], s["name"]])
	if randf() < chance:
		house()["pregnant"] = 9
		note("%s ist schwanger." % s["name"])
		return _res(true, "Das Haus erwartet Nachwuchs.")
	return _res(true, "Diesmal bleibt der Segen aus.")

func can_seduce(target: int) -> bool:
	if game_over or target < 0 or target >= houses.size() or target == player:
		return false
	if int(house()["gold"]) < 20:
		return false
	return _cooldown_left("seduce_%d" % target) <= 0

func seduce(target: int) -> Dictionary:
	if not can_seduce(target):
		return _res(false, "Verführen nicht möglich (20 Gold, Abklingzeit).")
	house()["gold"] = int(house()["gold"]) - 20
	_set_cooldown("seduce_%d" % target, 12)
	var t: Dictionary = houses[target]
	if randf() < _chance("seduce", target):
		house()["lover_house"] = target
		house()["prestige"] = int(house()["prestige"]) + 8
		opinion[target] = int(opinion[target]) + 12
		note("%s gewinnt das Vertrauen von %s." % [house()["ruler"]["name"], t["ruler"]["name"]])
		var g1: String = str(house()["ruler"]["gender"])
		var g2: String = str(t["ruler"]["gender"])
		if g1 != g2 and int(house()["ruler"]["age"]) < 45 and int(t["ruler"]["age"]) < 45 and randf() < 0.35:
			house()["pregnant"] = 9
			scandal += 1
			note("Eine heimliche Schwangerschaft entsteht.")
		return _res(true, "Die Verführung gelingt.")
	if randf() < 0.5:
		opinion[target] = int(opinion[target]) - 15
		house()["prestige"] = maxi(0, int(house()["prestige"]) - 8)
		note("Der Annäherungsversuch wird öffentlich.")
	return _res(false, "Die Verführung scheitert.")

func can_murder(target: int) -> bool:
	if game_over or target < 0 or target >= houses.size() or target == player:
		return false
	if int(house()["gold"]) < 60:
		return false
	return _cooldown_left("murder_%d" % target) <= 0

func murder(target: int) -> Dictionary:
	if not can_murder(target):
		return _res(false, "Mord nicht möglich (60 Gold, Abklingzeit).")
	house()["gold"] = int(house()["gold"]) - 60
	_set_cooldown("murder_%d" % target, 18)
	var victim: String = str(houses[target]["ruler"]["name"])
	if randf() < _chance("murder", target):
		note("Ein Dolch im Dunkeln beendet das Leben von %s." % victim)
		_succession(target)
		house()["prestige"] = int(house()["prestige"]) + 5
		if randf() < 0.4:
			for i in opinion.size():
				opinion[i] = int(opinion[i]) - 15
			house()["prestige"] = maxi(0, int(house()["prestige"]) - 15)
			note("Der Mord wird aufgedeckt. Dein Ruf leidet.")
		return _res(true, "%s ist tot." % victim)
	if randf() < 0.5:
		opinion[target] = int(opinion[target]) - 30
		house()["prestige"] = maxi(0, int(house()["prestige"]) - 10)
		note("Der Anschlag auf %s schlägt fehl und wird bekannt." % victim)
	return _res(false, "Der Anschlag scheitert.")

func can_kidnap(target: int) -> bool:
	if game_over or target < 0 or target >= houses.size() or target == player:
		return false
	if int(house()["gold"]) < 45:
		return false
	return _cooldown_left("kidnap_%d" % target) <= 0

func kidnap(target: int) -> Dictionary:
	if not can_kidnap(target):
		return _res(false, "Entführung nicht möglich (45 Gold, Abklingzeit).")
	house()["gold"] = int(house()["gold"]) - 45
	_set_cooldown("kidnap_%d" % target, 18)
	if randf() < _chance("kidnap", target):
		var g: String = "f" if randf() < 0.5 else "m"
		captive = {"house": target, "name": _random_name(), "gender": g, "months": 12}
		opinion[target] = int(opinion[target]) - 20
		house()["prestige"] = int(house()["prestige"]) + 5
		note("%s fällt in die Hände deiner Späher." % captive["name"])
		return _res(true, "Die Entführung gelingt.")
	opinion[target] = int(opinion[target]) - 20
	house()["prestige"] = maxi(0, int(house()["prestige"]) - 10)
	note("Die Entführung scheitert und erzürnt %s." % houses[target]["name"])
	return _res(false, "Die Entführung scheitert.")

func can_ransom() -> bool:
	return not game_over and not captive.is_empty()

func ransom_captive() -> Dictionary:
	if not can_ransom():
		return _res(false, "Kein Gefangener.")
	var ci: int = int(captive["house"])
	var n: String = str(captive["name"])
	house()["gold"] = int(house()["gold"]) + 80
	house()["prestige"] = int(house()["prestige"]) + 5
	opinion[ci] = int(opinion[ci]) - 10
	captive = {}
	note("Lösegeld für %s füllt die Kasse (+80 Gold)." % n)
	return _res(true, "Der Gefangene wird freigelassen.")

func can_force_marry() -> bool:
	if game_over or captive.is_empty() or not house()["spouse"].is_empty():
		return false
	return str(captive.get("gender", "f")) != str(house()["ruler"]["gender"])

func force_marry_captive() -> Dictionary:
	if not can_force_marry():
		return _res(false, "Zwangsheirat nicht möglich.")
	var ci: int = int(captive["house"])
	var s := {
		"name": captive["name"], "age": 22, "gender": captive["gender"],
		"martial": randi_range(4, 14), "diplomacy": randi_range(4, 14),
		"stewardship": randi_range(4, 14), "intrigue": randi_range(4, 14),
		"health": 85, "portrait": _random_portrait(str(captive["gender"])), "house": ci,
	}
	house()["spouse"] = s
	opinion[ci] = int(opinion[ci]) - 30
	house()["prestige"] = maxi(0, int(house()["prestige"]) - 10)
	captive = {}
	note("%s wird gegen den Willen der Ihren vermählt." % s["name"])
	return _res(true, "Die erzwungene Hochzeit findet statt.")

# --- Ereignisse ----------------------------------------------------------

func regional_event_option(option_index: int) -> Dictionary:
	if pending_event==null or not pending_event.has("region"):
		return {}
	return RegionalEventsScript.option(self,pending_event,option_index)

func event_option_reason(option_index: int) -> String:
	if pending_event == null:
		return "Kein offenes Ereignis."
	var options: Array = pending_event["options"]
	if option_index < 0 or option_index >= options.size():
		return "Ungültige Ereignisoption."
	var regional := regional_event_option(option_index)
	if not regional.is_empty():
		return str(regional.reason)
	var cost := maxi(0, -int(options[option_index].get("effects", {}).get("gold", 0)))
	if cost > maxi(0, int(house()["gold"])):
		return "Nicht genug Gold: Diese Entscheidung kostet %d Gold." % cost
	return ""

func event_decline_reason() -> String:
	if pending_event == null:
		return "Kein offenes Ereignis."
	var options: Array = pending_event["options"]
	if options.is_empty():
		return "Keine Ereignisoptionen vorhanden."
	for index in options.size():
		if event_option_reason(index) == "":
			return "Mindestens eine ursprüngliche Entscheidung ist bezahlbar."
	return ""

func decline_event() -> Dictionary:
	var reason := event_decline_reason()
	if reason != "":
		return _res(false, reason)
	note("%s: Die Unterstützung wird derzeit ohne Belohnung abgelehnt." % pending_event["title"])
	pending_event = null
	event_timer = randi_range(7, 14)
	return _res(true, "Unterstützung derzeit abgelehnt.")

func apply_event(option_index: int) -> Dictionary:
	var reason := event_option_reason(option_index)
	if reason != "":
		return _res(false, reason)
	var options: Array = pending_event["options"]
	var opt: Dictionary = options[option_index]
	var title := str(pending_event.title)
	if pending_event.has("region"):
		var result := RegionalEventsScript.option(self,pending_event,option_index,true)
		if not bool(result.ok):
			return result
		title += " · " + str(province(str(pending_event.region)).get("name",pending_event.region))
	else:
		_apply_effects(opt["effects"])
	note("%s: %s" % [title, opt["label"]])
	pending_event = null
	event_timer = randi_range(7, 14)
	return _res(true, "Entscheidung umgesetzt.")

func _apply_effects(e: Dictionary) -> void:
	var h := house()
	if e.has("gold"):
		h["gold"] = maxi(0, int(h["gold"]) + int(e["gold"]))
	if e.has("prestige"):
		h["prestige"] = maxi(0, int(h["prestige"]) + int(e["prestige"]))
	if e.has("health"):
		h["ruler"]["health"] = clampi(int(h["ruler"]["health"]) + int(e["health"]), 10, 100)
	if e.has("levy"):
		var remaining := int(e["levy"])
		for p in provinces:
			if int(p["owner"]) == player:
				var amount: int = mini(maxi(0, int(region_capacity(p).maximum) - int(p.levy)), remaining) if remaining >= 0 else maxi(-int(p.levy), remaining)
				p.levy = int(p.levy) + amount
				remaining -= amount
				if remaining == 0:
					break
	if e.has("dev"):
		for p in provinces:
			if int(p["owner"]) == player:
				p["dev"] = mini(10, int(p["dev"]) + int(e["dev"]))
				break
	if e.has("heir") and h["heir"] == "":
		h["children"].append({"name": _random_name(), "age": 0, "gender": "f" if randf() < 0.5 else "m"})
		_recompute_heir(h)

func undertaking_board(preferred: String = "", house_index: int = -1) -> Dictionary:
	var hi := player if house_index<0 else house_index
	if hi<0 or hi>=houses.size(): return {}
	var state: Dictionary=houses[hi].get("undertaking",ReignUndertakingsScript.empty())
	var board := {"offers":[],"active":state.active.duplicate(),"completed":state.completed.duplicate(),
		"ready":false,"reason":"","steps":[],"reward":{}}
	if not state.active.is_empty():
		board.merge(ReignUndertakingsScript.progress(self,hi,state.active),true)
		board.reward=ReignUndertakingsScript.CATALOG[state.active.id].duplicate()
		return board
	var places: Array=[]
	for p in provinces:
		if int(p.owner)==hi: places.append(str(p.id))
	places.sort()
	if places.has(preferred):
		places.erase(preferred)
		places.push_front(preferred)
	for kind in ReignUndertakingsScript.ORDER:
		var definition: Dictionary=ReignUndertakingsScript.CATALOG[kind]
		var row: Dictionary=definition.duplicate()
		row.merge({"id":kind,"ok":false,"done":state.completed.has(kind),
			"reason":"Hierfür ist derzeit kein eigener geeigneter Ort verfügbar."})
		if row.done:
			row.reason="Bereits abgeschlossen."
		else:
			for id in places:
				var result: Dictionary=ReignUndertakingsScript.offer(self,hi,kind,id)
				if not result.ok: continue
				row.merge(result.plan,true)
				row.ok=true
				row.reason=""
				break
		board.offers.append(row)
	return board

func start_undertaking(kind: String, id: String, house_index: int = -1) -> Dictionary:
	var hi := player if house_index<0 else house_index
	if hi<0 or hi>=houses.size(): return _res(false,"Kein gültiges Haus aktiv.")
	if bool(houses[hi].get("defeated",false)) or (hi==player and game_over):
		return _res(false,"Dieses Haus kann keine Vorhaben mehr annehmen.")
	var state: Dictionary=houses[hi].get("undertaking",ReignUndertakingsScript.empty())
	if not state.active.is_empty(): return _res(false,"Dein Haus verfolgt bereits ein Vorhaben.")
	if state.completed.has(kind): return _res(false,"Dieses Vorhaben wurde bereits abgeschlossen.")
	if int(state.serial)>=ReignUndertakingsScript.MAX_SERIAL: return _res(false,"Keine freie Vorhabenskennung.")
	var checked: Dictionary=ReignUndertakingsScript.offer(self,hi,kind,id)
	if not checked.ok: return _res(false,str(checked.reason))
	state.serial=int(state.serial)+1
	state.active=checked.plan
	state.active.merge({"serial":int(state.serial),"started":calendar_index()})
	houses[hi]["undertaking"]=state
	var title: String=ReignUndertakingsScript.CATALOG[kind].name
	_note_for_house(hi,"%s bei %s angenommen." % [title,str(province(id).name)])
	return _res(true,title+" angenommen.")

func cancel_undertaking(token: int, house_index: int = -1) -> Dictionary:
	var hi := player if house_index<0 else house_index
	if hi<0 or hi>=houses.size(): return _res(false,"Kein gültiges Haus aktiv.")
	var state: Dictionary=houses[hi].get("undertaking",{})
	if int(state.get("active",{}).get("serial",-1))!=token or token<1:
		return _res(false,"Dieses Reichsvorhaben ist nicht mehr aktuell.")
	state.active={}
	_note_for_house(hi,"Reichsvorhaben aufgegeben.")
	return _res(true,"Reichsvorhaben aufgegeben.")

func finish_undertaking(token: int, house_index: int = -1) -> Dictionary:
	var hi := player if house_index<0 else house_index
	if hi<0 or hi>=houses.size(): return _res(false,"Kein gültiges Haus aktiv.")
	if bool(houses[hi].get("defeated",false)) or (hi==player and game_over):
		return _res(false,"Dieses Haus kann keine Vorhaben mehr abschließen.")
	var state: Dictionary=houses[hi].get("undertaking",{})
	var active: Dictionary=state.get("active",{})
	if int(active.get("serial",-1))!=token or token<1:
		return _res(false,"Dieses Reichsvorhaben ist nicht mehr aktuell.")
	var outcome: Dictionary=ReignUndertakingsScript.progress(self,hi,active)
	if not outcome.ready:
		return _res(false,str(outcome.reason) if not str(outcome.reason).is_empty() else "Das Reichsvorhaben ist noch nicht erfüllt.")
	var reward: Dictionary=ReignUndertakingsScript.CATALOG[active.id]
	state.completed[active.id]=calendar_index()
	state.active={}
	houses[hi].gold=int(houses[hi].gold)+int(reward.gold)
	houses[hi].renown=int(houses[hi].renown)+int(reward.renown)
	var notice := "%s abgeschlossen · +%d Gold · +%d Ruhm." % [reward.name,int(reward.gold),int(reward.renown)]
	_note_for_house(hi,notice)
	return _res(true,notice)

func _res(ok: bool, msg: String) -> Dictionary:
	return {"ok": ok, "msg": msg}

# --- Speicherstand -------------------------------------------------------

func snapshot() -> Dictionary:
	var hs: Array = []
	for h in houses:
		var copy: Dictionary = h.duplicate(true)
		var c: Color = h["color"]
		copy["color"] = [c.r, c.g, c.b]
		hs.append(copy)
	var ps: Array = []
	for p in provinces:
		var buildings: Dictionary = {}
		if p.has("buildings") and p["buildings"] is Dictionary:
			buildings = (p["buildings"] as Dictionary).duplicate(true)
		ps.append({
			"id": str(p["id"]), "name": str(p["name"]),
			"owner": int(p["owner"]), "dev": int(p["dev"]),
			"levy": int(p["levy"]), "buildings": buildings,
			"defense": int(p.get("defense", 0)),
			"siege": int(p.get("siege", 0)),
			"siege_owner": int(p.get("siege_owner", -1)),
			"blockade": int(p.get("blockade", 0)),
			"blockade_owner": int(p.get("blockade_owner", -1)),
			"economic_focus":str(p.get("economic_focus","balanced")),
			"focus_changed_month":int(p.get("focus_changed_month",-1)),
			"production":p.production.duplicate(true),
			"provisioning":p.provisioning.duplicate(true),
			"regional_project":p.regional_project.duplicate(true),
			"logistics_sites":p.logistics_sites.duplicate(true),
		})
		for key in ["base_income", "initial_dev", "economic_share", "building_effects", "initial_buildings"]:
			if p.has(key):
				ps[-1][key] = p[key].duplicate(true) if p[key] is Dictionary else p[key]
	var data_state: Dictionary = extra_state.duplicate(true)
	data_state["schema_version"] = SaveGameScript.CURRENT_VERSION
	data_state["year"] = year
	data_state["month"] = month
	data_state["calendar_version"] = 1
	data_state["month_index"] = calendar_index()
	data_state["campaign_sandbox"] = campaign_sandbox
	data_state["roads"] = roads.duplicate(true)
	data_state["project_serial"] = project_serial
	data_state["material_trades"] = material_trades.duplicate(true)
	data_state["trade_serial"] = trade_serial
	data_state["provisioning_report"] = _last_provisioning.duplicate(true)
	data_state["player"] = player
	data_state["speed"] = speed
	data_state["event_timer"] = event_timer
	data_state["game_over"] = game_over
	_ensure_history()
	data_state["log"] = log_lines.duplicate()
	data_state["history"] = history.duplicate(true)
	data_state["house_history"] = house_history.duplicate(true)
	data_state["pending"] = _pending_token()
	data_state["houses"] = hs
	data_state["provinces"] = ps
	if data.has_method("catalog_hash"):
		data_state["world_layout"] = "regions108"
		data_state["region_catalog_hash"] = data.catalog_hash()
	data_state["opinion"] = opinion.duplicate()
	data_state["cooldowns"] = cooldowns.duplicate()
	data_state["captive"] = captive.duplicate(true)
	data_state["scandal"] = scandal
	data_state["custom"] = custom_start
	data_state["victory"] = victory
	data_state["event_instance"] = _event_instance
	if not human_houses.is_empty():
		_store_player_context()
		data_state["lan_human_houses"] = human_houses.duplicate()
		if _lan_projection:
			data_state["lan_projection"] = true
			data_state.erase("lan_contexts")
		else:
			data_state["lan_contexts"] = _player_contexts.duplicate(true)
			data_state.erase("lan_projection")
	return SaveGameScript.make_current(data_state)

func snapshot_for_player(index: int) -> Dictionary:
	if index < 0 or index >= houses.size() or (not human_houses.is_empty() and not human_houses.has(index)):
		return {}
	var previous_player := player
	select_player_context(index)
	var out := snapshot()
	select_player_context(previous_player)
	out.erase("lan_contexts")
	if not human_houses.is_empty():
		out["lan_projection"] = true
	return out

func _valid_personal_context(context, house_count: int) -> bool:
	if not context is Dictionary:
		return false
	for key in ["event_timer", "event_instance", "scandal"]:
		if not _whole_number(context.get(key)) or int(context[key]) < 0 or int(context[key]) > 1000000000:
			return false
	if not context.get("game_over") is bool or not context.get("victory") is bool:
		return false
	var opinions = context.get("opinion")
	if not opinions is Array or opinions.size() != house_count:
		return false
	for value in opinions:
		if not _whole_number(value) or absi(int(value)) > 1000000000:
			return false
	var pending = context.get("pending")
	if not pending is String:
		return false
	if pending != "" and (_event_from_token(pending).is_empty() or int(context["event_instance"]) < 1):
		return false
	var saved_cooldowns = context.get("cooldowns")
	if not saved_cooldowns is Dictionary or saved_cooldowns.size() > 256:
		return false
	for key in saved_cooldowns:
		if not key is String or key.length() > 128 or not _whole_number(saved_cooldowns[key]) or int(saved_cooldowns[key]) < 0 or int(saved_cooldowns[key]) > 1000000000:
			return false
	var saved_captive = context.get("captive")
	if not saved_captive is Dictionary:
		return false
	if not saved_captive.is_empty():
		if not _whole_number(saved_captive.get("house")) or int(saved_captive["house"]) < 0 or int(saved_captive["house"]) >= house_count:
			return false
		if not saved_captive.get("name") is String or str(saved_captive["name"]).length() > 256 or not ["m", "f"].has(saved_captive.get("gender")):
			return false
		if not _whole_number(saved_captive.get("months")) or int(saved_captive["months"]) < 0 or int(saved_captive["months"]) > 24:
			return false
	var lines = context.get("log")
	if not lines is Array or lines.size() > 10:
		return false
	for line in lines:
		if not line is String or line.length() > 2048:
			return false
	var points = context.get("history")
	if not points is Array or points.size() > 240:
		return false
	for point in points:
		if not point is Dictionary:
			return false
		for key in ["t", "gold", "prestige", "legitimacy", "army", "dev"]:
			if not _whole_number(point.get(key)):
				return false
	return true

func _valid_lan_state(state: Dictionary) -> bool:
	var event_token := str(state.get("pending",""))
	if event_token.contains("@") and _event_from_token(event_token).is_empty():
		return false
	if state.has("event_instance") and (not _whole_number(state["event_instance"]) or int(state["event_instance"]) < 0):
		return false
	if not state.has("lan_human_houses"):
		return not state.has("lan_contexts") and not state.has("lan_projection")
	var ids = state["lan_human_houses"]
	var house_count: int = state["houses"].size()
	if not _whole_number(state.get("player")) or int(state["player"]) < 0 or int(state["player"]) >= house_count:
		return false
	if not ids is Array or not _valid_human_ids(ids, house_count):
		return false
	var active: Dictionary = {}
	for key in ["opinion", "cooldowns", "captive", "scandal", "pending", "event_timer", "event_instance", "game_over", "victory", "history", "log"]:
		active[key] = state.get(key)
	if not _valid_personal_context(active, house_count):
		return false
	if state.has("lan_projection"):
		var active_is_human := false
		for index in ids:
			if int(index) == int(state["player"]):
				active_is_human = true
		return state["lan_projection"] is bool and state["lan_projection"] == true and not state.has("lan_contexts") and active_is_human
	var contexts = state.get("lan_contexts")
	if not contexts is Dictionary or contexts.size() != house_count:
		return false
	for i in house_count:
		if not _valid_personal_context(contexts.get(str(i)), house_count):
			return false
	return SaveGameScript.state_equal(active, contexts[str(int(state["player"]))])

func restore(d: Dictionary) -> bool:
	var migration: Dictionary = SaveGameScript.migrate(d)
	if not bool(migration.get("ok", false)):
		note("Spielstand nicht ladbar: " + "; ".join(migration.get("errors", [])))
		return false
	var state: Dictionary = migration["data"]
	if data.has_method("catalog_hash"):
		var regional: Dictionary = load("res://scripts/RegionMigration.gd").migrate_state(state)
		if not bool(regional.ok):
			note("Spielstand nicht ladbar: " + "; ".join(regional.errors))
			return false
		state = regional.data
	elif str(state.get("world_layout", "")) == "regions108":
		return false
	if not _valid_lan_state(state):
		return false
	var saved_houses: Array = state.get("houses", [])
	if saved_houses.is_empty():
		note("Spielstand enthält kein Haus.")
		return false
	if int(state.get("player", -1)) < 0 or int(state.get("player", -1)) >= saved_houses.size():
		note("Spielstand enthält keinen gültigen Spieler.")
		return false

	extra_state = {}
	for key in state.keys():
		if SaveGameScript.REQUIRED_TOP_LEVEL.has(str(key)) or ["lan_human_houses", "lan_contexts", "lan_projection", "event_instance"].has(str(key)):
			continue
		var extra = state[key]
		if extra is Dictionary or extra is Array:
			extra_state[str(key)] = extra.duplicate(true)
		else:
			extra_state[str(key)] = extra

	year = int(state.get("year", START_YEAR))
	month = int(state.get("month", 1))
	# Saves represent a completed month, never a suspended half-booked trade phase.
	_material_trade_settled_month=calendar_index()
	_provisioning_settled_month=calendar_index()
	_last_provisioning=state.get("provisioning_report",CivicProvisionReportScript.empty()).duplicate(true)
	_last_material_trade={}
	campaign_sandbox = bool(state.get("campaign_sandbox", false))
	roads = (state.get("roads", []) as Array).duplicate(true)
	project_serial = int(state.get("project_serial",0))
	material_trades = (state.get("material_trades",[]) as Array).duplicate(true)
	trade_serial = int(state.get("trade_serial",0))
	_last_production={}
	_last_economy_month={}
	_last_economy_orders={}
	player = int(state.get("player", 0))
	speed = int(state.get("speed", 0))
	event_timer = int(state.get("event_timer", 9))
	game_over = bool(state.get("game_over", false))
	custom_start = bool(state.get("custom", false))
	scandal = int(state.get("scandal", 0))
	victory = bool(state.get("victory", false))
	_event_instance = int(state.get("event_instance", 0))
	human_houses = []
	_player_contexts = {}
	_lan_projection = bool(state.get("lan_projection", false))
	log_lines = []
	for line in state.get("log", []):
		log_lines.append(str(line))
	houses = []
	var saved_heirs: Array = []
	for hd in saved_houses:
		var h: Dictionary = hd.duplicate(true)
		if h.has("color") and h["color"] is Array and (h["color"] as Array).size() >= 3:
			var c: Array = h["color"]
			h["color"] = Color(float(c[0]), float(c[1]), float(c[2]))
		saved_heirs.append({
			"heir": str(h.get("heir", "")),
			"heir_age": int(h.get("heir_age", 0)),
		})
		houses.append(h)
	opinion = []
	for v in state.get("opinion", []):
		opinion.append(int(v))
	while opinion.size() < houses.size():
		opinion.append(0)
	cooldowns = {}
	var cd = state.get("cooldowns", {})
	if cd is Dictionary:
		for k in cd.keys():
			cooldowns[str(k)] = int(cd[k])
	captive = {}
	var cap = state.get("captive", {})
	if cap is Dictionary:
		captive = cap.duplicate(true)
	var base: Array = data.provinces()
	var saved: Array = state.get("provinces", [])
	provinces = []
	for p in base:
		var restored: Dictionary = p.duplicate(true)
		for s in saved:
			if str(s.get("id", "")) != str(p["id"]):
				continue
			for key in s.keys():
				if key == "id":
					continue
				var value = s[key]
				if value is Dictionary or value is Array:
					restored[key] = value.duplicate(true)
				else:
					restored[key] = value
			break
		_normalize_province(restored)
		provinces.append(restored)
	for i in houses.size():
		_normalize_house(i)
		if i < saved_heirs.size() and str(saved_heirs[i]["heir"]) != "":
			houses[i]["heir"] = saved_heirs[i]["heir"]
			houses[i]["heir_age"] = saved_heirs[i]["heir_age"]
	var restored_event := _event_from_token(str(state.get("pending","")))
	pending_event = null if restored_event.is_empty() else restored_event
	if pending_event != null:
		# Alte Einzelspielstände besitzen noch keine Ereignisinstanz.
		_event_instance = maxi(1, _event_instance)
	history = _clean_series(state.get("history", []))
	var raw_house_history = state.get("house_history", [])
	house_history = []
	if raw_house_history is Array:
		for series in raw_house_history:
			house_history.append(_clean_series(series))
	_ensure_history()
	if state.has("lan_human_houses"):
		for index in state["lan_human_houses"]:
			human_houses.append(int(index))
		if not _lan_projection:
			_player_contexts = (state["lan_contexts"] as Dictionary).duplicate(true)
			_load_player_context(_player_contexts[str(player)])
		else:
			_store_player_context()
			for index in houses.size():
				_ensure_player_context(index)
	return true
