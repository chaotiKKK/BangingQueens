extends Node
const Start = preload("res://scripts/HistoricalFieldStart.gd")
var checks := 0
var failures := 0

func _ready() -> void:
	var f = Start.new()
	add_child(f)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(f._music_layers.size() == 4, "four layers")
	for n in f.music_layer_names():
		_check(f._music_layers.has(n), "layer " + n)
	f.update_music()
	_check(f._music_state in ["peace", "war", "victory"], "music state")
	# ducking when event panel visible
	if f._event_panel != null:
		f._event_panel.show()
		f.update_music()
		_check(f._music_ducked == true, "ducked under event")
		f._event_panel.hide()
		f.update_music()
		_check(f._music_ducked == false, "not ducked")
	_finish()

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("ADAPTIVEMUSIC FAIL: " + message)

func _fail(msg: String) -> void:
	checks += 1
	failures += 1
	print("ADAPTIVEMUSIC FAIL: " + msg)

func _finish() -> void:
	print("ADAPTIVEMUSIC %s; %d Prüfungen." % ["OK" if failures == 0 else "FAIL", checks])
	get_tree().quit(0 if failures == 0 else 1)