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
	# create a battle and apply
	var battle := Battle.new()
	battle.player_side = 1
	battle.finished = true
	battle.winner = 1
	battle._started = [0, 0]
	rules.active_battle = battle
	var fid := ""
	for id in rules.fields:
		fid = id
		break
	rules._battle_context = {"live_defense": false, "defending": true, "target": fid, "origin": fid, "enemy_owner": "", "budget": 7}
	var ok := rules.apply_battle(battle)
	_check(ok, "apply_battle ok")
	_check(not rules.battle_replay().is_empty(), "replay recorded")
	# save replay
	var replay_path := "user://replay_test.json"
	_check(rules.save_battle_replay(replay_path), "save replay")
	_check(FileAccess.file_exists(replay_path), "replay file exists")
	var loaded := rules.load_battle_replay(replay_path)
	_check(not loaded.is_empty(), "load replay")
	# image export
	var img := rules.campaign_summary_image()
	_check(img.get_width() == 640 and img.get_height() == 360, "summary image size")
	var img_path := "user://summary_test.png"
	_check(rules.export_campaign_summary_image(img_path), "export image")
	_check(FileAccess.file_exists(img_path), "image file exists")
	# verify PNG signature
	var f := FileAccess.open(img_path, FileAccess.READ)
	if f:
		var b := f.get_buffer(8)
		f.close()
		_check(b.size() >= 8 and b[0] == 137 and b[1] == 80 and b[2] == 78 and b[3] == 71, "png signature")
	_finish()

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("REPLAYEXPORT FAIL: " + message)

func _fail(msg: String) -> void:
	checks += 1
	failures += 1
	print("REPLAYEXPORT FAIL: " + msg)

func _finish() -> void:
	print("REPLAYEXPORT %s; %d Prüfungen." % ["OK" if failures == 0 else "FAIL", checks])
	get_tree().quit(0 if failures == 0 else 1)