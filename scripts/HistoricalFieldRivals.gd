extends RefCounted
## Monatsentscheidungen unabhängiger Häuser auf der historischen Feldkarte.

const COUNCIL := "border_council"
const PACT_COST := 4
const PACT_MONTHS := 6
const TREATY_MONTHS := 120
const PACT_SUPPLY := 2
const STOCK_LIMIT := 40
const SETTLE_COST := 6
const BUILD_COST := 4
const MOBILIZATION_COST := 4
const MAX_EXPEDITION := 30
const NO_FREE_FRONTIER := 1
const NO_BUILD_SITES := 2
const EXHAUSTED := NO_FREE_FRONTIER | NO_BUILD_SITES

const PERSONALITIES := ["aggressive", "defensive", "economic", "diplomatic"]

static func initial_state(personality := "balanced") -> Dictionary:
	return {"materials": 4, "pact_until": 0, "personality": personality}

static func goal_for(personality: String) -> String:
	match personality:
		"aggressive": return "expand"
		"defensive": return "fortify"
		"economic": return "prosper"
		"diplomatic": return "alliance"
	return "balance"

static func advance(fields: Dictionary, rivals: Dictionary, player: String, seed: int, month: int, founded: String, exhausted: Dictionary) -> Vector2i:
	var changes := Vector2i.ZERO
	var ids := rivals.keys()
	ids.sort()
	var need_holdings := {}
	for id in ids:
		var house: Dictionary = rivals[id]
		if int(house.pact_until) <= month:
			house.pact_until = 0
		var may_act: bool = id != founded and month % 2 != 0 and int(exhausted.get(id, 0)) != EXHAUSTED
		if int(house.materials) < STOCK_LIMIT or may_act:
			need_holdings[id] = may_act
	if need_holdings.is_empty():
		return changes
	var holdings_by_house := {}
	var income_by_house := {}
	for field in fields.values():
		var owner: String = field.owner
		if not need_holdings.has(owner):
			continue
		income_by_house[owner] = int(income_by_house.get(owner, 0)) + int(field.materials)
		if need_holdings[owner]:
			if not holdings_by_house.has(owner):
				holdings_by_house[owner] = []
			holdings_by_house[owner].append(field)
	for id in need_holdings:
		var house: Dictionary = rivals[id]
		house.materials = mini(STOCK_LIMIT, int(house.materials) + int(income_by_house.get(id, 0)))
		if not need_holdings[id]:
			continue
		var holdings: Array = holdings_by_house.get(id, [])
		if holdings.is_empty():
			exhausted[id] = EXHAUSTED
			continue
		var blocked := int(exhausted.get(id, 0))
		if month % 4 == 1 and (blocked & NO_BUILD_SITES) == 0 and int(house.materials) >= BUILD_COST:
			if _build(fields, holdings, house, player, seed, month):
				changes.y += 1
				continue
			blocked |= NO_BUILD_SITES
		if (blocked & NO_FREE_FRONTIER) == 0 and int(house.materials) >= SETTLE_COST:
			if _settle(fields, holdings, house, id, seed, month):
				changes.x += 1
				blocked &= ~NO_BUILD_SITES
			else:
				blocked |= NO_FREE_FRONTIER
		exhausted[id] = blocked
	return changes

static func _settle(fields: Dictionary, holdings: Array, house: Dictionary, id: String, seed: int, month: int) -> bool:
	var choices := {}
	for field in holdings:
		for neighbor in field.neighbors:
			if fields[neighbor].owner == "":
				choices[neighbor] = fields[neighbor]
	var choice := _best(choices.values(), seed, month)
	if choice.is_empty():
		return false
	choice.owner = id
	house.materials -= SETTLE_COST
	return true

static func _build(fields: Dictionary, holdings: Array, house: Dictionary, player: String, seed: int, month: int) -> bool:
	var choice := _best(holdings.filter(func(field): return field.building == ""), seed, month)
	if choice.is_empty():
		return false
	if borders_owner(fields, choice, player) and int(house.pact_until) == 0:
		choice.building = "palisade"
	else:
		choice.building = "storage" if int(choice.food) <= 3 else "training"
	house.materials -= BUILD_COST
	return true

static func _best(choices: Array, seed: int, month: int) -> Dictionary:
	var best := {}
	var score := -1
	for field in choices:
		var tie := int(("%d/%d/%s" % [seed, month, field.id]).hash()) % 16
		var value := (3 * int(field.food) + 2 * int(field.materials) + int(field.levy)) * 16 + tie
		if value > score or (value == score and str(field.id) < str(best.id)):
			best = field
			score = value
	return best

static func borders_owner(fields: Dictionary, field: Dictionary, owner: String) -> bool:
	return field.neighbors.any(func(neighbor): return fields[neighbor].owner == owner)

static func choose_demand(fields: Dictionary, player: String, available: Dictionary) -> Dictionary:
	var choice := {}
	var score := -1
	for origin in fields.values():
		if not available.has(origin.owner):
			continue
		var ready := mini(int(available[origin.owner]), mini(MAX_EXPEDITION,
			5 + (int(origin.levy) >> 1) + (3 if origin.building == "training" else 0)))
		if ready < 5:
			continue
		for neighbor in origin.neighbors:
			var target: Dictionary = fields[neighbor]
			if target.owner != player:
				continue
			var value := int(target.food) * 4 + int(target.materials) * 3 + ready - (8 if target.building == "palisade" else 0)
			if value > score:
				score = value
				choice = {"house": origin.owner, "origin": origin.id, "target": neighbor, "strength": ready}
	return choice

static func can_release(fields: Dictionary, owner: String, region: String, seat: String) -> bool:
	var remaining := {}
	for field in fields.values():
		if field.owner == owner and field.id != region:
			remaining[field.id] = true
	if region == seat:
		return owner == COUNCIL and remaining.is_empty()
	if remaining.is_empty():
		return false
	var first: String = seat if remaining.has(seat) else remaining.keys()[0]
	var pending := [first]
	remaining.erase(first)
	var cursor := 0
	while cursor < pending.size():
		for neighbor in fields[pending[cursor]].neighbors:
			if remaining.erase(neighbor):
				pending.append(neighbor)
		cursor += 1
	return remaining.is_empty()
