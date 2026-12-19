extends Node
## Fokustest: Handel/Spezialisierung (kostenloser Reset, monatlicher Werkstoffbonus, Rekrutenbonus) plus Audio/Pulse.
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
	if target.is_empty():
		_finish()
		return

	# Specialize to materials (cost 2)
	var before_m := rules.materials
	_check(rules.specialize(target, "materials"), "specialize materials")
	_check(rules.materials == before_m - 2, "materials cost")
	_check(str(rules.fields[target].get("specialization", "")) == "materials", "spec stored")

	# Free reset to "" costs nothing
	var before_reset := rules.materials
	_check(rules.specialize(target, ""), "free reset")
	_check(rules.materials == before_reset, "reset is free")
	_check(str(rules.fields[target].get("specialization", "")) == "", "reset stored")

	# Re-specialize to materials for monthly bonus test
	_check(rules.specialize(target, "materials"), "re-specialize")
	var before_monthly := rules.materials
	rules.advance_month()
	_check(rules.materials >= before_monthly + 1, "monthly materials bonus")

	# Levy bonus in muster
	var levy_field := ""
	for fid in rules.fields:
		if rules.fields[fid].owner == rules.player and fid != target:
			levy_field = fid
			break
	if levy_field != "":
		if rules.specialize(levy_field, "levy"):
			var report = rules.muster()
			_check(report.base >= int(rules.fields[levy_field].levy) + 2, "levy bonus")

	# Audio player and pulse helper exist in field UI
	var ui = load("res://scripts/HistoricalFieldStart.gd").new()
	add_child(ui)
	await get_tree().process_frame
	_check(ui != null, "field ui instantiates")
	if ui != null:
		_check(ui.has_method("_pulse"), "pulse helper exists")
		_check(ui.has_method("_play_sfx"), "sfx helper exists")
		var sfx = ui.get("_sfx")
		_check(sfx != null, "audio player exists")

	_finish()

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("TRADESPECEXT FAIL: " + message)

func _fail(msg: String) -> void:
	checks += 1
	failures += 1
	print("TRADESPECEXT FAIL: " + msg)

func _finish() -> void:
	print("TRADESPECEXT %s; %d Prüfungen." % ["OK" if failures == 0 else "FAIL", checks])
	get_tree().quit(0 if failures == 0 else 1)
