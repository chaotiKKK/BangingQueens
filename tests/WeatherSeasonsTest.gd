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
	# season by month
	rules.month = 1
	_check(rules.current_season() == "winter", "jan winter")
	rules.month = 4
	_check(rules.current_season() == "spring", "apr spring")
	rules.month = 7
	_check(rules.current_season() == "summer", "jul summer")
	rules.month = 10
	_check(rules.current_season() == "autumn", "oct autumn")
	_check(rules.season_name() != "", "season name")
	# winter penalty in muster
	var food_field := ""
	for fid in rules.fields:
		if rules.fields[fid].owner == rules.player:
			food_field = fid
			break
	rules.fields[food_field].food = 10
	rules.month = 4
	var spring_report = rules.muster()
	rules.month = 1
	var winter_report = rules.muster()
	_check(int(winter_report.food) < int(spring_report.food), "winter food penalty")
	# spring growth via advance_month
	rules.fields[food_field].specialization = "food"
	rules.fields[food_field].food = 5
	rules.month = 2
	var before_food := int(rules.fields[food_field].food)
	# advance into spring (month 3)
	if rules.advance_month():
		_check(int(rules.fields[food_field].food) >= before_food + 1, "spring growth")
	else:
		_fail("advance")
	# current_season persists via month
	_check(rules.current_season() == "spring", "season after advance")
	_finish()

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("WEATHER FAIL: " + message)

func _fail(msg: String) -> void:
	checks += 1
	failures += 1
	print("WEATHER FAIL: " + msg)

func _finish() -> void:
	print("WEATHER %s; %d Prüfungen." % ["OK" if failures == 0 else "FAIL", checks])
	get_tree().quit(0 if failures == 0 else 1)