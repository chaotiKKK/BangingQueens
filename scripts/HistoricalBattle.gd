extends RefCounted
## Deterministische Echtzeitsimulation für eine Begegnung auf einem Kampagnenfeld.

const GRID := Vector2i(9, 7)
const CENTER := Vector2i(GRID.x / 2, GRID.y / 2)
const STEP := 0.25
const TIME_LIMIT := 60.0
const TYPES := {
	"militia": {"name": "Aufgebot", "range": 1, "power": 1.0, "armor": 1.0},
	"archers": {"name": "Bogen", "range": 3, "power": 0.80, "armor": 1.0},
	"guards": {"name": "Schildwache", "range": 1, "power": 1.10, "armor": 1.15},
}
const PALISADE_ENTRY_DELAY := 0.35
const FLAT_STEP_TIME := 0.45
const BUILDINGS := {"training": "Übungsplatz", "storage": "Speicher", "palisade": "Palisade"}
const DIRECTIONS := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]

var heights := PackedInt32Array()
var buildings: Array[Dictionary] = []
var deployment: Array[Vector2i] = []
var approach_axis := Vector2i.LEFT
var units: Array[Dictionary] = []
var impacts: Array[Dictionary] = []
var player_side := 0
var paused := true
var finished := false
var winner := -1
var elapsed := 0.0
var minimum := 0
var maximum := 0
var _building_zones := {}
var _started := [0, 0]
var _time_left := 0.0
var _round := 0

func setup(plan: Dictionary, roster: Dictionary) -> bool:
	var meters: Array = plan.get("heights", [])
	var origin_meters: Array = plan.get("origin_heights", [])
	var side := int(plan.get("player_side", -1))
	var total := 0
	for kind in roster:
		var count = roster[kind]
		if not TYPES.has(kind) or kind not in plan.get("unlocked", []) or not count is int or count < 0:
			return false
		total += int(count)
	var opponent := int(plan.get("enemy", 0))
	if not units.is_empty() or meters.size() != GRID.x * GRID.y or side not in [0, 1] or opponent < 1:
		return false
	if total < 1 or total > int(plan.get("budget", 0)) or (plan.has("origin_heights") and origin_meters.size() != meters.size()):
		return false

	var direction: Vector2 = plan.get("entry", Vector2.LEFT)
	if absf(direction.y) > absf(direction.x):
		approach_axis = Vector2i.DOWN if direction.y > 0 else Vector2i.UP
	else:
		approach_axis = Vector2i.RIGHT if direction.x >= 0 else Vector2i.LEFT
	heights = PackedInt32Array(meters) if origin_meters.is_empty() else _border_relief(origin_meters, meters)
	minimum = heights[0]
	maximum = heights[0]
	for value in heights:
		minimum = mini(minimum, value)
		maximum = maxi(maximum, value)
	player_side = side
	var offset := approach_axis * (3 if approach_axis.x != 0 else 2)
	var line := Vector2i.DOWN if approach_axis.x != 0 else Vector2i.RIGHT
	for team in [0, 1]:
		var base := CENTER + (offset if team == 0 else -offset)
		deployment.append(base)
		var building := str(plan.get("attacker_building" if team == 0 else "defender_building", ""))
		if BUILDINGS.has(building):
			var site := {"side": team, "cell": base, "kind": building}
			buildings.append(site)
			_building_zones[base] = site
			for neighbor in DIRECTIONS:
				if _inside(base + neighbor):
					_building_zones[base + neighbor] = site
		var columns := roster if team == player_side else {"militia": opponent}
		var slot := 0
		for kind in TYPES:
			var count := int(columns.get(kind, 0))
			if count <= 0:
				continue
			var cell: Vector2i = base + [0, -1, 1][slot] * line
			slot += 1
			_started[team] += count
			units.append({"id": units.size(), "side": team, "kind": kind, "men": count,
				"cell": cell, "destination": cell, "movement": 0.0, "focus": -1})
	return true

func _border_relief(origin_meters: Array, target_meters: Array) -> PackedInt32Array:
	var result := PackedInt32Array()
	var half := CENTER.x if approach_axis.x != 0 else CENTER.y
	for y in GRID.y:
		for x in GRID.x:
			var cell := Vector2i(x, y)
			var distance := _signed_distance(cell)
			var axis_index := x if approach_axis.x != 0 else y
			var direction_sign := approach_axis.x + approach_axis.y
			# Resample each field along the approach axis while keeping north up.
			if distance == 0:
				var origin_edge := cell + approach_axis * -half
				var target_edge := cell + approach_axis * half
				var left := int(origin_meters[origin_edge.y * GRID.x + origin_edge.x])
				var right := int(target_meters[target_edge.y * GRID.x + target_edge.x])
				result.append(roundi((left + right) * 0.5))
				continue
			var meters := origin_meters if distance > 0 else target_meters
			var outward := direction_sign if distance > 0 else -direction_sign
			var fraction := float(absi(distance) - 1) / float(half - 1)
			var sample_axis := roundi(lerpf(half * (1 - outward), half * (1 + outward), fraction))
			var sample := cell + absi(approach_axis.x) * Vector2i(sample_axis - axis_index, 0) \
				+ absi(approach_axis.y) * Vector2i(0, sample_axis - axis_index)
			result.append(int(meters[sample.y * GRID.x + sample.x]))
	return result

func _signed_distance(cell: Vector2i) -> int:
	var relative := cell - CENTER
	return relative.x * approach_axis.x + relative.y * approach_axis.y

func zone_side(cell: Vector2i) -> int:
	var distance := _signed_distance(cell)
	if distance == 0:
		return -1
	return 0 if distance > 0 else 1

func building_at(cell: Vector2i) -> Dictionary:
	return _building_zones.get(cell, {})

func height_at(cell: Vector2i) -> int:
	return heights[cell.y * GRID.x + cell.x] if _inside(cell) and not heights.is_empty() else 0

func elevation_factor(attacker: Vector2i, defender: Vector2i) -> float:
	return 1.0 + clampf((height_at(attacker) - height_at(defender)) / _relief_span() * 0.35, -0.25, 0.30)

func travel_time(origin: Vector2i, target: Vector2i, team := -1) -> float:
	var uphill := clampf((height_at(target) - height_at(origin)) / _relief_span() * 1.5, 0.0, 1.1)
	var time := FLAT_STEP_TIME * (1.0 + uphill)
	if team >= 0 and _near_building(1 - team, target, "palisade") and not _near_building(1 - team, origin, "palisade"):
		time += PALISADE_ENTRY_DELAY
	return time

func attack_bonus(team: int, cell: Vector2i) -> float:
	return 1.15 if _near_building(team, cell, "training") else 1.0

func cover(team: int, cell: Vector2i) -> float:
	if _near_building(team, cell, "palisade"):
		return 1.40
	return 1.20 if _near_building(team, cell, "storage") else 1.0

func _near_building(team: int, cell: Vector2i, kind: String) -> bool:
	var site := building_at(cell)
	return site.get("side", -1) == team and site.get("kind", "") == kind

func _relief_span() -> float:
	return maxf(24.0, (maximum - minimum) * 0.62)

func order(id: int, cell: Vector2i) -> bool:
	if finished or not _inside(cell) or id < 0 or id >= units.size():
		return false
	var unit: Dictionary = units[id]
	if unit.side != player_side or unit.men <= 0:
		return false
	unit.destination = cell
	unit.movement = 0.0
	unit.focus = -1
	return true

func focus_enemy(id: int, target_id: int) -> bool:
	if target_id < 0 or target_id >= units.size():
		return false
	var target := units[target_id]
	if target.side == player_side or target.men <= 0 or not order(id, target.cell):
		return false
	units[id].focus = target_id
	return true

func movement_route(id: int) -> Array[Vector2i]:
	if finished or id < 0 or id >= units.size() or units[id].men <= 0:
		return []
	var unit := units[id]
	if unit.focus >= 0:
		var target := units[unit.focus]
		if target.men <= 0:
			return []
		return _route(unit.cell, target.cell, unit.side, int(TYPES[unit.kind].range))
	return _route(unit.cell, unit.destination, unit.side)

func remaining_march_time(id: int, route: Array[Vector2i]) -> float:
	if id < 0 or id >= units.size() or route.is_empty():
		return 0.0
	var unit := units[id]
	var previous: Vector2i = unit.cell
	var total := -float(unit.movement)
	for cell in route:
		total += travel_time(previous, cell, unit.side)
		previous = cell
	return maxf(0.0, total)

func advance(seconds: float) -> void:
	impacts.clear()
	if paused or finished or units.is_empty() or not is_finite(seconds) or seconds <= 0:
		return
	_time_left += minf(seconds, 1.0)
	while _time_left >= STEP and not finished:
		_time_left -= STEP
		elapsed += STEP
		_tick()

func withdraw() -> void:
	if not finished and not units.is_empty():
		_finish(1 - player_side)

func survivors(team: int) -> int:
	var result := 0
	for unit in units:
		if unit.side == team:
			result += int(unit.men)
	return result

func casualties(team: int) -> int:
	return int(_started[team]) - survivors(team)

func _tick() -> void:
	for unit in units:
		if unit.men <= 0:
			continue
		if unit.focus >= 0:
			var focused := units[unit.focus]
			if focused.men <= 0:
				unit.focus = -1
				unit.destination = unit.cell
			elif _distance(unit.cell, focused.cell) > int(TYPES[unit.kind].range):
				unit.destination = focused.cell
			else:
				unit.destination = unit.cell
		elif unit.side != player_side:
			var opponent := _nearest_enemy(unit)
			if not opponent.is_empty():
				var distance := _distance(unit.cell, opponent.cell)
				var can_hold: bool = unit.side == 1 and _near_building(1, unit.cell, "palisade") \
					and distance > int(TYPES[opponent.kind].range)
				if distance > int(TYPES[unit.kind].range) and not can_hold:
					unit.destination = opponent.cell
				else:
					unit.destination = unit.cell
		var route := movement_route(unit.id)
		if route.is_empty():
			unit.movement = 0.0
			continue
		var next_cell := route[0]
		unit.movement += STEP
		var cost := travel_time(unit.cell, next_cell, unit.side)
		if unit.movement >= cost:
			unit.cell = next_cell
			unit.movement -= cost

	_round += 1
	if _round % 3 == 0:
		var damage := {}
		for unit in units:
			if unit.men <= 0:
				continue
			var target: Dictionary = units[unit.focus] if unit.focus >= 0 else _nearest_enemy(unit)
			if target.is_empty() or target.men <= 0 or _distance(unit.cell, target.cell) > int(TYPES[unit.kind].range):
				continue
			var power := float(unit.men) * 0.20 * float(TYPES[unit.kind].power)
			power *= elevation_factor(unit.cell, target.cell) * attack_bonus(unit.side, unit.cell)
			var protection := cover(target.side, target.cell) * float(TYPES[target.kind].armor)
			var previous := int(damage.get(target.id, 0))
			var lost := mini(int(target.men) - previous, maxi(1, roundi(power / protection)))
			if lost > 0:
				damage[target.id] = previous + lost
				impacts.append({"from": unit.cell, "to": target.cell, "kind": unit.kind,
					"side": target.side, "lost": lost})
		for id in damage:
			units[id].men = maxi(0, int(units[id].men) - int(damage[id]))

	if survivors(0) == 0:
		_finish(1)
	elif survivors(1) == 0:
		_finish(0)
	elif elapsed >= TIME_LIMIT:
		_finish(1)

func _finish(team: int) -> void:
	winner = team
	finished = true
	paused = true

func _nearest_enemy(unit: Dictionary) -> Dictionary:
	var closest := {}
	var distance := 999
	for other in units:
		if other.men <= 0 or unit.side == other.side:
			continue
		var current := _distance(unit.cell, other.cell)
		if current < distance:
			closest = other
			distance = current
	return closest

func _route(origin: Vector2i, target: Vector2i, team: int, stop_distance := 0) -> Array[Vector2i]:
	if _distance(origin, target) <= stop_distance:
		return []
	var occupied := {}
	for unit in units:
		if unit.men > 0 and unit.cell != origin:
			occupied[unit.cell] = true
	if occupied.has(target):
		stop_distance = maxi(1, stop_distance)
	var frontier: Array[Vector2i] = [origin]
	var costs := {origin: 0.0}
	var scores := {origin: FLAT_STEP_TIME * maxi(0, _distance(origin, target) - stop_distance)}
	var predecessor := {}
	while not frontier.is_empty():
		var best := 0
		for index in range(1, frontier.size()):
			if float(scores[frontier[index]]) < float(scores[frontier[best]]):
				best = index
		var previous := frontier[best]
		frontier.remove_at(best)
		if _distance(previous, target) <= stop_distance:
			var route: Array[Vector2i] = []
			while previous != origin:
				route.append(previous)
				previous = predecessor[previous]
			route.reverse()
			return route
		for direction in DIRECTIONS:
			var cell: Vector2i = previous + direction
			if not _inside(cell) or occupied.has(cell):
				continue
			var cost := float(costs[previous]) + travel_time(previous, cell, team)
			if cost >= float(costs.get(cell, INF)) - 0.00001:
				continue
			costs[cell] = cost
			scores[cell] = cost + FLAT_STEP_TIME * maxi(0, _distance(cell, target) - stop_distance)
			predecessor[cell] = previous
			if not frontier.has(cell):
				frontier.append(cell)
	return []

static func _inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < GRID.x and cell.y < GRID.y

static func _distance(left: Vector2i, right: Vector2i) -> int:
	return absi(left.x - right.x) + absi(left.y - right.y)
