extends Node
const Fields = preload("res://scripts/HistoricalFields.gd")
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
	var target := ""
	for fid in rules.fields:
		if rules.fields[fid].owner == rules.player:
			target = fid
			break
	_check(target != "", "no owned field")
	var before_m := rules.materials
	_check(rules.specialize(target, "materials"), "specialize materials")
	_check(rules.materials == before_m - 2, "specialize cost")
	_check(str(rules.fields[target].get("specialization", "")) == "materials", "specialization stored")
	# trade
	var before_m2 := rules.materials
	var before_food := int(rules.fields[target].food)
	_check(rules.trade_food(target), "trade")
	_check(rules.materials == before_m2 - 5, "trade cost")
	_check(int(rules._food_bonus.get(target, 0)) == 1, "trade food")
	# Monthly bonus for materials specialization
	var mat_field := target
	if not rules.specialize(mat_field, "materials"):
		_fail("specialize materials 2")
	else:
		var before_materials := rules.materials
		rules.advance_month()
		_check(rules.materials >= before_materials + 1, "materials monthly bonus")
	# Levy bonus in muster
	var levy_field := ""
	for fid in rules.fields:
		if rules.fields[fid].owner == rules.player and fid != mat_field:
			levy_field = fid
			break
	if levy_field != "":
		if rules.specialize(levy_field, "levy"):
			var report = rules.muster()
			_check(report.base >= int(rules.fields[levy_field].levy) + 2, "levy bonus")
	# checkpoint round trip
	var snap := rules.checkpoint()
	var restored = Fields.restore_checkpoint(snap)
	_check(bool(restored.ok), "restore: " + str(restored.get("message", "")))
	if bool(restored.ok):
		_check(str(restored.world.fields[target].get("specialization", "")) == "materials", "spec restored")
		_check(int(restored.world._food_bonus.get(target, 0)) == 1, "food restored")
	_finish()

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("TRADESPEC FAIL: " + message)

func _fail(msg: String) -> void:
	checks += 1
	failures += 1
	print("TRADESPEC FAIL: " + msg)

func _finish() -> void:
	print("TRADESPEC %s; %d Prüfungen." % ["OK" if failures == 0 else "FAIL", checks])
	get_tree().quit(0 if failures == 0 else 1)