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
	# default empty
	_check(rules.diplomacy_state().marriages.is_empty(), "no marriages default")
	_check(rules.diplomacy_state().hostages.is_empty(), "no hostages default")
	_check(rules.diplomacy_state().tributes.is_empty(), "no tributes default")
	_check(rules.diplomacy_state().alliances.is_empty(), "no alliances default")
	# pick a rival house
	var rival_id := ""
	for id in rules._rivals:
		if id != "border_council":
			rival_id = id
			break
	_check(rival_id != "", "rival exists")
	# marriage
	var mprev := rules.marriage_preview(rival_id)
	_check(bool(mprev.get("ok", false)), "marriage preview ok")
	_check(rules.marry(rival_id), "marry")
	_check(rules.is_married(), "is_married")
	_check(rules.is_married_to(rival_id), "is_married_to")
	_check(rules.marriage_partner() == rival_id, "marriage_partner")
	_check(rules._morale >= 100 or rules._morale == 100, "morale after marriage")
	# second marriage blocked
	var rival2 := ""
	for id in rules._rivals:
		if id != rival_id and id != "border_council":
			rival2 = id
			break
	if rival2 != "":
		_check(not rules.marry(rival2), "second marriage blocked")
	# hostage
	var hprev := rules.hostage_preview(rival_id)
	_check(bool(hprev.get("ok", false)), "hostage preview ok")
	_check(rules.take_hostage(rival_id), "take_hostage")
	_check(rules.has_hostage(rival_id), "has_hostage")
	_check(rules.release_hostage(rival_id), "release_hostage")
	_check(not rules.has_hostage(rival_id), "hostage released")
	# send_hostage
	if rival2 != "":
		_check(rules.send_hostage(rival2), "send_hostage")
		_check(rules.has_hostage(rival2), "hostage held by rival")
	# tribute immediate
	rules.materials = 20
	var rival_mat_before := int(rules._rivals[rival_id].materials)
	_check(rules.pay_tribute(rival_id, 3), "pay_tribute")
	_check(rules.materials == 17, "materials after pay tribute")
	# demand tribute
	rules._rivals[rival_id].materials = 10
	_check(rules.demand_tribute(rival_id, 4), "demand_tribute")
	_check(rules.materials >= 21, "materials after demand tribute")
	# recurring tribute
	var tother := rival_id
	_check(rules.form_tribute("player", tother, 2, 3), "form_tribute")
	_check(rules.tribute_until("player") > rules.month, "tribute_until")
	# alliance
	var aprev := rules.alliance_preview(rival_id, 4, {})
	_check(bool(aprev.get("ok", false)), "alliance preview ok")
	_check(rules.form_alliance(rival_id, 4, {"tribute": 1}), "form_alliance")
	_check(rules.is_allied(rival_id), "is_allied")
	_check(rules.alliance_until(rival_id) > rules.month, "alliance_until")
	_check(rules.alliance_terms(rival_id).get("tribute", -1) == 1, "alliance_terms")
	_check(rules.break_alliance(rival_id), "break_alliance")
	_check(not rules.is_allied(rival_id), "alliance broken")
	# checkpoint round trip
	rules._marriages.clear()
	rules._hostages.clear()
	rules._tributes.clear()
	rules._alliances.clear()
	rules.marry(rival_id)
	rules.take_hostage(rival_id)
	rules.form_alliance(rival2 if rival2 != "" else rival_id, 6, {"x": 2})
	var snap := rules.checkpoint()
	var restored = Fields.restore_checkpoint(snap)
	_check(bool(restored.ok), "restore: " + str(restored.get("message", "")))
	if bool(restored.ok):
		_check(restored.world.is_married_to(rival_id), "marriage restored")
		_check(restored.world.has_hostage(rival_id), "hostage restored")
		_check(restored.world.is_allied(rival2 if rival2 != "" else rival_id), "alliance restored")
	_finish()

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("DIPLOMACY FAIL: " + message)

func _fail(msg: String) -> void:
	checks += 1
	failures += 1
	print("DIPLOMACY FAIL: " + msg)

func _finish() -> void:
	print("DIPLOMACY %s; %d Prüfungen." % ["OK" if failures == 0 else "FAIL", checks])
	get_tree().quit(0 if failures == 0 else 1)