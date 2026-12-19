extends Control
## Feldkampagne mit Gefechten und lokalem Spielstand.

signal closed
signal founding_requested(field: Control)

const Fields = preload("res://scripts/HistoricalFields.gd")
const FieldEventPanel = preload("res://scripts/HistoricalEventPanel.gd")
const RoadPanel = preload("res://scripts/HistoricalRoadPanel.gd")
const ResearchPanel = preload("res://scripts/HistoricalResearchPanel.gd")
const TimePanel = preload("res://scripts/HistoricalTimePanel.gd")
const FieldClock = preload("res://scripts/HistoricalFieldTime.gd")
const CourtPanel = preload("res://scripts/HistoricalCourtPanel.gd")
const DynastyPanel = preload("res://scripts/HistoricalDynastyPanel.gd")
const FieldMap = preload("res://scripts/HistoricalFieldMap.gd")
const BattlePanel = preload("res://scripts/HistoricalBattlePanel.gd")
const Interface = preload("res://scripts/ModernInterface.gd")
const Store = preload("res://scripts/HistoricalFieldStore.gd")

var rules := Fields.new()
var map: Control
var _map_frame: PanelContainer
var _seed: SpinBox
var _difficulty: OptionButton
var _target_year: OptionButton
var _place: OptionButton
var _culture: Label
var _status: Label
var _date: Button
var _clock := FieldClock.new()
var _time_panel: TimePanel
var _last_time_paint := 0
var _dynasty_button: Button
var _event_button: Button
var _event_panel: FieldEventPanel
var _road_button: Button
var _road_panel: RoadPanel
var _innovation_button: Button
var _innovation_panel: ResearchPanel
var _court_button: Button
var _court_panel: CourtPanel
var _founding_button: Button
var _dynasty_panel: DynastyPanel
var _details: Label
var _ledger: Label
var _settle: Button
var _training: Button
var _storage: Button
var _palisade: Button
var _specialize_button: Button
var _trade_button: Button
var _sfx: AudioStreamPlayer
var _music_layers: Dictionary = {}
var _music_state: String = "peace"
var _music_ducked: bool = false
var _attack: Button
var _defense: Button
var _politics: VBoxContainer
var _relations: Label
var _pact: Button
var _cession: Button
var _border_banner: PanelContainer
var _border_text: Label
var _jump_to_border: Button
var _border_actions: VBoxContainer
var _defend_field: Button
var _settle_claim: Button
var _treaty: Button
var _cede_field: Button
var _advance_button: Button
var _sidebar_scroll: ScrollContainer
var _research: Dictionary = {}
var battle_panel: BattlePanel
var battle_effects_enabled := true
var slot_revision := ""
var recovered_checkpoint := false
var _replace_save_dialog: ConfirmationDialog
var _new_game_dialog: ConfirmationDialog
var _switch_slot_dialog: ConfirmationDialog
var _replacement_revision := ""
var _pending_new_site := ""
var _pending_new_profile := {}
var _pending_new_target := 0
var _pending_switch_slot := 0
var _intro_dialog: AcceptDialog
var _summary_dialog: AcceptDialog
var autosave_enabled := true
var _last_save_time := ""
var _save_slot := 1
var _materials_bar: ProgressBar
var _event_countdown: ProgressBar
var _slot_picker: OptionButton

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_map_frame = PanelContainer.new()
	_map_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map_frame.add_theme_stylebox_override("panel", Interface.surface(Color("283d36"), 12))
	add_child(_map_frame)

	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 8)
	_map_frame.add_child(stack)
	var header := HFlowContainer.new()
	header.add_theme_constant_override("h_separation", 8)
	stack.add_child(header)
	header.add_child(_label("Feldkampagne", 23))
	_date = _button("", _show_time)
	_date.tooltip_text = "Kalender und Zeitlauf"
	_date.accessibility_name = "Kalender und Zeitlauf öffnen"
	header.add_child(_date)
	_dynasty_button = _button("Haus & Nachfolge", _show_dynasty)
	header.add_child(_dynasty_button)
	_court_button = _button("Hof", _show_court)
	header.add_child(_court_button)
	_road_button = _button("Wege", _show_roads)
	header.add_child(_road_button)
	_innovation_button = _button("Forschung", _show_innovations)
	header.add_child(_innovation_button)
	_event_button = _button("Ereignis", _show_field_event)
	header.add_child(_event_button)
	_event_button.hide()
	var close := _button("Zurück", request_back)
	header.add_child(close)
	var save := _button("Feldkampagne speichern", _save_campaign)
	header.add_child(save)
	var undo := _button("Rückgängig", _undo)
	header.add_child(undo)
	_slot_picker = OptionButton.new()
	_slot_picker.accessibility_name = "Speicherplatz"
	_slot_picker.custom_minimum_size.y = 44
	for i in range(1, Store.SLOT_COUNT + 1):
		_slot_picker.add_item("Slot %d" % i)
	_slot_picker.select(0)
	_slot_picker.item_selected.connect(func(index): _switch_slot(index + 1))
	header.add_child(_slot_picker)
	var load_slot := _button("Slot laden", _load_slot)
	header.add_child(load_slot)
	_replace_save_dialog = ConfirmationDialog.new()
	_replace_save_dialog.title = "Feldspielstand ersetzen?"
	_replace_save_dialog.dialog_text = "Im Speicherplatz liegt bereits ein Feldzug. Möchtest du ihn durch den aktuellen ersetzen?"
	_replace_save_dialog.get_label().autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_replace_save_dialog.get_label().custom_minimum_size.x = _pixels(270)
	_replace_save_dialog.get_label().add_theme_font_size_override("font_size", _pixels(14))
	_replace_save_dialog.get_ok_button().text = "Ersetzen"
	_replace_save_dialog.get_cancel_button().text = "Abbrechen"
	for action in [_replace_save_dialog.get_ok_button(), _replace_save_dialog.get_cancel_button()]:
		action.custom_minimum_size.y = 44
		action.add_theme_font_size_override("font_size", _pixels(14))
	_replace_save_dialog.confirmed.connect(func(): _commit_campaign(_replacement_revision))
	add_child(_replace_save_dialog)
	_new_game_dialog = ConfirmationDialog.new()
	_new_game_dialog.title = "Neuen Feldzug starten?"
	_new_game_dialog.dialog_text = "Der Speicherplatz ist belegt. Möchtest du ihn durch einen neuen Feldzug ersetzen?"
	_new_game_dialog.get_label().autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_new_game_dialog.get_label().custom_minimum_size.x = _pixels(270)
	_new_game_dialog.get_label().add_theme_font_size_override("font_size", _pixels(14))
	_new_game_dialog.get_ok_button().text = "Ersetzen"
	_new_game_dialog.get_cancel_button().text = "Abbrechen"
	for action in [_new_game_dialog.get_ok_button(), _new_game_dialog.get_cancel_button()]:
		action.custom_minimum_size.y = 44
		action.add_theme_font_size_override("font_size", _pixels(14))
	_new_game_dialog.confirmed.connect(func(): _execute_pending_new_game())
	_new_game_dialog.canceled.connect(func(): _pending_new_site = ""; _pending_new_profile = {}; _pending_new_target = 0)
	add_child(_new_game_dialog)
	_switch_slot_dialog = ConfirmationDialog.new()
	_switch_slot_dialog.title = "Speicherstand überschreiben?"
	_switch_slot_dialog.dialog_text = "Der Speicherstand hat sich geändert. Möchtest du ihn vor dem Wechsel überschreiben?"
	_switch_slot_dialog.get_label().autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_switch_slot_dialog.get_label().custom_minimum_size.x = _pixels(270)
	_switch_slot_dialog.get_label().add_theme_font_size_override("font_size", _pixels(14))
	_switch_slot_dialog.get_ok_button().text = "Überschreiben"
	_switch_slot_dialog.get_cancel_button().text = "Abbrechen"
	for action in [_switch_slot_dialog.get_ok_button(), _switch_slot_dialog.get_cancel_button()]:
		action.custom_minimum_size.y = 44
		action.add_theme_font_size_override("font_size", _pixels(14))
	_switch_slot_dialog.confirmed.connect(func(): _do_switch_slot(_pending_switch_slot))
	_switch_slot_dialog.canceled.connect(func(): _slot_picker.select(_save_slot - 1))
	add_child(_switch_slot_dialog)
	_intro_dialog = AcceptDialog.new()
	_intro_dialog.title = "Willkommen im Feldzug"
	_intro_dialog.dialog_text = "Ziel: Bis 2200 n. Chr. überleben und wachsen.\n\nWähle Felder, baue, forsche und verteidige Grenzen.\nMonate vergehen über den Zeitlauf.\nEreignisse und Grenzforderungen pausieren den Lauf."
	_intro_dialog.get_label().autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_intro_dialog.get_label().custom_minimum_size.x = _pixels(280)
	_intro_dialog.get_label().add_theme_font_size_override("font_size", _pixels(14))
	add_child(_intro_dialog)
	_summary_dialog = AcceptDialog.new()
	_summary_dialog.title = "Kampagne abgeschlossen"
	_summary_dialog.get_label().autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_summary_dialog.get_label().custom_minimum_size.x = _pixels(320)
	_summary_dialog.get_label().add_theme_font_size_override("font_size", _pixels(14))
	add_child(_summary_dialog)

	var bar := HFlowContainer.new()
	bar.add_theme_constant_override("h_separation", 6)
	stack.add_child(bar)
	_place = OptionButton.new()
	_place.accessibility_name = "Europäischen Startort wählen"
	_place.custom_minimum_size.y = 44
	_place.add_theme_font_size_override("font_size", _pixels(14))
	bar.add_child(_place)
	var seed_label := _label("Weltnummer", 13)
	bar.add_child(seed_label)
	_seed = SpinBox.new()
	_seed.accessibility_name = "Weltnummer"
	_seed.min_value = 1
	_seed.max_value = Fields.MAX_SEED
	_seed.custom_minimum_size = Vector2(142, 44)
	_seed.get_line_edit().add_theme_font_size_override("font_size", _pixels(14))
	_seed.value = randi_range(1, Fields.MAX_SEED)
	bar.add_child(_seed)
	_difficulty = OptionButton.new()
	_difficulty.accessibility_name = "Schwierigkeit"
	_difficulty.custom_minimum_size.y = 44
	_difficulty.add_theme_font_size_override("font_size", _pixels(14))
	for caption in ["Leicht", "Normal", "Schwer"]:
		_difficulty.add_item(caption)
	_difficulty.select(1)
	bar.add_child(_difficulty)
	_target_year = OptionButton.new()
	_target_year.accessibility_name = "Kampagnenziel"
	_target_year.custom_minimum_size.y = 44
	_target_year.add_theme_font_size_override("font_size", _pixels(14))
	for year in [500, 1000, 1500, 2200]:
		_target_year.add_item("Ziel %d n. Chr." % year)
		_target_year.set_item_metadata(_target_year.item_count - 1, year)
	_target_year.select(3)
	bar.add_child(_target_year)
	bar.add_child(_button("Neu starten", _restart))
	_founding_button = _button("Eigenes Feldhaus", func():
		_hide_time()
		founding_requested.emit(self))
	bar.add_child(_founding_button)
	bar.add_child(_button("Übersicht", func(): map.overview()))
	bar.add_child(_button("−", func(): map.zoom_by(0.75)))
	bar.add_child(_button("+", func(): map.zoom_by(1.33)))
	_border_banner = PanelContainer.new()
	var warning_style := Interface.surface(Color("824132"), 9)
	warning_style.border_color = Interface.cb_color(Color("d98659"))
	_border_banner.add_theme_stylebox_override("panel", warning_style)
	stack.add_child(_border_banner)
	var border_line := HBoxContainer.new()
	border_line.add_theme_constant_override("separation", 9)
	_border_banner.add_child(border_line)
	_border_text = _label("", 14)
	_border_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_border_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	border_line.add_child(_border_text)
	_jump_to_border = _button("Zum Grenzfeld", _focus_demand)
	border_line.add_child(_jump_to_border)
	_border_banner.hide()

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(row)
	map = FieldMap.new()
	map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map.custom_minimum_size = Vector2(160, 160)
	map.rules = rules
	map.field_selected.connect(_select)
	row.add_child(map)
	var sidebar := PanelContainer.new()
	sidebar.custom_minimum_size.x = 315
	sidebar.add_theme_stylebox_override("panel", Interface.surface(Color("20382e"), 12))
	row.add_child(sidebar)
	var sidebar_body := VBoxContainer.new()
	sidebar.add_child(sidebar_body)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	_sidebar_scroll = scroll
	sidebar_body.add_child(scroll)
	_time_panel = TimePanel.new()
	_time_panel.hide()
	sidebar_body.add_child(_time_panel)
	_time_panel.closed.connect(_hide_time)
	_time_panel.start_requested.connect(_start_time)
	_time_panel.pause_requested.connect(_pause_time)
	_dynasty_panel = DynastyPanel.new()
	_dynasty_panel.hide()
	_dynasty_panel.portraits = get_parent().get("PORTRAITS") if "PORTRAITS" in get_parent() else []
	_dynasty_panel.crests = get_parent().get("CRESTS") if "CRESTS" in get_parent() else []
	sidebar_body.add_child(_dynasty_panel)
	_dynasty_panel.closed.connect(_hide_dynasty)
	_dynasty_panel.proclaimed.connect(_proclaim_successor)
	_court_panel = CourtPanel.new()
	_court_panel.hide()
	sidebar_body.add_child(_court_panel)
	_court_panel.closed.connect(_hide_court)
	_court_panel.dispatch.connect(_dispatch_court)
	_court_panel.locate.connect(_locate_court)
	_road_panel = RoadPanel.new()
	_road_panel.hide()
	sidebar_body.add_child(_road_panel)
	_road_panel.closed.connect(_hide_roads)
	_road_panel.research_requested.connect(_research_unit.bind("roads"))
	_road_panel.construction_requested.connect(_construct_road)
	_road_panel.upgrade_requested.connect(_upgrade_road)
	_innovation_panel = ResearchPanel.new()
	_innovation_panel.hide()
	sidebar_body.add_child(_innovation_panel)
	_innovation_panel.closed.connect(_hide_innovations)
	_innovation_panel.research_requested.connect(_start_innovation)
	_event_panel = FieldEventPanel.new()
	_event_panel.hide()
	sidebar_body.add_child(_event_panel)
	_event_panel.closed.connect(_hide_field_event)
	_event_panel.chosen.connect(_choose_field_event)
	_event_panel.locate.connect(_locate_court)
	var notes := VBoxContainer.new()
	notes.add_theme_constant_override("separation", 8)
	notes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(notes)
	_culture = _label("", 17)
	_culture.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notes.add_child(_culture)
	_details = _label("", 14)
	_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notes.add_child(_details)
	_settle = _button("Siedlungsabkommen · 6", _settle_field)
	notes.add_child(_settle)
	_training = _button("Übungsplatz · 4", func(): _build("training"))
	notes.add_child(_training)
	_storage = _button("Speicher · 4", func(): _build("storage"))
	notes.add_child(_storage)
	_palisade = _button("Palisade · 4", func(): _build("palisade"))
	notes.add_child(_palisade)
	_specialize_button = _button("Spezialisieren", _specialize_field)
	notes.add_child(_specialize_button)
	_trade_button = _button("Handel · 5 → +1 Nahrung", _trade_food)
	notes.add_child(_trade_button)
	_sfx = AudioStreamPlayer.new()
	add_child(_sfx)
	_setup_music_layers()
	_attack = _button("Angriff vorbereiten", func(): _open_battle(false))
	notes.add_child(_attack)
	_defense = _button("Verteidigung testen", func(): _open_battle(true))
	notes.add_child(_defense)
	_border_actions = VBoxContainer.new()
	_border_actions.add_theme_constant_override("separation", 6)
	notes.add_child(_border_actions)
	notes.move_child(_border_actions, _details.get_index() + 1)
	var choices := _label("Der Vergleich sichert sechs Monate, der Grenzvertrag zehn Jahre Waffenruhe.", 12)
	choices.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_border_actions.add_child(choices)
	_defend_field = _button("Feld verteidigen", _open_battle.bind(true, true))
	_border_actions.add_child(_defend_field)
	_settle_claim = _button("Vergleich · %d Werkstoffe" % Fields.CONFLICT_COST, _decide_demand.bind("settle"))
	_border_actions.add_child(_settle_claim)
	_treaty = _button("Grenzvertrag · %d" % Fields.TREATY_COST, _decide_demand.bind("treaty"))
	_treaty.tooltip_text = "Zehn Jahre Waffenruhe und Versorgung für %d Werkstoffe" % Fields.TREATY_COST
	_border_actions.add_child(_treaty)
	_cede_field = _button("Feld abtreten", _decide_demand.bind("cede"))
	_border_actions.add_child(_cede_field)
	var diplomacy_panel := PanelContainer.new()
	diplomacy_panel.add_theme_stylebox_override("panel", Interface.surface(Color("233c37"), 9))
	notes.add_child(diplomacy_panel)
	_politics = VBoxContainer.new()
	_politics.add_theme_constant_override("separation", 6)
	diplomacy_panel.add_child(_politics)
	_politics.add_child(_label("Grenzgespräche", 14))
	_relations = _label("", 13)
	_relations.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_politics.add_child(_relations)
	_pact = _button("", _accept_offer.bind("pact"))
	_cession = _button("", _accept_offer.bind("cession"))
	_politics.add_child(_pact)
	_politics.add_child(_cession)

	notes.add_child(HSeparator.new())
	_ledger = _label("", 14)
	_ledger.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notes.add_child(_ledger)
	_materials_bar = ProgressBar.new()
	_materials_bar.show_percentage = false
	_materials_bar.custom_minimum_size.y = 10
	notes.add_child(_materials_bar)
	_event_countdown = ProgressBar.new()
	_event_countdown.show_percentage = false
	_event_countdown.custom_minimum_size.y = 10
	notes.add_child(_event_countdown)
	_advance_button = _button("Nächster Monat", _advance_month)
	_advance_button.tooltip_text = "Einen Monat weiter. Pausiert bei Ereignissen und Forderungen."
	sidebar_body.add_child(_advance_button)
	_research["archers"] = _button("Bogenbau erforschen · 6", _research_unit.bind("archers"))
	_research["guards"] = _button("Schildbau erforschen · 7", _research_unit.bind("guards"))
	for button in _research.values():
		notes.add_child(button)
	_status = _label("Farben zeigen Spielbesitz. Historische Namen markieren Fundorte.", 12)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(_status)
	set_process(false)

	if not rules.load_board():
		_status.text = "Die eingebettete Feldkarte konnte nicht gelesen werden."
		bar.hide()
		sidebar.hide()
		save.disabled = true
		_dynasty_button.disabled = true
		_court_button.disabled = true
		_road_button.disabled = true
		_innovation_button.disabled = true
		_date.disabled = true
		return
	for site in rules.sites:
		if site.playable:
			_place.add_item(site.name)
			_place.set_item_metadata(_place.item_count - 1, site.id)
	_place.select(0)
	if rules.player.is_empty():
		_restart()
	else:
		for index in _place.item_count:
			if _place.get_item_metadata(index) == rules.player:
				_place.select(index)
				break
		_seed.set_value_no_signal(rules.world_seed)
		_difficulty.select(clampi(rules.difficulty, 0, 2))
		var target_date = Fields.Calendar.from_index(rules.target_month - 1)
		var target_y: int = int(target_date.get("year", 2200))
		for i in _target_year.item_count:
			if int(_target_year.get_item_metadata(i)) == target_y:
				_target_year.select(i)
				break
		map.call_deferred("focus_on", rules._field_center(rules.fields[rules.selected]))
		_refresh()
		_status.text = "Vorheriger Feldspielstand wiederhergestellt." if recovered_checkpoint else "Feldkampagne fortgesetzt."
	_place.item_selected.connect(func(_index): _status.text = "Mit „Neu starten“ verwendest du den gewählten Startort und die Weltnummer.")
	close.grab_focus()

func _target_month() -> int:
	var year: int = int(_target_year.get_selected_metadata()) if _target_year.selected >= 0 else 2200
	return Fields.Calendar.to_index(year, 1)

func _restart() -> void:
	if _place.selected >= 0:
		_request_new_game(str(_place.get_selected_metadata()), {}, _target_month())

func _request_new_game(site: String, profile: Dictionary, target: int) -> void:
	var path := Store.slot_path(_save_slot)
	var saved := Store.revision(path)
	if not saved.is_empty():
		_pending_new_site = site
		_pending_new_profile = profile.duplicate()
		_pending_new_target = target
		_new_game_dialog.popup_centered()
		_new_game_dialog.get_cancel_button().grab_focus()
		return
	_execute_pending_new_game_direct(site, profile, target)

func _execute_pending_new_game() -> void:
	_execute_pending_new_game_direct(_pending_new_site, _pending_new_profile, _pending_new_target)

func _execute_pending_new_game_direct(site: String, profile: Dictionary, target: int) -> void:
	_pending_new_site = ""
	_pending_new_profile = {}
	_pending_new_target = 0
	if profile.is_empty():
		_begin_house(site, {}, target)
	else:
		if _begin_house(site, profile, target):
			for index in _place.item_count:
				if _place.get_item_metadata(index) == rules.player:
					_place.select(index)
					break
			_status.text = "%s beginnt mit einem Feld." % profile.house
			_dynasty_button.grab_focus()

func start_designed_house(profile: Dictionary) -> void:
	_request_new_game(str(profile.province), profile, _target_month())

func _begin_house(site: String, profile: Dictionary = {}, target: int = 0) -> bool:
	_hide_time()
	if not rules.begin(site, int(_seed.value), profile, _difficulty.selected, target):
		return false
	_clock = FieldClock.new()
	slot_revision = Store.revision(Store.slot_path(_save_slot))
	map.call_deferred("focus_on", rules.site_by_id(rules.player).point)
	_refresh()
	_status.text = "Farben zeigen Spielbesitz. Historische Namen markieren Fundorte."
	_autosave()
	if rules.month == 1 and not recovered_checkpoint:
		_intro_dialog.popup_centered()
	return true

func _show_dynasty() -> void:
	_hide_time()
	_hide_innovations()
	_hide_field_event()
	_hide_roads()
	_hide_court()
	_sidebar_scroll.hide()
	_dynasty_panel.open(rules)

func _hide_dynasty() -> void:
	if _dynasty_panel.visible:
		_dynasty_panel.hide()
		_sidebar_scroll.show()
		_dynasty_button.grab_focus()

func _show_court() -> void:
	_hide_time()
	_hide_innovations()
	_hide_field_event()
	_hide_roads()
	_hide_dynasty()
	_sidebar_scroll.hide()
	_court_panel.open(rules)

func _hide_court() -> void:
	if _court_panel.visible:
		_court_panel.hide()
		_sidebar_scroll.show()
		_court_button.grab_focus()

func _dispatch_court(kind: String) -> void:
	rules.snapshot_undo()
	var before := rules.materials
	if rules.dispatch_council(kind, rules.selected):
		_status.text = "%s beauftragt. (%+d Werkstoffe)" % [Fields.Council.ACTIONS[kind].name, rules.materials - before]
		_refresh()
		_autosave()
		_court_panel._locate.grab_focus()

func _locate_court(target: String) -> void:
	_select(target)
	map.focus_on(rules._field_center(rules.fields[target]))

func _show_roads() -> void:
	_hide_time()
	_hide_innovations()
	_hide_field_event()
	_hide_dynasty()
	_hide_court()
	_sidebar_scroll.hide()
	_road_panel.open(rules)

func _hide_roads() -> void:
	if _road_panel.visible:
		_road_panel.hide()
		_sidebar_scroll.show()
		_road_button.grab_focus()

func _construct_road(target: String) -> void:
	rules.snapshot_undo()
	var before := rules.materials
	if rules.lay_road(rules.selected, target):
		_status.text = "Der Straßenbau hat begonnen. (%+d Werkstoffe)" % (rules.materials - before)
		_refresh()
		_autosave()

func _upgrade_road(target: String) -> void:
	rules.snapshot_undo()
	var before := rules.materials
	if rules.upgrade_road(rules.selected, target):
		_status.text = "Der Ausbau beginnt. Die bestehende Verbindung bleibt nutzbar. (%+d Werkstoffe)" % (rules.materials - before)
		_refresh()
		_autosave()

func _show_innovations() -> void:
	_hide_time()
	_hide_field_event()
	_hide_dynasty()
	_hide_court()
	_hide_roads()
	_sidebar_scroll.hide()
	_innovation_panel.open(rules)

func _hide_innovations() -> void:
	if _innovation_panel.visible:
		_innovation_panel.hide()
		_sidebar_scroll.show()
		_innovation_button.grab_focus()

func _start_innovation(kind: String) -> void:
	rules.snapshot_undo()
	var before := rules.materials
	if rules.start_innovation(kind):
		_status.text = "%s beauftragt. (%+d Werkstoffe)" % [Fields.Innovations.name_of(kind), rules.materials - before]
		_refresh()
		_autosave()
		_advance_button.grab_focus()

func _show_field_event() -> void:
	if rules.pending_event().is_empty():
		return
	_hide_time()
	_hide_innovations()
	_hide_dynasty()
	_hide_court()
	_hide_roads()
	_sidebar_scroll.hide()
	_event_panel.open(rules)

func _hide_field_event() -> void:
	if _event_panel.visible:
		_event_panel.hide()
		_sidebar_scroll.show()
		if _event_button.visible:
			_event_button.grab_focus()

func _choose_field_event(id: String, index: int) -> void:
	rules.snapshot_undo()
	var decision := rules.event_choice(index)
	var prior := rules.pending_event()
	var before := rules.materials
	if rules.resolve_field_event(id, index):
		var delta := rules.materials - before
		_status.text = "%s. %s." % [decision.label, FieldEventPanel.effect_text(decision)]
		if delta != 0:
			_status.text += " (%+d Werkstoffe)" % delta
		_hide_field_event()
		_refresh()
		if not _advance_button.disabled:
			_advance_button.grab_focus()
		if battle_effects_enabled:
			map.flash_changes([prior.target])
		_autosave()

func _proclaim_successor(route: String) -> void:
	rules.snapshot_undo()
	var before := rules.materials
	if rules.proclaim_successor(route):
		var ruler := rules.ruler_summary()
		_status.text = "%s übernimmt die Herrschaft von %s. (%+d Werkstoffe)" % [ruler.name, ruler.predecessor, rules.materials - before]
		_refresh()
		_autosave()
		_dynasty_panel.open(rules)

func _save_campaign() -> void:
	_pause_time()
	var path := Store.slot_path(_save_slot)
	var saved := Store.revision(path)
	if not saved.is_empty() and saved != slot_revision:
		_replacement_revision = saved
		_replace_save_dialog.popup_centered()
		_replace_save_dialog.get_cancel_button().grab_focus()
		return
	_commit_campaign(saved)

func _commit_campaign(expected: String) -> void:
	var path := Store.slot_path(_save_slot)
	var result := Store.write_campaign(rules, path, expected)
	_status.text = result.message
	if bool(result.ok):
		slot_revision = Store.revision(path)
		_last_save_time = Time.get_datetime_string_from_system()

func _switch_slot(slot: int) -> void:
	_pause_time()
	var path := Store.slot_path(_save_slot)
	var saved := Store.revision(path)
	if not saved.is_empty() and saved != slot_revision:
		_pending_switch_slot = slot
		_switch_slot_dialog.popup_centered()
		_switch_slot_dialog.get_cancel_button().grab_focus()
		return
	_do_switch_slot(slot)

func _do_switch_slot(slot: int) -> void:
	_pause_time()
	_autosave(true)
	var previous_slot := _save_slot
	var previous_revision := slot_revision
	_save_slot = slot
	slot_revision = ""
	if not _load_slot():
		_save_slot = previous_slot
		slot_revision = previous_revision
		_slot_picker.select(previous_slot - 1)

func _load_slot() -> bool:
	var path := Store.slot_path(_save_slot)
	var loaded := Store.load_campaign(path)
	if not bool(loaded.ok):
		_status.text = "Slot %d: %s" % [_save_slot, str(loaded.get("message", "kein Speicherstand"))]
		slot_revision = ""
		return false
	rules = loaded.world
	_bind_rules(rules)
	slot_revision = str(loaded.get("revision", ""))
	_last_save_time = Time.get_datetime_string_from_system()
	_refresh()
	_status.text = "Slot %d geladen." % _save_slot
	return true

func _undo() -> void:
	_pause_time()
	if not rules.has_undo():
		_status.text = "Nichts rückgängig zu machen."
		return
	var state := rules.pop_undo()
	var restored := Fields.restore_checkpoint(state)
	if not bool(restored.ok):
		_status.text = "Rückgängig fehlgeschlagen."
		return
	rules = restored.world
	_bind_rules(rules)
	_status.text = "Letzte Aktion rückgängig gemacht."
	_refresh()
	_autosave()

func _bind_rules(new_rules: Fields) -> void:
	map.rules = new_rules
	_court_panel.rules = new_rules
	_road_panel.rules = new_rules
	_innovation_panel.rules = new_rules
	_event_panel.rules = new_rules
	if _time_panel != null:
		_time_panel.rules = new_rules

func _select(id: String) -> void:
	rules.selected = id
	_refresh()

func _input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var ids := rules.fields.keys()
	if ids.is_empty():
		return
	var index := ids.find(rules.selected)
	if index < 0:
		index = 0
	if event.keycode == KEY_LEFT or event.keycode == KEY_UP:
		index = (index - 1 + ids.size()) % ids.size()
		_select(str(ids[index]))
	elif event.keycode == KEY_RIGHT or event.keycode == KEY_DOWN:
		index = (index + 1) % ids.size()
		_select(str(ids[index]))

func _settle_field() -> void:
	rules.snapshot_undo()
	var before := rules.materials
	if rules.settle(rules.selected):
		_status.text = "Neue Siedlung gegründet. (%+d Werkstoffe)" % (rules.materials - before)
		_play_sfx("success")
		_pulse(_status)
		_refresh()
		_autosave()

func _build(kind: String) -> void:
	rules.snapshot_undo()
	var before := rules.materials
	if rules.build(rules.selected, kind):
		_status.text = "Bauwerk errichtet. (%+d Werkstoffe)" % (rules.materials - before)
		_play_sfx("build")
		_pulse(_status)
		_refresh()
		_autosave()

func _specialize_field() -> void:
	rules.snapshot_undo()
	var field: Dictionary = rules.fields.get(rules.selected, {})
	var current := str(field.get("specialization", ""))
	var order := ["", "food", "materials", "levy"]
	var index := order.find(current)
	var nxt: String = str(order[(index + 1) % order.size()])
	if rules.specialize(rules.selected, nxt):
		_status.text = "Spezialisierung gesetzt."
		_play_sfx("click")
		_pulse(_status)
		_refresh()
		_autosave()

func _trade_food() -> void:
	rules.snapshot_undo()
	if rules.trade_food(rules.selected):
		_status.text = "Handel abgeschlossen: +1 Nahrung."
		_play_sfx("success")
		_pulse(_status)
		_refresh()
		_autosave()

func _play_sfx(name: String) -> void:
	var stream = load("res://audio/%s.wav" % name)
	if stream:
		_sfx.stream = stream
		_sfx.play()

func _pulse(node: Control) -> void:
	if node == null:
		return
	node.scale = Vector2(1.08, 1.08)
	var tw := create_tween()
	tw.tween_property(node, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _research_unit(kind: String) -> void:
	rules.snapshot_undo()
	var before := rules.materials
	if rules.research(kind):
		_status.text = "Forschung abgeschlossen: %s. (%+d Werkstoffe)" % [kind, rules.materials - before]
		_refresh()
		_autosave()

func _advance_month() -> void:
	rules.snapshot_undo()
	_pause_time()
	var before := {}
	var road_sites: Array[String] = []
	if battle_effects_enabled:
		for segment in rules.road_links():
			if int(segment.get("work_due", segment.due)) == rules.month + 1:
				road_sites.assign([segment.from, segment.to])
		for entry in rules.fields.values():
			before[entry.id] = [entry.owner, entry.building]
	if not rules.advance_month():
		return
	_status.text = rules.month_news if not rules.month_news.is_empty() else "Ein Monat ist vergangen."
	if rules.succession_due():
		_status.text += " Die Nachfolge ist fällig."
	if rules.campaign_complete():
		_status.text = "Du hast das Ende des Kampagnenzeitraums erreicht."
	_refresh()
	if rules.campaign_complete():
		_show_campaign_summary()
	if not before.is_empty():
		var changed := road_sites
		for entry in rules.fields.values():
			if before[entry.id] != [entry.owner, entry.building]:
				changed.append(entry.id)
		map.flash_changes(changed)
	_autosave()

func _show_time() -> void:
	if _time_panel.visible:
		_hide_time()
		return
	_hide_dynasty()
	_hide_court()
	_hide_roads()
	_hide_innovations()
	_hide_field_event()
	_sidebar_scroll.hide()
	_advance_button.hide()
	_time_panel.open(rules, _clock)

func _hide_time() -> void:
	if _time_panel != null and _time_panel.visible:
		_pause_time()
		_time_panel.hide()
		_sidebar_scroll.show()
		_advance_button.show()
		_date.grab_focus()

func _start_time(destination: int, pause_events: bool) -> void:
	if _clock.start(rules, destination, pause_events):
		_last_time_paint = 0
		_status.text = "Zeitlauf bis %s." % Fields.Calendar.format_index(destination - 1)
		set_process(true)
	else:
		_status.text = str(TimePanel.REASONS.get(_clock.reason, "Wähle ein zukünftiges Datum."))
	_refresh()

func _pause_time() -> void:
	if _clock.running:
		_clock.stop()
		set_process(false)
		_status.text = TimePanel.REASONS.manual
		_refresh()

func _process(_delta: float) -> void:
	var was_running := _clock.running
	_clock.tick()
	var now := Time.get_ticks_msec()
	if _clock.running and now - _last_time_paint < 125:
		return
	_last_time_paint = now
	if not _clock.running:
		var stopped_reason := _clock.reason
		_status.text = str(TimePanel.REASONS.get(stopped_reason, rules.month_news))
		if stopped_reason == "target" and not rules.month_news.is_empty():
			_status.text += " " + rules.month_news
		set_process(false)
		_refresh()
		if was_running:
			_autosave()
			_handle_time_stop(stopped_reason)
		if rules.campaign_complete():
			_show_campaign_summary()
		return
	_refresh()

func _can_autosave() -> bool:
	if not autosave_enabled:
		return false
	var saved := Store.revision(Store.slot_path(_save_slot))
	return saved.is_empty() or saved == slot_revision

func _autosave(force: bool = false) -> void:
	if not force and not _can_autosave():
		return
	var path := Store.slot_path(_save_slot)
	var result := Store.write_campaign(rules, path)
	if bool(result.ok):
		slot_revision = Store.revision(path)
		_last_save_time = Time.get_datetime_string_from_system()

func _handle_time_stop(reason: String) -> void:
	match reason:
		"event":
			_show_field_event()
		"succession":
			_show_dynasty()
		"new_demand", "due_demand":
			_focus_demand()

func _show_campaign_summary() -> void:
	var s: Dictionary = rules.campaign_summary()
	var result := "Niederlage"
	if not bool(s.defeated):
		if bool(s.complete) and int(s.fields) >= 8 and int(s.levy) >= 40:
			result = "Triumph"
		elif bool(s.complete) and int(s.fields) >= 4:
			result = "Sieg"
		elif bool(s.complete):
			result = "Pyrrhussieg"
		else:
			result = "Abbruch"
	var text := "Ergebnis: %s\nHaus: %s\nHerrscher: %s (Generation %d)\nMonate: %d\nFelder: %d\nRekruten: %d\n" % [result, s.house, s.ruler, s.generation, s.months, s.fields, s.levy]
	if not s.log.is_empty():
		text += "\nWichtige Ereignisse:\n"
		for entry in s.log:
			text += "• %s\n" % entry
	_summary_dialog.dialog_text = text
	_summary_dialog.popup_centered()

func _accept_offer(kind: String) -> void:
	rules.snapshot_undo()
	var before := rules.materials
	if not rules.accept_offer(rules.selected, kind):
		return
	var delta := rules.materials - before
	_status.text = "Versorgungspakt geschlossen. Türkis markiert die Paktgrenze." if kind == "pact" else "Das Grenzfeld gehört jetzt deinem Haus."
	if delta != 0:
		_status.text += " (%+d Werkstoffe)" % delta
	_refresh()
	_autosave()
	if battle_effects_enabled:
		map.flash_changes([rules.selected])

func _focus_demand() -> void:
	var claim := rules.demand()
	if not claim.is_empty():
		_hide_time()
		_hide_dynasty()
		_hide_court()
		_hide_roads()
		_hide_innovations()
		_hide_field_event()
		_select(claim.target)
		map.focus_on(rules._field_center(rules.fields[claim.target]))
		var action := _defend_field
		if action.disabled:
			action = _cede_field if _settle_claim.disabled else _settle_claim
		action.grab_focus()
		_sidebar_scroll.call_deferred("ensure_control_visible", action)

func _decide_demand(decision: String) -> void:
	rules.snapshot_undo()
	var claim := rules.demand()
	if claim.is_empty():
		return
	var before := rules.materials
	var before_fields := int(rules.muster().fields)
	if not rules.resolve_demand(decision):
		return
	var delta := rules.materials - before
	var fields_delta := int(rules.muster().fields) - before_fields
	match decision:
		"settle":
			_status.text = "Vergleich geschlossen. Dein Haus behält das Feld."
		"treaty":
			_status.text = "Grenzvertrag geschlossen. Die Waffenruhe gilt zehn Jahre."
		"cede":
			_status.text = "Das Grenzfeld wurde abgetreten."
	_status.text += " (%+d Werkstoffe" % delta
	if fields_delta != 0:
		_status.text += ", %+d Felder" % fields_delta
	_status.text += ")"
	_refresh()
	_autosave()
	if battle_effects_enabled:
		map.flash_changes([claim.target])

func _open_battle(defending: bool, live_defense := false) -> void:
	_pause_time()
	if is_instance_valid(battle_panel):
		return
	var plan := rules.battle_preview(rules.selected, defending, "", live_defense)
	if not bool(plan.ok):
		_status.text = str(plan.reason)
		return
	battle_panel = BattlePanel.new()
	battle_panel.initial_effects = battle_effects_enabled
	battle_panel.configure(rules, rules.selected, defending, live_defense)
	battle_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	battle_panel.closed.connect(_close_battle)
	_map_frame.hide()
	add_child(battle_panel)

func _close_battle() -> void:
	var action := _defend_field if battle_panel.live_defense else (_defense if battle_panel.defending else _attack)
	if battle_panel.live_defense and battle_panel.simulation != null and battle_panel.simulation.finished:
		_status.text = "Grenzfeld gehalten. Gefechtsverluste sind verbucht." if battle_panel.simulation.winner == 1 else "Grenzfeld verloren. Der Angreifer übernimmt die Stellung."
	battle_effects_enabled = battle_panel.board.effects_enabled
	battle_panel.hide()
	battle_panel.queue_free()
	battle_panel = null
	_map_frame.show()
	_refresh()
	_autosave()
	if action.is_visible_in_tree():
		action.grab_focus()
	elif not _advance_button.disabled:
		_advance_button.grab_focus()

func request_back() -> void:
	if is_instance_valid(battle_panel):
		battle_panel.request_back()
	elif _time_panel.visible:
		_hide_time()
	elif _dynasty_panel.visible:
		_hide_dynasty()
	elif _court_panel.visible:
		_hide_court()
	elif _road_panel.visible:
		_hide_roads()
	elif _innovation_panel.visible:
		_hide_innovations()
	elif _event_panel.visible:
		_hide_field_event()
	else:
		_autosave()
		closed.emit()

func _refresh() -> void:
	_date.text = rules.date_text()
	_date.accessibility_name = "%s · Kalender und Zeitlauf" % _date.text
	if _time_panel.visible:
		_time_panel.refresh()
	var site := rules.site_by_id(rules.player)
	var ruler := rules.ruler_summary()
	var location: String = str(ruler.get("land", "")) if str(ruler.get("land", "")) != "" else str(site.get("culture", ""))
	_culture.text = "%s\n%s" % [str(ruler.get("house", "")), location]
	if ruler.has("trait") and not str(ruler.get("trait", "")).is_empty():
		_culture.text += " · %s" % str(ruler.get("trait", ""))
	_dynasty_button.text = "Nachfolge fällig" if rules.succession_due() else "Haus & Nachfolge"
	if _dynasty_panel.visible:
		_dynasty_panel.refresh(rules)
	if _court_panel.visible:
		_court_panel.refresh()
	if _road_panel.visible:
		_road_panel.refresh()
	if _innovation_panel.visible:
		_innovation_panel.refresh()
	var innovation: Dictionary = rules.innovation_state().active
	_innovation_button.text = "Forschung" if innovation.is_empty() else "Forschung · %d M." % (int(innovation.due) - rules.month)
	_event_button.visible = not rules.pending_event().is_empty()
	if _event_panel.visible:
		if _event_button.visible:
			_event_panel.refresh()
		else:
			_hide_field_event()
	var order := rules.council_order()
	_court_button.text = "Hof" if order.is_empty() else "Hof · %d M." % (int(order.due) - rules.month)
	var field: Dictionary = rules.fields.get(rules.selected, {})
	if field.is_empty():
		return
	var owner := "Freies Feld"
	if not str(field.owner).is_empty():
		owner = "Eigenes Feld" if field.owner == rules.player else str(rules.site_by_id(field.owner).name)
	elif field.building == "palisade":
		owner = "Unabhängiger Vorposten"
	var building: String = Fields.Battle.BUILDINGS.get(field.building, "Freier Bauplatz")
	var specialization: String = str(field.get("specialization", ""))
	var specialization_name := "keine"
	match specialization:
		"food": specialization_name = "Nahrung"
		"materials": specialization_name = "Werkstoffe"
		"levy": specialization_name = "Rekruten"
	_details.text = "%s · %s\n%s\nNahrung %d · Werkstoffe %d\nRekruten %d · %s\nSpezialisierung: %s" % [
		owner, "Küste" if field.coast else "Binnenland", Fields.TRAITS[int(field.trait)],
		field.food, field.materials, field.levy, building, specialization_name
	]
	_settle.visible = str(field.owner).is_empty()
	_settle.disabled = not rules.can_settle(rules.selected)
	_training.visible = field.owner == rules.player and field.building == ""
	_storage.visible = _training.visible
	_palisade.visible = _training.visible
	_training.disabled = not rules.can_build(rules.selected)
	_storage.disabled = _training.disabled
	_palisade.disabled = _training.disabled
	_specialize_button.visible = field.owner == rules.player
	_trade_button.visible = field.owner == rules.player
	if field.owner == rules.player:
		_specialize_button.text = "Spezialisieren (aktuell: %s)" % specialization_name
	_specialize_button.disabled = rules.materials < 2 and specialization.is_empty()
	_trade_button.disabled = rules.materials < 5
	_attack.visible = not rules.battle_origins(rules.selected, false).is_empty()
	_refresh_conflict()
	_defense.visible = not _border_actions.visible and not rules.battle_origins(rules.selected, true).is_empty()
	_refresh_diplomacy(field.owner)
	for kind in _research:
		_research[kind].visible = field.owner == rules.player and not rules.unlocked.has(kind)
		_research[kind].disabled = rules.materials < int(Fields.RESEARCH_COST[kind])
	var report := rules.muster()
	update_music()
	_ledger.text = "%d %s · %d Werkstoffe\nAushebung: %d Rekruten\nVeteranen %d · Moral %d %%\nGrundaufgebot %d · Übungsplätze +%d\nNachbarn +%d · Fernbonus +%d\nVersorgung %d%s · Monat %d" % [
		report.fields, "Feld" if report.fields == 1 else "Felder", rules.materials,
		report.levy, report.veterans, report.morale, report.base, report.training, report.links, report.distant,
		report.food + report.storage + report.pact_supply + report.court_supply,
		(" · Pakt +%d" % report.pact_supply) if report.pact_supply > 0 else "", rules.month]
	if int(report.court_supply) > 0:
		_ledger.text += "\nHofvorrat +%d Versorgung" % report.court_supply
	if int(report.lost) > 0:
		_ledger.text += "\nErsatzbedarf %d" % int(report.lost)
	_ledger.text += "\nJahreszeit: " + rules.season_name()
	var _td = Fields.Calendar.from_index(rules.target_month - 1)
	_ledger.text += "\nZiel: bis %d n. Chr. · %d Monate verbleiben" % [int(_td.get("year", 2200)), rules.target_month - rules.month]
	if not _last_save_time.is_empty():
		_ledger.text += "\nZuletzt gespeichert: %s" % _last_save_time
	_materials_bar.max_value = 60
	_materials_bar.value = clampi(rules.materials, 0, 60)
	var pending: Dictionary = rules.pending_event()
	if pending.is_empty():
		_event_countdown.visible = false
	else:
		_event_countdown.visible = true
		var remaining: int = 2 - (rules.month - int(pending.opened))
		_event_countdown.max_value = 2
		_event_countdown.value = clampi(remaining, 0, 2)
	map.queue_redraw()

func _refresh_conflict() -> void:
	var claim := rules.demand()
	var defeated := rules.is_defeated()
	_border_banner.visible = defeated or not claim.is_empty()
	_border_actions.visible = not claim.is_empty() and rules.selected == claim.target
	_jump_to_border.visible = not claim.is_empty()
	_advance_button.disabled = _clock.running or defeated or rules.demand_due() or rules.succession_due() or rules.campaign_complete()
	if defeated:
		_border_text.text = "Dein Haus hat sein letztes Feld verloren. Mit „Neu starten“ beginnt eine neue Feldkampagne."
	elif not claim.is_empty():
		var date := Fields.Calendar.format_index(int(claim.due) - 1)
		var force := mini(int(claim.strength), int(rules.muster(claim.house).levy))
		var own := int(rules.muster().levy)
		var own_fields := int(rules.muster().fields)
		var risk := ""
		if own_fields <= 1:
			risk = "\nWARNUNG: Abtretung bedeutet Niederlage."
		_border_text.text = "%s fordert ein Grenzfeld · %d Rekruten im Aufmarsch\n%s\nRisiko: %d eigene gegen %d feindliche Rekruten. Kosten: Vergleich %d, Vertrag %d.%s" % [rules.site_by_id(claim.house).name, force,
			"Frist abgelaufen. Kläre die Forderung vor dem nächsten Monat." if rules.demand_due() else "Frist bis %s" % date, own, force, Fields.CONFLICT_COST, Fields.TREATY_COST, risk]
	if _border_actions.visible:
		_defend_field.disabled = not bool(rules.battle_preview(rules.selected, true, "", true).ok)
		_settle_claim.disabled = rules.materials < Fields.CONFLICT_COST
		_treaty.disabled = rules.materials < Fields.TREATY_COST
		_cede_field.disabled = int(rules.muster().fields) <= 1

func _refresh_diplomacy(owner: String) -> void:
	var offer := rules.political_offer(rules.selected, "pact")
	var transfer := rules.political_offer(rules.selected, "cession")
	var remaining := rules.pact_until(owner) - rules.month
	var panel := _politics.get_parent() as Control
	panel.visible = not offer.is_empty() or not transfer.is_empty() or remaining > 0
	_pact.visible = not offer.is_empty()
	_pact.disabled = not bool(offer.get("ok", false))
	_pact.text = "Versorgungspakt · %d" % int(offer.get("cost", 0))
	_cession.visible = not transfer.is_empty()
	_cession.disabled = not bool(transfer.get("ok", false))
	_cession.text = "Feldübergabe · %d" % int(transfer.get("cost", 0))
	if remaining > 0:
		_relations.text = "+2 Versorgung · Waffenruhe\nNoch %d %s" % [remaining, "Monat" if remaining == 1 else "Monate"]
	else:
		_relations.text = "+2 Versorgung und Waffenruhe für sechs Monate."

static func _pixels(base: int) -> int:
	return roundi(base * Interface.text_scale)

static func _label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", _pixels(font_size))
	label.add_theme_color_override("font_color", Interface.readable(Color("fff6df")))
	return label

static func _button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(44, 44)
	button.add_theme_font_size_override("font_size", _pixels(14))
	button.add_theme_color_override("font_color", Interface.readable(Color("fff6df")))
	button.pressed.connect(callback)
	return button

func _setup_music_layers() -> void:
	var stream = load("res://assets/audio/ambient.wav")
	for name in ["base", "war", "peace", "victory"]:
		var player := AudioStreamPlayer.new()
		player.bus = "Musik"
		player.volume_db = -80.0
		if stream != null:
			player.stream = stream
			if stream is AudioStreamWAV:
				stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		add_child(player)
		player.play()
		_music_layers[name] = player
	update_music()

func music_layer_names() -> Array:
	return ["base", "war", "peace", "victory"]

func update_music() -> void:
	if _music_layers.is_empty():
		return
	var war := rules != null and rules.active_battle != null
	var victory := rules != null and rules.campaign_complete()
	var peace := not war and not victory
	_music_state = "war" if war else ("victory" if victory else "peace")
	_music_ducked = _event_panel != null and _event_panel.visible
	var duck := 0.3 if _music_ducked else 1.0
	for name in _music_layers:
		var player: AudioStreamPlayer = _music_layers[name]
		var target := 0.0
		match name:
			"base":
				target = 0.5
			"war":
				target = 0.9 if war else 0.0
			"peace":
				target = 0.9 if peace else 0.0
			"victory":
				target = 0.9 if victory else 0.0
		player.volume_db = linear_to_db(maxf(target * duck, 0.001)) if target > 0.0 else -80.0
