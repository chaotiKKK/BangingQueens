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
	# own fields seen
	for fid in rules.fields:
		if rules.fields[fid].owner == rules.player:
			_check(rules.is_seen(fid), "own field seen: " + fid)
	# pick unseen enemy field
	var enemy_fid := ""
	for fid in rules.fields:
		if rules.fields[fid].owner != "" and rules.fields[fid].owner != rules.player:
			enemy_fid = fid
			break
	_check(enemy_fid != "", "enemy field exists")
	if enemy_fid != "":
		_check(not rules.is_seen(enemy_fid), "enemy field unseen initially")
		_check(rules.enemy_strength(enemy_fid) == -1, "enemy strength hidden")
		# scout reveals
		rules.materials = 20
		var prev := rules.scout_preview(enemy_fid)
		_check(bool(prev.get("ok", false)), "scout preview ok")
		_check(rules.send_scout(enemy_fid), "send_scout")
		_check(rules.is_seen(enemy_fid), "field seen after scout")
		_check(rules.enemy_strength(enemy_fid) >= 0, "enemy strength revealed")
	# delayed scout
	var enemy2 := ""
	for fid in rules.fields:
		if fid != enemy_fid and rules.fields[fid].owner != "" and rules.fields[fid].owner != rules.player:
			enemy2 = fid
			break
	if enemy2 != "":
		rules.materials = 20
		_check(rules.dispatch_scout(enemy2), "dispatch_scout")
		_check(not rules.is_seen(enemy2), "not yet seen before advance")
		if rules.advance_month():
			_check(rules.is_seen(enemy2), "seen after advance")
	# checkpoint round trip
	rules.reveal_field(enemy_fid)
	var snap := rules.checkpoint()
	var restored = Fields.restore_checkpoint(snap)
	_check(bool(restored.ok), "restore: " + str(restored.get("message", "")))
	if bool(restored.ok):
		_check(restored.world.is_seen(enemy_fid), "seen restored")
	_finish()

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FOG FAIL: " + message)

func _fail(msg: String) -> void:
	checks += 1
	failures += 1
	print("FOG FAIL: " + msg)

func _finish() -> void:
	print("FOG %s; %d Prüfungen." % ["OK" if failures == 0 else "FAIL", checks])
	get_tree().quit(0 if failures == 0 else 1)