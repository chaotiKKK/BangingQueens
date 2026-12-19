extends Control

signal closed

const Battle = preload("res://scripts/HistoricalBattle.gd")
const World = preload("res://scripts/HistoricalFields.gd")
const BattleBoard = preload("res://scripts/HistoricalBattleBoard.gd")
const Interface = preload("res://scripts/ModernInterface.gd")
const EFFECTS := {
	"training": "Übungsplatz · +15 % Angriff in der Nähe",
	"storage": "Speicher · +20 % Deckung in der Nähe",
	"palisade": "Palisade · +40 % Deckung in der Nähe",
}

var world: World
var target_id := ""
var defending := false
var live_defense := false
var initial_effects := true
var simulation: Battle
var plan: Dictionary = {}
var board: BattleBoard
var _origin: OptionButton
var _prep: VBoxContainer
var _roster: Dictionary = {}
var _pending: Label
var _effects: Label
var _inspection: Label
var _notes_scroll: ScrollContainer
var _clock: Label
var _launch_button: Button
var _pause_button: Button
var _back_button: Button
var _selected := -1

func configure(host: World, target: String, as_defender: bool, actual_defense := false) -> void:
	world = host
	target_id = target
	defending = as_defender
	live_defense = actual_defense

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var frame := PanelContainer.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.add_theme_stylebox_override("panel", Interface.surface(Color("263530"), 12))
	add_child(frame)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 8)
	frame.add_child(stack)
	var header := HFlowContainer.new()
	header.add_theme_constant_override("h_separation", 8)
	stack.add_child(header)
	var heading := _label("Grenzverteidigung" if live_defense else ("Verteidigungsprobe" if defending else "Feldgefecht"), 24)
	heading.autowrap_mode = TextServer.AUTOWRAP_OFF
	header.add_child(heading)
	_back_button = _button("Zurück", request_back)
	header.add_child(_back_button)
	_pause_button = _button("Pause", _toggle_pause)
	_pause_button.hide()
	header.add_child(_pause_button)
	_clock = _label("", 15)
	_clock.autowrap_mode = TextServer.AUTOWRAP_OFF
	header.add_child(_clock)
	var heights := _button("Höhen anzeigen", func(): board.show_heights = not board.show_heights)
	heights.toggle_mode = true
	header.add_child(heights)
	var effects := _button("Effekte reduzieren", func(): board.effects_enabled = not board.effects_enabled)
	effects.toggle_mode = true
	effects.set_pressed_no_signal(not initial_effects)
	header.add_child(effects)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(row)
	board = BattleBoard.new()
	board.effects_enabled = initial_effects
	board.custom_minimum_size = Vector2(170, 160)
	board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board.cell_pressed.connect(_choose_cell)
	row.add_child(board)

	var sidebar := PanelContainer.new()
	sidebar.custom_minimum_size.x = 310
	sidebar.add_theme_stylebox_override("panel", Interface.surface(Color("22352d"), 10))
	row.add_child(sidebar)
	var sidebar_content := VBoxContainer.new()
	sidebar_content.add_theme_constant_override("separation", 8)
	sidebar.add_child(sidebar_content)
	_notes_scroll = ScrollContainer.new()
	_notes_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_notes_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sidebar_content.add_child(_notes_scroll)
	var notes := VBoxContainer.new()
	notes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	notes.add_theme_constant_override("separation", 8)
	_notes_scroll.add_child(notes)
	_inspection = _label("Geländezone antippen für Höhe und Gebäudeeffekt.", 13)
	notes.add_child(_inspection)
	_effects = _label("", 14)
	notes.add_child(_effects)

	_prep = VBoxContainer.new()
	_prep.add_theme_constant_override("separation", 6)
	notes.add_child(_prep)
	_prep.add_child(_label("Anmarschfeld", 14))
	_origin = OptionButton.new()
	_origin.custom_minimum_size.y = 44
	_origin.add_theme_font_size_override("font_size", _font_size(13))
	for id in world.battle_origins(target_id, defending, live_defense):
		var field: Dictionary = world.fields[id]
		_origin.add_item("%s · %s" % [id, Battle.BUILDINGS.get(field.building, "ohne Gebäude")])
		_origin.set_item_metadata(_origin.item_count - 1, id)
	if _origin.item_count > 0:
		_origin.select(0)
	_origin.item_selected.connect(func(_index): _refresh_preview())
	_prep.add_child(_origin)
	_pending = _label("", 15)
	_prep.add_child(_pending)
	for kind in Battle.TYPES:
		var type_name: String = Battle.TYPES[kind].name
		if not world.unlocked.has(kind):
			_prep.add_child(_label(type_name + " · Forschung erforderlich", 13))
			continue
		var editor := SpinBox.new()
		editor.min_value = 0
		editor.max_value = 2147483647
		editor.custom_minimum_size = Vector2(84, 44)
		editor.get_line_edit().add_theme_font_size_override("font_size", _font_size(13))
		var line := HBoxContainer.new()
		var caption := _label(type_name, 14)
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(caption)
		editor.accessibility_name = type_name
		editor.value_changed.connect(func(_value): _refresh_roster())
		line.add_child(editor)
		_prep.add_child(line)
		_roster[kind] = editor
	_launch_button = _button("Gefecht beginnen", _launch)
	sidebar_content.add_child(_launch_button)
	var credits := _label("Höhendaten: Mapzen Terrain Tiles · USGS und NOAA · Copernicus EU-DEM · DGM Österreich · Kartverket · Environment Agency 2015.", 10)
	stack.add_child(credits)

	var initial: Dictionary = world.battle_preview(target_id, defending, _origin_id(), live_defense)
	if bool(initial.ok):
		_roster.militia.set_value_no_signal(int(initial.budget))
	_refresh_preview()
	_back_button.grab_focus()

func _origin_id() -> String:
	return str(_origin.get_selected_metadata()) if _origin.selected >= 0 else ""

func _refresh_preview() -> void:
	plan = world.battle_preview(target_id, defending, _origin_id(), live_defense)
	if not bool(plan.ok):
		_effects.text = str(plan.reason)
		_launch_button.disabled = true
		return
	var preview := Battle.new()
	preview.setup(plan, {"militia": 1})
	board.simulation = preview
	board.queue_redraw()
	var attack: String = EFFECTS.get(plan.attacker_building, "kein Feldbauwerk")
	var defense: String = EFFECTS.get(plan.defender_building, "kein Feldbauwerk")
	_effects.text = "Anmarsch · %d m\n%s\nZielfeld · %d m\n%s\nHöhe stärkt Angriffe. Anstieg bremst. Die Verteidigung gewinnt nach %d Sekunden." % [
		preview.height_at(preview.deployment[0]), attack, preview.height_at(preview.deployment[1]),
		defense, int(Battle.TIME_LIMIT)]
	board.inspected = Vector2i(-1, -1)
	_inspection.text = "Geländezone antippen für Höhe und Gebäudeeffekt."
	_refresh_roster()

func _chosen() -> Dictionary:
	var result := {}
	for kind in _roster:
		result[kind] = int(_roster[kind].value)
	return result

func _refresh_roster() -> void:
	if _launch_button == null or not bool(plan.get("ok", false)):
		return
	var count := 0
	for recruits in _chosen().values():
		count += int(recruits)
	_pending.text = "%d / %d Rekruten aufgestellt · Gegner %d" % [count, plan.budget, plan.enemy]
	var incident := int(plan.get("event_supply", 0))
	if incident != 0:
		_pending.text += " · Ereignisversorgung %s%d" % ["+" if incident > 0 else "−", absi(incident)]
	if int(plan.get("road_supply", 0)) > 0:
		var line := "Schienennachschub" if int(plan.road_supply) == int(World.Roads.LEVELS[2].supply) else "Straßennachschub"
		_pending.text += " · %s +%d" % [line, plan.road_supply]
	if int(plan.get("council_guard", 0)) > 0:
		_pending.text += " · Grenzwache +%d" % plan.council_guard
	_launch_button.disabled = count < 1 or count > int(plan.budget)

func _launch() -> void:
	var next := world.launch_battle(target_id, defending, _origin_id(), _chosen(), live_defense)
	if next == null:
		_refresh_preview()
		return
	simulation = next
	board.simulation = simulation
	board.show_units = true
	board.inspected = Vector2i(-1, -1)
	_prep.hide()
	_launch_button.hide()
	_pause_button.show()
	_pause_button.grab_focus()
	_back_button.text = "Rückzug"
	_inspection.text = "Eigene Formation wählen. Gelände antippen zum Marschieren, Gegner antippen zum Verfolgen."
	simulation.paused = false
	_refresh_result()

func _process(delta: float) -> void:
	if simulation == null or simulation.paused or simulation.finished:
		return
	var before := simulation.elapsed
	simulation.advance(delta)
	if before != simulation.elapsed or simulation.finished:
		board.observe_step()
		_refresh_result()

func _choose_cell(cell: Vector2i) -> void:
	if board.simulation == null:
		return
	board.inspected = cell
	if simulation != null and not simulation.finished:
		var clicked := -1
		for unit in simulation.units:
			if unit.men > 0 and unit.cell == cell:
				clicked = unit.id
				break
		if clicked >= 0 and simulation.units[clicked].side == simulation.player_side:
			_selected = clicked
		elif _selected >= 0 and clicked >= 0:
			simulation.focus_enemy(_selected, clicked)
		elif _selected >= 0:
			simulation.order(_selected, cell)
	board.selected_unit = _selected
	if simulation == null or not simulation.finished:
		board.refresh_route()
		_refresh_inspection()
		_notes_scroll.scroll_vertical = 0
	board.queue_redraw()

func _refresh_inspection() -> void:
	if board.inspected.x < 0:
		return
	var ground := board.simulation
	var cell := board.inspected
	var area: String = {-1: "Grenzzone", 0: "Anmarschgebiet", 1: "Zielfeld"}[ground.zone_side(cell)]
	var value := "%s · %d m" % [area, ground.height_at(cell)]
	var building := ground.building_at(cell)
	if not building.is_empty():
		var ours: bool = building.side == ground.player_side
		var owner := "Eigene" if ours else "Feindliche"
		if building.kind != "palisade":
			owner += "r"
		value += "\n%s %s" % [owner, Battle.BUILDINGS[building.kind]]
		match building.kind:
			"palisade":
				var delay := ("%.2f" % Battle.PALISADE_ENTRY_DELAY).replace(".", ",")
				value += "\n+40 %% Deckung für die Besatzung. %s Eintritt +%s s." % ["Gegnerischer" if ours else "Eigener", delay]
			"storage":
				value += "\n+20 % Deckung für die Besatzung."
			"training":
				value += "\n+15 % Angriff für die Besatzung."
	if simulation != null and _selected >= 0:
		var selected: Dictionary = simulation.units[_selected]
		if not board.route.is_empty():
			var seconds := ("%.1f" % ground.remaining_march_time(_selected, board.route)).replace(".", ",")
			value += "\nMarschweg · ca. %s s" % seconds
			var climb := ground.height_at(board.route.back()) - ground.height_at(selected.cell)
			if climb != 0:
				value += " · Ziel %s%d m" % ["+" if climb > 0 else "−", absi(climb)]
		elif selected.men > 0 and selected.focus < 0 and selected.destination != selected.cell:
			value += "\nWeg blockiert"
		value += "\n%s · %d" % [Battle.TYPES[selected.kind].name, selected.men]
		if selected.focus >= 0 and simulation.units[selected.focus].men > 0:
			value += "\nVerfolgt %s" % Battle.TYPES[simulation.units[selected.focus].kind].name
	_inspection.text = value

func _toggle_pause() -> void:
	if simulation == null or simulation.finished:
		return
	simulation.paused = not simulation.paused
	_pause_button.text = "Fortsetzen" if simulation.paused else "Pause"

func request_back() -> void:
	if simulation == null:
		closed.emit()
	elif simulation.finished:
		if world.apply_battle(simulation):
			closed.emit()
	else:
		simulation.withdraw()
		_refresh_result()

func _refresh_result() -> void:
	board.queue_redraw()
	if simulation.finished:
		board.refresh_route()
		_pause_button.hide()
		_back_button.text = "Zur Feldkarte"
		_back_button.grab_focus()
		var victory := simulation.winner == simulation.player_side
		_clock.text = "%s · Eigene Ausfälle %d" % ["Sieg" if victory else "Niederlage", simulation.casualties(simulation.player_side)]
		if live_defense:
			_inspection.text = "Dein Haus hält das Grenzfeld." if victory else "Der Angreifer übernimmt das Grenzfeld bei der Rückkehr."
		elif defending:
			_inspection.text = "Verteidigungsprobe beendet."
		elif victory:
			_inspection.text = "Das Zielfeld wechselt bei der Rückkehr in deinen Besitz."
		else:
			_inspection.text = "Die Verteidigung hält das Zielfeld."
		return
	_clock.text = "Noch %02d s · Eigene %d · Gegner %d" % [
		ceili(Battle.TIME_LIMIT - simulation.elapsed), simulation.survivors(simulation.player_side), simulation.survivors(1 - simulation.player_side)]
	_refresh_inspection()

static func _font_size(base: int) -> int:
	return roundi(base * Interface.text_scale)

static func _label(text: String, pixels: int) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", _font_size(pixels))
	label.add_theme_color_override("font_color", Interface.readable(Color("fff6df")))
	return label

static func _button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(44, 44)
	button.add_theme_font_size_override("font_size", _font_size(14))
	button.pressed.connect(callback)
	return button
