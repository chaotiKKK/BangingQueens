extends Node
## Fokustest: Kampagnenlänge (Zieljahr) wird gespeichert und ausgewertet.
const Fields = preload("res://scripts/HistoricalFields.gd")
var checks := 0
var failures := 0

func _ready() -> void:
	var playable := ""
	for year in [500, 1000, 1500, 2200]:
		var rules := Fields.new()
		if not rules.load_board():
			_fail("board load")
			_finish()
			return
		if playable.is_empty():
			for s in rules.sites:
				if s.playable:
					playable = s.id
					break
		var target := Fields.Calendar.to_index(year, 1)
		if not rules.begin(playable, 123, {}, 1, target):
			_fail("begin %d" % year)
			_finish()
			return
		_check(rules.target_month == target, "Zielmonat fuer %d stimmt nicht." % year)
		_check(not rules.campaign_complete(), "Kampagne %d ist zu frueh abgeschlossen." % year)
		rules.month = rules.target_month
		_check(rules.campaign_complete(), "Kampagne %d ist nicht abgeschlossen am Ziel." % year)
	# Restore mit Schwierigkeit 2 (fruehere erste Forderung).
	var rulesD := Fields.new()
	if not rulesD.load_board():
		_fail("board load d")
		_finish()
		return
	if not rulesD.begin(playable, 789, {}, 2, Fields.Calendar.to_index(1500, 1)):
		_fail("begin d")
		_finish()
		return
	var snapD := rulesD.checkpoint()
	var restoredD = Fields.restore_checkpoint(snapD)
	_check(bool(restoredD.ok), "Restore Schwierigkeit 2 fehlgeschlagen: " + str(restoredD.get("message", "")))
	if bool(restoredD.ok):
		_check(restoredD.world.difficulty == 2, "Schwierigkeit 2 nach Restore verloren.")
	# Restore bewahrt das Ziel.
	var rules2 := Fields.new()
	if not rules2.load_board():
		_fail("board load 2")
		_finish()
		return
	var target2 := Fields.Calendar.to_index(1000, 1)
	if not rules2.begin(playable, 456, {}, 1, target2):
		_fail("begin restore")
		_finish()
		return
	var snap := rules2.checkpoint()
	var restored = Fields.restore_checkpoint(snap)
	_check(bool(restored.ok), "Restore fehlgeschlagen: " + str(restored.get("message", "")))
	if bool(restored.ok):
		_check(restored.world.target_month == target2, "Zielmonat nach Restore verloren.")
		_check(restored.world.difficulty == rules2.difficulty, "Schwierigkeit nach Restore verloren.")
	_finish()

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("CAMPAIGNLENGTHTEST FAIL: " + message)

func _fail(msg: String) -> void:
	checks += 1
	failures += 1
	print("CAMPAIGNLENGTHTEST FAIL: " + msg)

func _finish() -> void:
	print("CAMPAIGNLENGTHTEST %s; %d Prüfungen." % ["OK" if failures == 0 else "FAIL", checks])
	get_tree().quit(0 if failures == 0 else 1)