extends RefCounted
## Führt die regulären Monatswechsel bis zu einer Entscheidung oder einem Datum aus.

const World = preload("res://scripts/HistoricalFields.gd")
const MONTHS_PER_FRAME := 8
const FRAME_BUDGET_USEC := 6500

var running := false
var target := 0
var began := 0
var advanced := 0
var reason := ""
var _pause_events := true
var _world: World

func start(world: World, destination: int, pause_events: bool) -> bool:
	if running or destination <= world.month or destination > World.Calendar.LAST_MONTH + 1:
		return false
	_world = world
	_pause_events = pause_events
	target = destination
	began = world.month
	advanced = 0
	reason = _halt_reason()
	running = reason.is_empty()
	if not running:
		_world = null
	return running

func stop(cause := "manual") -> void:
	if running:
		reason = cause
	running = false
	_world = null

func tick(limit := MONTHS_PER_FRAME, budget_usec := FRAME_BUDGET_USEC) -> int:
	if not running:
		return 0
	var blocked := _halt_reason()
	if not blocked.is_empty():
		stop(blocked)
		return 0
	var steps := 0
	var deadline := Time.get_ticks_usec() + budget_usec
	while running and steps < limit:
		if not _world.advance_month():
			stop("unavailable")
			break
		steps += 1
		advanced += 1
		var halt := _halt_reason()
		if halt.is_empty() or halt == "event":
			if int(_world.demand().get("issued", 0)) == _world.month:
				halt = "new_demand"
			elif not _world.month_milestone.is_empty():
				halt = _world.month_milestone
		if halt.is_empty() and _world.month >= target:
			halt = "target"
		if not halt.is_empty():
			stop(halt)
		if Time.get_ticks_usec() >= deadline:
			break
	return steps

func _halt_reason() -> String:
	if _world.player.is_empty():
		return "unavailable"
	if _world.active_battle != null:
		return "battle"
	if _world.is_defeated():
		return "defeated"
	if _world.campaign_complete():
		return "end"
	if _world.demand_due():
		return "due_demand"
	if _world.succession_due():
		return "succession"
	if _pause_events and not _world.pending_event().is_empty():
		return "event"
	return ""
