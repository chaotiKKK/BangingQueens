extends Node
const Fields = preload("res://scripts/HistoricalFields.gd")
const Rivals = preload("res://scripts/HistoricalFieldRivals.gd")
var checks := 0
var failures := 0

func _ready() -> void:
	var rules := Fields.new()
	if not rules.load_board():
		_fail("board")
		_finish()
		return
	var sid := ""
	for s in rules.sites:
		if s.playable:
			sid = s.id
			break
	if not rules.begin(sid, 123, {}, 1):
		_fail("begin")
		_finish()
		return
	_check(not rules._rivals.is_empty(), "rivals exist")
	var seen := {}
	for id in rules._rivals:
		if id == Rivals.COUNCIL:
			continue
		var p := rules.rival_personality(id)
		_check(Rivals.PERSONALITIES.has(p) or p == "balanced", "valid personality: " + p)
		_check(rules.rival_goal(id) != "", "goal for " + id)
		seen[p] = true
	_check(seen.size() >= 1, "personalities assigned")
	# checkpoint round trip
	var snap := rules.checkpoint()
	var restored = Fields.restore_checkpoint(snap)
	_check(bool(restored.ok), "restore: " + str(restored.get("message", "")))
	if bool(restored.ok):
		for id in rules._rivals:
			if id == Rivals.COUNCIL:
				continue
			_check(restored.world.rival_personality(id) == rules.rival_personality(id), "personality restored " + id)
	_finish()

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("RIVALDYN FAIL: " + message)

func _fail(msg: String) -> void:
	checks += 1
	failures += 1
	print("RIVALDYN FAIL: " + msg)

func _finish() -> void:
	print("RIVALDYN %s; %d Prüfungen." % ["OK" if failures == 0 else "FAIL", checks])
	get_tree().quit(0 if failures == 0 else 1)