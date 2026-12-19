extends Node
const Fields = preload("res://scripts/HistoricalFields.gd")
const Battle = preload("res://scripts/HistoricalBattle.gd")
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
	_check(rules._morale == 100, "default morale 100")
	_check(rules._veterans == 0, "default veterans 0")
	# veterans reported in muster
	rules._veterans = 3
	var report = rules.muster()
	_check(int(report.get("veterans", -1)) == 3, "muster veterans")
	_check(int(report.get("morale", -1)) == 100, "muster morale")
	# apply_battle updates veterans/morale on win
	rules._veterans = 0
	rules._morale = 100
	var battle := Battle.new()
	battle.player_side = 1
	battle.finished = true
	battle.winner = 1
	battle._started = [0, 0]
	rules.active_battle = battle
	var fid := _any_field(rules)
	rules._battle_context = {"live_defense": false, "defending": true, "target": fid, "origin": fid, "enemy_owner": "", "budget": 7}
	var ok := rules.apply_battle(battle)
	_check(ok, "apply_battle ok")
	_check(rules._veterans == 7, "veterans gained")
	_check(rules._morale == 100, "morale capped at 100")
	# loss lowers morale
	rules._morale = 50
	var battle2 := Battle.new()
	battle2.player_side = 1
	battle2.finished = true
	battle2.winner = 0
	battle2._started = [0, 0]
	rules.active_battle = battle2
	rules._battle_context = {"live_defense": false, "defending": true, "target": fid, "origin": fid, "enemy_owner": "", "budget": 4}
	var ok2 := rules.apply_battle(battle2)
	_check(ok2, "apply_battle loss ok")
	_check(rules._morale == 40, "morale lowered on loss")
	# checkpoint round trip
	rules._veterans = 9
	rules._morale = 88
	var snap := rules.checkpoint()
	var restored = Fields.restore_checkpoint(snap)
	_check(bool(restored.ok), "restore: " + str(restored.get("message", "")))
	if bool(restored.ok):
		_check(int(restored.world._veterans) == 9, "veterans restored")
		_check(int(restored.world._morale) == 88, "morale restored")
	_finish()

func _first_enemy_field(rules) -> String:
	for fid in rules.fields:
		if rules.fields[fid].owner != rules.player and rules.fields[fid].owner != "":
			return fid
	return ""

func _any_field(rules) -> String:
	for fid in rules.fields:
		return fid
	return ""

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("VETMORALE FAIL: " + message)

func _fail(msg: String) -> void:
	checks += 1
	failures += 1
	print("VETMORALE FAIL: " + msg)

func _finish() -> void:
	print("VETMORALE %s; %d Prüfungen." % ["OK" if failures == 0 else "FAIL", checks])
	get_tree().quit(0 if failures == 0 else 1)