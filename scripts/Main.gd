extends Control
## Baut die Bronzezeit-Oberfläche: Startmenü, Herrscher-/Land-Erstellung, Karte,
## Hofpanel mit Familie und Intrigen, Ereignisse, Spielende.

const DataScript = preload("res://scripts/GameRegionData.gd")
const SaveStoreScript = preload("res://scripts/SaveStore.gd")
const HistoricalFieldStoreScript = preload("res://scripts/HistoricalFieldStore.gd")
const GameScript = preload("res://scripts/Game.gd")
const MapViewScript = preload("res://scripts/MapView.gd")
const WorldMiniMapScript = preload("res://scripts/WorldMiniMap.gd")
const FamilyTreeScript = preload("res://scripts/FamilyTree.gd")
const BannerGeneratorScript = preload("res://scripts/BannerGenerator.gd")
const UiKernelScript = preload("res://scripts/UiKernel.gd")
const ViewModelBuilder = preload("res://scripts/ViewModelBuilder.gd")
const AcceptanceDriverScript = preload("res://scripts/AcceptanceDriver.gd")
const ModernInterfaceScript = preload("res://scripts/ModernInterface.gd")
const LanSessionScript = preload("res://scripts/LanSession.gd")
const LanMenuScript = preload("res://scripts/LanMenu.gd")

const TEX_CARD = preload("res://assets/ui/card.png")
const TEX_BUTTON = preload("res://assets/ui/button.png")
const TEX_TITLE = preload("res://assets/ui/bq_beta_title.jpg")
const TEX_COURT = preload("res://assets/ui/court/court_hall.png")
const TEX_FAITH = preload("res://assets/ui/faith/faith_temple.png")

const SETTINGS_PATH := "user://einstellungen.cfg"
const RESOLUTIONS := [[1280, 720], [1600, 900], [1920, 1080]]
const EventArtFallbackScript := preload("res://scripts/EventArtFallback.gd")
const EVENT_ART_KEYS := {
	"hoftag": "event_court_reception",
	"hochzeit": "event_wedding",
	"kloster": "event_monastery",
	"zehnt": "event_tithe",
	"ernte": "event_harvest",
	"haendler": "event_merchant",
	"grenzstreit": "event_battle",
	"krankheit": "event_fever",
}

const INK := Color("edf3f5")
const INK_SOFT := Color("afbfca")
const CREAM := Color("edf3f5")

var game
var lan_session
var lan_menu
var lan_game_menu_button: Button
var kernel
var map_view
var map_mode_buttons: Dictionary = {}
var top_crest: TextureRect
var top_realm_label: Label
var map_header_title: Label
var map_header_meta: Label
var side_panel: PanelContainer
var side_toggle_btn: Button
var legend_button: Button
var minimap
var _side_hidden := false
var date_label: Label
var gold_label: Label
var prestige_label: Label
var renown_label: Label
var crest_rect: TextureRect
var portrait_rect: TextureRect
var title_label: Label
var info_label: Label
var family_label: Label
var hint_label: Label
var log_label: Label
var develop_btn: Button
var recruit_btn: Button
var attack_btn: Button
var court_btn: Button
var marry_btn: Button
var bed_btn: Button
var seduce_btn: Button
var murder_btn: Button
var kidnap_btn: Button
var ransom_btn: Button
var force_btn: Button
var speed_buttons: Array = []
var event_layer: Control
var event_art: TextureRect
var event_art_fallback: Control
var event_title: Label
var event_text: Label
var event_buttons: VBoxContainer
var over_layer: Control
var start_layer: Control
var newgame_layer: Control
var historical_field_start: Control
var historical_field_status: Label
var _start_field_button: Button
var _resume_field_button: Button
var _title_return_focus: Control
var title_status: Label
var start_box: VBoxContainer
var create_layer: Control
var edit_ruler: LineEdit
var edit_house: LineEdit
var edit_land: LineEdit
var create_sex: OptionButton
var create_home: OptionButton
var points_label: Label
var pick_layer: Control
var pick_title: Label
var pick_box: VBoxContainer
var pick_kind: String = ""
var tree_layer: Control
var tree_view
var tree_title: Label
var tree_list: VBoxContainer
var rule_layer: Control
var rule_title: Label
var rule_body: VBoxContainer
var research_label: Label
var infrastructure_layer: Control
var infrastructure_body: VBoxContainer
var research_buttons: Dictionary = {}
var road_buttons: VBoxContainer
var production_report: Dictionary = {}
var supply_snapshot: Dictionary = {}
var march_plan: Dictionary = {}
var sandbox_button: Button
var court_layer: Control
var court_title: Label
var court_body: VBoxContainer
var court_hall_preview: TextureRect
var court_hall_stage_label: Label
var court_hall_stats_label: Label
var court_hall_pips: HBoxContainer
var court_expectation_label: Label
var court_expectation_track: Control
var court_amenity_pips: Array = []
var court_amenity_buttons: Dictionary = {}
var faith_layer: Control
var faith_title: Label
var faith_body: VBoxContainer
var faith_heresy_icon: TextureRect
var faith_reform_icon: TextureRect
var faith_war_marker: PanelContainer
var faith_war_marker_icon: TextureRect
var faith_war_marker_label: Label
var custom_layer: Control
var custom_name: LineEdit
var custom_house: LineEdit
var custom_gender: OptionButton
var custom_age: SpinBox
var custom_portrait_preview: TextureRect
var custom_crest_preview: TextureRect
var custom_color_swatch: ColorRect
var custom_status: Label
var custom_stat_labels: Dictionary = {}
var custom_portrait_buttons: Array = []
var custom_crest_buttons: Array = []
var custom_portrait_group: ButtonGroup
var custom_crest_group: ButtonGroup
var custom_snapshot: Dictionary = {}
var custom_prev_speed: int = 0
var banner_generator
var banner_prev_speed: int = 0
var ambient_player: AudioStreamPlayer
var click_player: AudioStreamPlayer
var open_player: AudioStreamPlayer
var sound_btn: Button
var sound_on := true
var selected: String = ""
var settings := {
	"window_mode": 0,
	"resolution": 1,
	"vsync": 1,
	"ui_scale": 1.0,
	"ui_theme": ModernInterfaceScript.DEFAULT_APPEARANCE,
	"colorblind_mode": 0,
	"text_scale": 1.0,
	"map_motion": true,
	"music": 55,
	"sfx": 75,
	"muted": false,
	"autosave": true,
	"pause_events": true,
	"start_speed": 0,
}
var TOKENS: Dictionary = {}
var EVENT_ARTS: Dictionary = {}
var options_layer: Control
var options_tab_buttons: Dictionary = {}
var options_sections: Dictionary = {}
var options_status: Label
var opt_window_mode: OptionButton
var opt_resolution: OptionButton
var opt_vsync: OptionButton
var opt_ui_scale: HSlider
var opt_ui_scale_label: Label
var opt_theme: OptionButton
var opt_text_scale: OptionButton
var opt_music: HSlider
var opt_music_label: Label
var opt_sfx: HSlider
var opt_sfx_label: Label
var opt_muted: CheckButton
var opt_autosave: CheckButton
var opt_pause_events: CheckButton
var opt_start_speed: OptionButton
var opt_save_btn: Button
var opt_save_quit_btn: Button
var quit_layer: Control
var quit_status: Label
var _cli_resolution_locked := false
var accum: float = 0.0
var _lan_last_month := -1
var stat_values := {"martial": 6, "diplomacy": 6, "stewardship": 6, "intrigue": 6}
var stat_labels := {}
var stat_points: int = 20
var CRESTS: Array = []
var PORTRAITS: Array = []
var ICONS: Dictionary = {}

func _ready() -> void:
	kernel = UiKernelScript.new()
	kernel.save_handler = Callable(self, "_save")
	kernel.load_handler = Callable(self, "_load")
	_load_assets()
	_setup_audio_buses()
	_load_settings()
	ModernInterfaceScript.appearance = int(settings["ui_theme"])
	ModernInterfaceScript.colorblind_mode = int(settings.get("colorblind_mode", 0))
	ModernInterfaceScript.text_scale = float(settings["text_scale"])
	_apply_display_settings(false)
	# Headless-Tests brauchen keinen Audio-Stream; die Wiedergabe kann beim
	# harten Test-Quit eine Ressource offen halten.
	if DisplayServer.get_name() != "headless":
		_load_audio()
	_build()
	lan_session = LanSessionScript.new(DataScript)
	lan_session.name = "BangerQueensLan"
	add_child(lan_session)
	lan_menu = LanMenuScript.new()
	add_child(lan_menu)
	lan_menu.install(self, lan_session)
	lan_session.game_started.connect(_on_lan_started)
	lan_session.game_updated.connect(_on_lan_updated)
	lan_session.status_changed.connect(_on_lan_status)
	lan_session.lobby_changed.connect(_on_lan_lobby)
	lan_session.command_finished.connect(_on_lan_command_finished)
	var modern = ModernInterfaceScript.new()
	modern.install(self)
	_show_start()
	_apply_audio_settings()
	var args := OS.get_cmdline_user_args()
	if args.has("--acceptance"):
		var driver = AcceptanceDriverScript.new()
		add_child(driver)
		driver.begin(self, args)
	print("MAIN_READY version=%s" % ProjectSettings.get_setting("application/config/version"))

func _stop_audio() -> void:
	# Die laufende Ambient-Wiedergabe kann beim Engine-Shutdown eine Ressource
	# offen halten; vor dem Quit sauber stoppen und loesen.
	if ambient_player != null:
		ambient_player.stop()
		ambient_player.stream = null
	if click_player != null:
		click_player.stop()
		click_player.stream = null

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		# Der Fenster-Schließen-Knopf ist der harte Windows-Ausgang: laufende
		# Partie automatisch sichern, damit ein versehentliches Schließen nicht
		# den Fortschritt verliert. Die Menüs bieten zusätzlich die bewusste Wahl.
		if game != null:
			_write_save()
		_save_settings()
		_stop_audio()
		get_tree().quit()

func _exit_tree() -> void:
	if lan_session != null:
		lan_session.close_session("Das Spiel wurde beendet.")
	_stop_audio()

func _lan_active() -> bool:
	return lan_session != null and lan_session.phase != "idle"

func _show_lan_menu() -> void:
	if lan_menu != null:
		lan_menu.show_menu()

func _on_lan_started() -> void:
	game = lan_session.game
	_lan_last_month = game.calendar_index()
	kernel.bind_game(game)
	kernel.set_base_modal("game")
	selected = ""
	map_view.select("")
	for layer in [start_layer, newgame_layer, create_layer, pick_layer, tree_layer, rule_layer,
		court_layer, faith_layer, custom_layer, event_layer, over_layer]:
		if layer != null:
			layer.visible = false
	lan_menu.visible = false
	accum = 0.0
	refresh()

func _on_lan_updated() -> void:
	if lan_session.game != null:
		game = lan_session.game
		kernel.game = game
		var month_index: int = game.calendar_index()
		var annual_save: bool = lan_session.is_host and lan_session.phase == "playing" and bool(settings.get("autosave", false)) and game.month == 1 and _lan_last_month >= 0 and month_index > _lan_last_month
		_lan_last_month = month_index
		if annual_save:
			var saved: Dictionary = lan_session.save_host()
			lan_session.status = "WLAN-Partie automatisch gespeichert." if saved.ok else str(saved.message)
		refresh()

func _on_lan_command_finished(result: Dictionary) -> void:
	if not str(result.get("message", "")).is_empty():
		lan_session.status = str(result.message)
	refresh()
	lan_menu.refresh()

func _on_lan_status() -> void:
	if _lan_active() and hint_label != null:
		hint_label.text = "WLAN · " + lan_session.status
	if lan_session != null and (lan_session.phase == "disconnected" or lan_session.needs_lobby_return()) and lan_menu != null:
		lan_menu.show_menu()

func _on_lan_lobby() -> void:
	if lan_session != null and lan_session.phase == "lobby" and not start_layer.visible and lan_menu != null:
		lan_menu.show_menu()

func _lan_editor_blocked() -> bool:
	if not _lan_active():
		return false
	lan_session.status = "Während der WLAN-Partie bleiben Herrschereditor und Wappengenerator geschlossen."
	_on_lan_status()
	return true

func _load_audio() -> void:
	ambient_player = AudioStreamPlayer.new()
	ambient_player.bus = "Musik"
	ambient_player.volume_db = -10.0
	var amb = load("res://assets/audio/ambient.wav")
	if amb != null:
		ambient_player.stream = amb
		if amb is AudioStreamWAV:
			amb.loop_mode = AudioStreamWAV.LOOP_FORWARD
			amb.loop_begin = 0
			amb.loop_end = int(amb.get_length() * float(amb.mix_rate))
		add_child(ambient_player)
		ambient_player.play()
	click_player = AudioStreamPlayer.new()
	click_player.bus = "Effekte"
	click_player.volume_db = -3.0
	var clk = load("res://assets/audio/click.wav")
	if clk != null:
		click_player.stream = clk
		add_child(click_player)
	open_player = AudioStreamPlayer.new()
	open_player.bus = "Effekte"
	open_player.volume_db = -5.0
	var opn = load("res://assets/audio/open.wav")
	if opn != null:
		open_player.stream = opn
		add_child(open_player)

func _setup_audio_buses() -> void:
	for bus_name in ["Musik", "Effekte"]:
		if AudioServer.get_bus_index(bus_name) >= 0:
			continue
		AudioServer.add_bus()
		var idx: int = AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, bus_name)
		AudioServer.set_bus_send(idx, "Master")

func _apply_audio_settings() -> void:
	sound_on = not bool(settings.get("muted", false))
	if ambient_player != null:
		ambient_player.stream_paused = not sound_on
	var music_idx: int = AudioServer.get_bus_index("Musik")
	var sfx_idx: int = AudioServer.get_bus_index("Effekte")
	var music_linear: float = clampf(float(settings.get("music", 55)) / 100.0, 0.0, 1.0)
	var sfx_linear: float = clampf(float(settings.get("sfx", 75)) / 100.0, 0.0, 1.0)
	if music_idx >= 0:
		AudioServer.set_bus_volume_db(music_idx, linear_to_db(maxf(music_linear, 0.001)))
		AudioServer.set_bus_mute(music_idx, not sound_on or music_linear <= 0.001)
	if sfx_idx >= 0:
		AudioServer.set_bus_volume_db(sfx_idx, linear_to_db(maxf(sfx_linear, 0.001)))
		AudioServer.set_bus_mute(sfx_idx, not sound_on or sfx_linear <= 0.001)
	AudioServer.set_bus_mute(0, not sound_on)
	if sound_btn != null:
		sound_btn.text = "Ton an" if sound_on else "Ton aus"
	if opt_music_label != null:
		opt_music_label.text = "%d %%" % int(settings["music"])
	if opt_sfx_label != null:
		opt_sfx_label.text = "%d %%" % int(settings["sfx"])

func _load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(SETTINGS_PATH) != OK:
		return
	settings["window_mode"] = clampi(int(cf.get_value("bild", "fenstermodus", 0)), 0, 1)
	settings["resolution"] = clampi(int(cf.get_value("bild", "aufloesung", 1)), 0, RESOLUTIONS.size() - 1)
	settings["vsync"] = clampi(int(cf.get_value("bild", "vsync", 1)), 0, 2)
	settings["ui_scale"] = clampf(float(cf.get_value("bild", "ui_scale", 1.0)), 0.8, 1.2)
	settings["ui_theme"] = clampi(int(cf.get_value("bild", "ui_theme", ModernInterfaceScript.DEFAULT_APPEARANCE)), 0, ModernInterfaceScript.THEME_NAMES.size() - 1)
	settings["colorblind_mode"] = clampi(int(cf.get_value("bild", "farbenblind", 0)), 0, ModernInterfaceScript.COLORBLIND_MODES.size() - 1)
	settings["text_scale"] = clampf(float(cf.get_value("bild", "text_scale", 1.0)), 1.0, 2.0)
	settings["map_motion"] = bool(cf.get_value("bild", "kartenanimation", true))
	settings["music"] = clampi(int(cf.get_value("ton", "musik", 55)), 0, 100)
	settings["sfx"] = clampi(int(cf.get_value("ton", "effekte", 75)), 0, 100)
	settings["muted"] = bool(cf.get_value("ton", "stumm", false))
	settings["autosave"] = bool(cf.get_value("spiel", "autosave", true))
	settings["pause_events"] = bool(cf.get_value("spiel", "ereignisse_pausieren", true))
	settings["start_speed"] = clampi(int(cf.get_value("spiel", "starttempo", 0)), 0, 3)

func _save_settings() -> void:
	var cf := ConfigFile.new()
	cf.set_value("bild", "fenstermodus", int(settings["window_mode"]))
	cf.set_value("bild", "aufloesung", int(settings["resolution"]))
	cf.set_value("bild", "vsync", int(settings["vsync"]))
	cf.set_value("bild", "ui_scale", float(settings["ui_scale"]))
	cf.set_value("bild", "ui_theme", int(settings["ui_theme"]))
	cf.set_value("bild", "farbenblind", int(settings["colorblind_mode"]))
	cf.set_value("bild", "text_scale", float(settings["text_scale"]))
	cf.set_value("bild", "kartenanimation", bool(settings["map_motion"]))
	cf.set_value("ton", "musik", int(settings["music"]))
	cf.set_value("ton", "effekte", int(settings["sfx"]))
	cf.set_value("ton", "stumm", bool(settings["muted"]))
	cf.set_value("spiel", "autosave", bool(settings["autosave"]))
	cf.set_value("spiel", "ereignisse_pausieren", bool(settings["pause_events"]))
	cf.set_value("spiel", "starttempo", int(settings["start_speed"]))
	cf.save(SETTINGS_PATH)

func _apply_display_settings(force: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	# Ein per CLI vorgegebenes Testfenster nicht durch gespeicherte Werte
	# überschreiben; eine bewusste Änderung im Optionsmenü (force) gewinnt.
	if not force and OS.get_cmdline_args().has("--resolution"):
		_cli_resolution_locked = true
	if not force and _cli_resolution_locked:
		return
	var win := get_window()
	if int(settings["window_mode"]) == 1:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		var res: Array = RESOLUTIONS[clampi(int(settings["resolution"]), 0, RESOLUTIONS.size() - 1)]
		DisplayServer.window_set_size(Vector2i(int(res[0]), int(res[1])))
	match int(settings["vsync"]):
		0:
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		2:
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ADAPTIVE)
		_:
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	win.content_scale_factor = clampf(float(settings["ui_scale"]), 0.8, 1.2)

func _play_click() -> void:
	if click_player != null:
		click_player.play()

func _play_open() -> void:
	if open_player != null:
		open_player.play()

func _toggle_sound() -> void:
	settings["muted"] = not bool(settings.get("muted", false))
	_apply_audio_settings()
	_save_settings()
	if opt_muted != null:
		opt_muted.set_pressed_no_signal(not bool(settings["muted"]))

func _load_assets() -> void:
	for i in 9:
		var t = load("res://assets/crests/crest_%d.png" % i)
		if t != null:
			CRESTS.append(t)
	PORTRAITS.clear()
	for i in 48:
		var t2 = load("res://assets/portraits_hd/portrait_%02d.png" % (i + 1))
		if t2 == null:
			t2 = load("res://assets/portraits/portrait_%d.png" % i)
		PORTRAITS.append(t2)
	for n in ["gold", "prestige", "sword", "heart", "ring", "mask", "dagger", "chain", "crown", "scroll"]:
		var t3 = load("res://assets/icons/icon_%s.png" % n)
		if t3 != null:
			ICONS[n] = t3
	TOKENS.clear()
	for n in ["terrain_plains", "terrain_farmland", "terrain_forest", "terrain_hills", "terrain_mountains", "terrain_marsh", "terrain_coast", "terrain_steppe", "terrain_heath", "building_barracks", "building_walls", "building_market", "unit_levy", "unit_archer", "unit_knight", "unit_siege", "unit_fleet", "legacy_war", "legacy_crown", "legacy_guile", "council_marshal", "council_chancellor", "council_steward", "council_spymaster", "contract_0", "contract_1", "contract_2", "relic_crown", "relic_blade", "relic_seal", "faith_sun", "faith_moon", "faith_earth"]:
		var tex = load("res://assets/ui/tokens/%s.png" % n)
		if tex != null:
			TOKENS[n] = tex
	for key in GameScript.FAITH_TOKEN_ORDER:
		var token_name := "faith_%s" % str(key)
		var token_tex = load("res://assets/ui/tokens/%s.png" % token_name)
		if token_tex != null:
			TOKENS[token_name] = token_tex
	EVENT_ARTS.clear()
	for n in EVENT_ART_KEYS.values():
		var tex = load("res://assets/ui/events/%s.png" % n)
		if tex != null:
			EVENT_ARTS[n] = tex

# --- Stile ---------------------------------------------------------------

func _card_style(cm: int = 18) -> StyleBoxFlat:
	return ModernInterfaceScript.surface(ModernInterfaceScript.PANEL, cm)

func _btn_style(bright: float) -> StyleBoxFlat:
	return ModernInterfaceScript.surface(Color(0.11, 0.21, 0.27).lightened(maxf(0, bright - 1.0) * 0.4), 12)

func _flat(bg: Color, line := Color(0, 0, 0, 0), width: int = 0, preserve_color: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	if not preserve_color and bg.r > bg.b * 1.3 and bg.g < 0.3:
		bg = Color(0.075, 0.14, 0.19, bg.a)
	sb.set_meta("atlas_bg", bg)
	sb.set_meta("atlas_fixed_color", preserve_color)
	sb.bg_color = bg if preserve_color else ModernInterfaceScript._surface_color(bg)
	if width > 0:
		sb.border_width_left = width
		sb.border_width_right = width
		sb.border_width_top = width
		sb.border_width_bottom = width
		sb.border_color = line
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb

func _field_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.set_meta("atlas_bg", Color("101e2b"))
	sb.bg_color = ModernInterfaceScript._surface_color(Color("101e2b"))
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_top = 2
	sb.border_width_bottom = 2
	sb.border_color = Color(0.45, 0.32, 0.17)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb

func _label(text: String, px: int, col := INK) -> Label:
	var l := Label.new()
	l.text = text
	l.set_meta("atlas_color", col)
	l.set_meta("atlas_font_size", px)
	l.add_theme_font_size_override("font_size", int(round(px * ModernInterfaceScript.text_scale)))
	l.add_theme_color_override("font_color", ModernInterfaceScript.readable(col))
	return l

func _button(text: String, cb: Callable, icon_name := "") -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 50)
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_color_override("font_color", ModernInterfaceScript.readable(CREAM))
	b.add_theme_color_override("font_hover_color", ModernInterfaceScript.readable(Color.WHITE))
	b.add_theme_color_override("font_pressed_color", ModernInterfaceScript.readable(CREAM))
	b.add_theme_color_override("font_disabled_color", ModernInterfaceScript.disabled_text())
	b.add_theme_stylebox_override("normal", _btn_style(1.0))
	b.add_theme_stylebox_override("hover", _btn_style(1.18))
	b.add_theme_stylebox_override("pressed", _btn_style(0.82))
	b.add_theme_stylebox_override("disabled", _btn_style(0.55))
	b.add_theme_stylebox_override("focus", ModernInterfaceScript.focus_surface())
	if icon_name != "" and ICONS.has(icon_name):
		b.icon = ICONS[icon_name]
		b.add_theme_constant_override("icon_max_width", 22)
	b.pressed.connect(cb)
	b.pressed.connect(_play_click)
	return b

func _title_button(text: String, cb: Callable, icon_name := "") -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 54)
	b.add_theme_font_size_override("font_size", 20)
	b.add_theme_color_override("font_color", Color(0.97, 0.91, 0.78))
	b.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	b.add_theme_color_override("font_pressed_color", Color(0.84, 0.77, 0.62))
	b.add_theme_stylebox_override("normal", _flat(Color(0.07, 0.05, 0.03, 0.82), Color(0.56, 0.42, 0.20), 1))
	b.add_theme_stylebox_override("hover", _flat(Color(0.18, 0.12, 0.06, 0.94), Color(0.90, 0.70, 0.34), 2))
	b.add_theme_stylebox_override("pressed", _flat(Color(0.04, 0.03, 0.02, 0.96), Color(0.90, 0.70, 0.34), 2))
	b.add_theme_stylebox_override("focus", _flat(Color(0.10, 0.07, 0.04, 0.90), Color(0.72, 0.56, 0.28), 1))
	if icon_name != "" and ICONS.has(icon_name):
		b.icon = ICONS[icon_name]
		b.add_theme_constant_override("icon_max_width", 24)
	b.pressed.connect(cb)
	b.pressed.connect(_play_click)
	return b

func _map_tool(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(48, 38)
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_color_override("font_color", CREAM)
	b.add_theme_stylebox_override("normal", _flat(Color(0.10, 0.07, 0.05, 0.88), Color(0.66, 0.50, 0.25), 1))
	b.add_theme_stylebox_override("hover", _flat(Color(0.20, 0.14, 0.08, 0.95), Color(0.86, 0.68, 0.34), 1))
	b.add_theme_stylebox_override("pressed", _flat(Color(0.06, 0.04, 0.03, 0.95), Color(0.86, 0.68, 0.34), 1))
	b.pressed.connect(cb)
	b.pressed.connect(_play_click)
	return b

func _spacer() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c

# --- Aufbau --------------------------------------------------------------

func _build() -> void:
	var back := ColorRect.new()
	back.set_meta("atlas_background", true)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.color = Color(0.07, 0.06, 0.05)
	add_child(back)

	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	# Kopfzeile: Haus, Zeit, Ressourcen und Zeitsteuerung wie eine Weltkarten-Leiste.
	var top := PanelContainer.new()
	top.custom_minimum_size = Vector2(0, 64)
	top.add_theme_stylebox_override("panel", _flat(Color(0.075, 0.055, 0.035), Color(0.62, 0.46, 0.22), 2))
	root.add_child(top)
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 9)
	top.add_child(top_row)
	var realm_block := HBoxContainer.new()
	realm_block.add_theme_constant_override("separation", 8)
	top_row.add_child(realm_block)
	top_crest = TextureRect.new()
	top_crest.custom_minimum_size = Vector2(38, 46)
	top_crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	top_crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	realm_block.add_child(top_crest)
	top_realm_label = _label("Haus Wessex", 17, CREAM)
	realm_block.add_child(top_realm_label)
	var date_box := PanelContainer.new()
	date_box.add_theme_stylebox_override("panel", _flat(Color(0.11, 0.08, 0.05, 0.92), Color(0.42, 0.31, 0.16), 1))
	top_row.add_child(date_box)
	date_label = _label("Hartung 2000 v. Chr.", 16, Color(0.98, 0.86, 0.56))
	date_box.add_child(date_label)
	top_row.add_child(_spacer())
	var res_box := HBoxContainer.new()
	res_box.add_theme_constant_override("separation", 13)
	top_row.add_child(res_box)
	gold_label = _label("Gold: 0", 15, Color(0.98, 0.82, 0.38))
	res_box.add_child(gold_label)
	prestige_label = _label("Prestige: 0", 15, Color(0.78, 0.88, 1.0))
	res_box.add_child(prestige_label)
	renown_label = _label("Ruhm: 0", 15, Color(0.95, 0.74, 0.44))
	res_box.add_child(renown_label)
	top_row.add_child(_spacer())
	sound_btn = Button.new()
	sound_btn.text = "Ton an"
	sound_btn.custom_minimum_size = Vector2(60, 34)
	sound_btn.add_theme_font_size_override("font_size", 11)
	sound_btn.add_theme_color_override("font_color", CREAM)
	sound_btn.add_theme_stylebox_override("normal", _flat(Color(0.10, 0.07, 0.05, 0.8), Color(0.50, 0.38, 0.18), 1))
	sound_btn.add_theme_stylebox_override("hover", _flat(Color(0.20, 0.14, 0.08, 0.95), Color(0.86, 0.68, 0.34), 1))
	sound_btn.pressed.connect(_toggle_sound)
	top_row.add_child(sound_btn)
	var options_btn := Button.new()
	options_btn.text = "Optionen"
	options_btn.custom_minimum_size = Vector2(72, 34)
	options_btn.add_theme_font_size_override("font_size", 11)
	options_btn.add_theme_color_override("font_color", CREAM)
	options_btn.add_theme_stylebox_override("normal", _flat(Color(0.10, 0.07, 0.05, 0.8), Color(0.50, 0.38, 0.18), 1))
	options_btn.add_theme_stylebox_override("hover", _flat(Color(0.20, 0.14, 0.08, 0.95), Color(0.86, 0.68, 0.34), 1))
	options_btn.pressed.connect(_show_options)
	options_btn.pressed.connect(_play_click)
	top_row.add_child(options_btn)
	for i in 4:
		var names := ["Pause", "x1", "x2", "x3"]
		var b := Button.new()
		b.text = names[i]
		b.custom_minimum_size = Vector2(44, 34)
		b.add_theme_font_size_override("font_size", 13)
		b.add_theme_color_override("font_color", CREAM)
		b.add_theme_stylebox_override("normal", _flat(Color(0.10, 0.07, 0.05, 0.8), Color(0.46, 0.35, 0.18), 1))
		b.add_theme_stylebox_override("hover", _flat(Color(0.20, 0.14, 0.08, 0.95), Color(0.86, 0.68, 0.34), 1))
		b.add_theme_stylebox_override("pressed", _flat(Color(0.28, 0.20, 0.10, 0.98), Color(0.96, 0.78, 0.38), 2))
		b.pressed.connect(_set_speed.bind(i))
		speed_buttons.append(b)
		top_row.add_child(b)

	# Inhalt: Die Karte ist die Hauptfläche; der Hof liegt als Seitenpanel daneben.
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 0)
	root.add_child(row)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(left)

	var map_wrap := Control.new()
	map_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_wrap.custom_minimum_size = Vector2(420, 320)
	left.add_child(map_wrap)
	map_view = MapViewScript.new()
	map_view.set_map_motion_enabled(bool(settings["map_motion"]))
	map_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_view.province_selected.connect(_on_province_selected)
	map_view.province_activated.connect(_on_province_activated)
	map_view.army_selected.connect(_on_army_selected)
	map_view.construction_selected.connect(_on_construction_selected)
	map_view.map_mode_changed.connect(_on_map_mode_changed)
	map_view.atlas_location_selected.connect(_on_atlas_location_selected)
	map_wrap.add_child(map_view)

	# HUD-Plaketten und Werkzeuge schweben über der Karte; die Karte bleibt
	# bis zum Rand bedienbar und muss nicht mehr in feste Leisten eingepasst werden.
	var hud := Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_wrap.add_child(hud)
	var map_header := PanelContainer.new()
	map_header.set_anchors_preset(Control.PRESET_TOP_LEFT)
	map_header.offset_left = 12
	map_header.offset_top = 12
	map_header.offset_right = 296
	map_header.offset_bottom = 78
	map_header.add_theme_stylebox_override("panel", _flat(Color(0.045, 0.035, 0.022, 0.88), Color(0.68, 0.51, 0.24, 0.86), 1))
	hud.add_child(map_header)
	var mh_box := VBoxContainer.new()
	mh_box.add_theme_constant_override("separation", 1)
	map_header.add_child(mh_box)
	map_header_title = _label("WELTKARTE · POLITIK", 15, CREAM)
	map_header_title.clip_text = true
	mh_box.add_child(map_header_title)
	map_header_meta = _label("%d Spielregionen · 9 Königreiche · 3 Reiche" % DataScript.provinces().size(), 10, Color(0.88, 0.80, 0.64))
	map_header_meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mh_box.add_child(map_header_meta)

	var ticker := PanelContainer.new()
	ticker.set_anchors_preset(Control.PRESET_CENTER_TOP)
	ticker.offset_left = -140
	ticker.offset_top = 12
	ticker.offset_right = 140
	ticker.offset_bottom = 42
	ticker.add_theme_stylebox_override("panel", _flat(Color(0.06, 0.045, 0.028, 0.84), Color(0.42, 0.32, 0.17, 0.72), 1))
	hud.add_child(ticker)
	log_label = _label("", 10, Color(0.92, 0.86, 0.72))
	log_label.clip_text = true
	log_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	ticker.add_child(log_label)

	var map_tools := HBoxContainer.new()
	map_tools.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	map_tools.offset_left = -282
	map_tools.offset_top = 12
	map_tools.offset_right = -12
	map_tools.offset_bottom = 46
	map_tools.add_theme_constant_override("separation", 4)
	hud.add_child(map_tools)
	var zoom_out := _map_tool("−", func(): map_view.zoom_by(0.8))
	zoom_out.custom_minimum_size = Vector2(44, 34)
	zoom_out.tooltip_text = "Herauszoomen (−)"
	map_tools.add_child(zoom_out)
	var zoom_in := _map_tool("+", func(): map_view.zoom_by(1.25))
	zoom_in.custom_minimum_size = Vector2(44, 34)
	zoom_in.tooltip_text = "Hineinzoomen (+)"
	map_tools.add_child(zoom_in)
	var reset_btn := _map_tool("⌂", func(): map_view.reset_view())
	reset_btn.custom_minimum_size = Vector2(44, 34)
	reset_btn.tooltip_text = "Kartenausschnitt zurücksetzen (0)"
	map_tools.add_child(reset_btn)
	legend_button = _map_tool("Legende", _toggle_map_legend)
	legend_button.custom_minimum_size = Vector2(64, 34)
	legend_button.toggle_mode = true
	legend_button.add_theme_font_size_override("font_size", 10)
	legend_button.tooltip_text = "Kartenlegende ein-/ausblenden (L)"
	legend_button.add_theme_stylebox_override("pressed", _flat(Color(0.30, 0.22, 0.10, 0.98), Color(0.96, 0.78, 0.38), 2))
	map_tools.add_child(legend_button)
	side_toggle_btn = _map_tool("Hof", _toggle_side_panel)
	side_toggle_btn.custom_minimum_size = Vector2(44, 34)
	side_toggle_btn.toggle_mode = true
	side_toggle_btn.button_pressed = true
	side_toggle_btn.tooltip_text = "Hofpanel ein-/ausblenden (H)"
	side_toggle_btn.add_theme_stylebox_override("pressed", _flat(Color(0.30, 0.22, 0.10, 0.98), Color(0.96, 0.78, 0.38), 2))
	map_tools.add_child(side_toggle_btn)

	var mode_bar := PanelContainer.new()
	mode_bar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	mode_bar.offset_left = -592
	mode_bar.offset_top = -180
	mode_bar.offset_right = -12
	mode_bar.offset_bottom = -140
	mode_bar.add_theme_stylebox_override("panel", _flat(Color(0.05, 0.038, 0.024, 0.90), Color(0.58, 0.44, 0.22, 0.84), 1))
	hud.add_child(mode_bar)
	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 4)
	mode_bar.add_child(mode_row)
	var mode_index := 0
	for mode in MapViewScript.MAP_MODES:
		mode_index += 1
		var mb := _map_tool(_map_mode_title(str(mode)), Callable(self, "_set_map_mode").bind(str(mode)))
		mb.custom_minimum_size = Vector2(66, 30)
		mb.toggle_mode = true
		mb.add_theme_font_size_override("font_size", 10)
		mb.tooltip_text = "%d · %s — %s" % [mode_index, _map_mode_title(str(mode)), str(MapViewScript.MODE_HINTS.get(str(mode), ""))]
		mb.add_theme_stylebox_override("pressed", _flat(Color(0.30, 0.22, 0.10, 0.98), Color(0.96, 0.78, 0.38), 2))
		map_mode_buttons[str(mode)] = mb
		mode_row.add_child(mb)
	var chronicle_btn := _map_tool("Chronik", Callable(self, "_show_chronicle"))
	chronicle_btn.custom_minimum_size = Vector2(64, 30)
	chronicle_btn.add_theme_font_size_override("font_size", 10)
	mode_row.add_child(chronicle_btn)
	mode_row.add_child(_map_tool("Forschung", Callable(self, "_show_infrastructure")))

	minimap = WorldMiniMapScript.new()
	minimap.host = map_view
	minimap.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	minimap.offset_left = -212
	minimap.offset_top = -138
	minimap.offset_right = -12
	minimap.offset_bottom = -12
	map_wrap.add_child(minimap)
	_sync_map_mode_buttons()

	# Hofpanel
	side_panel = PanelContainer.new()
	side_panel.custom_minimum_size = Vector2(380, 0)
	side_panel.add_theme_stylebox_override("panel", _card_style(12))
	row.add_child(side_panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side_panel.add_child(scroll)
	var side_box := VBoxContainer.new()
	side_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side_box.add_theme_constant_override("separation", 7)
	scroll.add_child(side_box)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	side_box.add_child(head)
	crest_rect = TextureRect.new()
	crest_rect.custom_minimum_size = Vector2(54, 64)
	crest_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crest_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	head.add_child(crest_rect)
	portrait_rect = TextureRect.new()
	portrait_rect.custom_minimum_size = Vector2(88, 108)
	portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	portrait_rect.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	portrait_rect.tooltip_text = "Porträt antippen: Herrscher und Wappen gestalten"
	portrait_rect.gui_input.connect(_on_identity_gui_input)
	head.add_child(portrait_rect)
	crest_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	crest_rect.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	crest_rect.tooltip_text = "Wappen antippen: Herrscher und Wappen gestalten"
	crest_rect.gui_input.connect(_on_identity_gui_input)
	var head_text := VBoxContainer.new()
	head_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_text.add_theme_constant_override("separation", 2)
	head.add_child(head_text)
	title_label = _label("Dein Hof", 21, INK)
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_label.max_lines_visible = 3
	title_label.mouse_filter = Control.MOUSE_FILTER_PASS
	head_text.add_child(title_label)
	info_label = _label("", 14, INK_SOFT)
	info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head_text.add_child(info_label)
	var profile_hint := _label("Porträt oder Wappen antippen, um Herrscher, Werte und Haus zu gestalten.", 11, Color(0.43, 0.31, 0.18))
	profile_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side_box.add_child(profile_hint)

	family_label = _label("", 13, INK_SOFT)
	family_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side_box.add_child(family_label)
	side_box.add_child(_button("Stammbaum", _show_tree, "crown"))
	hint_label = _label("Tippe auf eine Provinz.", 12, Color(0.38, 0.30, 0.20))
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side_box.add_child(hint_label)

	_build_infrastructure_layer()
	var presenter = preload("res://scripts/ResearchPanel.gd").new()
	set_meta("research_panel",presenter)
	presenter.configure(self,infrastructure_body)
	road_buttons = VBoxContainer.new()
	road_buttons.add_theme_constant_override("separation", 6)
	infrastructure_body.add_child(road_buttons)
	sandbox_button = _button("Als Sandbox fortsetzen", func(): _dispatch({"id": "continue_sandbox"}), "crown")
	sandbox_button.visible = false
	infrastructure_body.add_child(sandbox_button)

	develop_btn = _button("Ausbauen  (50 Gold)", func(): _dispatch({"id": "develop"}), "gold")
	recruit_btn = _button("Truppen werben  (30 Gold)", func(): _dispatch({"id": "recruit"}), "sword")
	attack_btn = _button("Angreifen  (25 Gold)", func(): _dispatch({"id": "attack"}), "sword")
	side_box.add_child(develop_btn)
	side_box.add_child(recruit_btn)
	side_box.add_child(attack_btn)

	var divider := HSeparator.new()
	side_box.add_child(divider)
	side_box.add_child(_label("Familie & Intrigen", 17, INK))
	marry_btn = _button("Heiraten  (30 Gold)", func(): _open_picker("marry"), "ring")
	bed_btn = _button("Beilager halten", func(): _dispatch({"id": "bed"}), "heart")
	seduce_btn = _button("Verführen  (20 Gold)", func(): _open_picker("seduce"), "mask")
	murder_btn = _button("Ermorden  (60 Gold)", func(): _open_picker("murder"), "dagger")
	kidnap_btn = _button("Entführen  (45 Gold)", func(): _open_picker("kidnap"), "chain")
	ransom_btn = _button("Lösegeld fordern  (+80 Gold)", func(): _dispatch({"id": "ransom"}), "gold")
	force_btn = _button("Gefangene/n heiraten", func(): _dispatch({"id": "force_marry"}), "ring")
	side_box.add_child(marry_btn)
	side_box.add_child(bed_btn)
	side_box.add_child(seduce_btn)
	side_box.add_child(murder_btn)
	side_box.add_child(kidnap_btn)
	side_box.add_child(ransom_btn)
	side_box.add_child(force_btn)
	court_btn = _button("Hof halten  (40 Gold)", func(): _dispatch({"id": "court"}), "crown")
	side_box.add_child(court_btn)
	side_box.add_child(_button("Hof & Reliquien", _show_court, "crown"))
	side_box.add_child(_button("Glaube & Kirche", _show_faith, "crown"))
	side_box.add_child(_button("Herrschaft", _show_rule, "crown"))
	side_box.add_child(_button("Spiel speichern", func(): _dispatch({"id": "save"}), "scroll"))
	side_box.add_child(_button("Spielstand laden", func(): _dispatch({"id": "load"}), "scroll"))
	lan_game_menu_button = _button("WLAN-Lobby", _show_lan_menu, "")
	lan_game_menu_button.visible = false
	side_box.add_child(lan_game_menu_button)
	_build_rule_layer()
	_build_court_layer()
	_build_faith_layer()

	# Ereignis-Overlay
	event_layer = Control.new()
	event_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	event_layer.visible = false
	event_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(event_layer)
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.04, 0.06, 0.16)
	event_layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	event_layer.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(720, 0)
	var event_card_style := ModernInterfaceScript.surface(Color(0.04, 0.09, 0.13, 0.10), 20)
	event_card_style.set_border_width_all(1)
	event_card_style.border_color = Color(0.70, 0.84, 0.90, 0.24)
	event_card_style.shadow_color = Color(0, 0, 0, 0.28)
	event_card_style.shadow_size = 10
	event_card_style.shadow_offset = Vector2(0, 3)
	event_card_style.content_margin_bottom = 18
	card.add_theme_stylebox_override("panel", event_card_style)
	center.add_child(card)
	var card_box := VBoxContainer.new()
	card_box.add_theme_constant_override("separation", 8)
	card.add_child(card_box)
	var event_art_frame := Control.new()
	event_art_frame.custom_minimum_size = Vector2(400, 100)
	event_art_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	event_art_frame.clip_contents = true
	card_box.add_child(event_art_frame)
	event_art_fallback = EventArtFallbackScript.new()
	event_art_fallback.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	event_art_frame.add_child(event_art_fallback)
	event_art = TextureRect.new()
	event_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	event_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	event_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	event_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rounded_image := ShaderMaterial.new()
	rounded_image.shader = preload("res://shaders/event_portrait.gdshader")
	event_art.material = rounded_image
	event_art.resized.connect(func(): rounded_image.set_shader_parameter("rect_size", event_art.size))
	event_art_frame.add_child(event_art)
	event_title = _label("", 23, INK)
	event_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	event_title.add_theme_constant_override("outline_size", 7)
	event_title.add_theme_color_override("font_outline_color", Color(0.015, 0.035, 0.05, 0.95))
	card_box.add_child(event_title)
	event_text = _label("", 16, INK_SOFT)
	event_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	event_text.add_theme_constant_override("outline_size", 5)
	event_text.add_theme_color_override("font_outline_color", Color(0.015, 0.035, 0.05, 0.95))
	event_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_box.add_child(event_text)
	event_buttons = VBoxContainer.new()
	event_buttons.add_theme_constant_override("separation", 8)
	card_box.add_child(event_buttons)

	# Spielende
	over_layer = Control.new()
	over_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	over_layer.visible = false
	over_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(over_layer)
	var dim2 := ColorRect.new()
	dim2.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim2.color = Color(0.05, 0.02, 0.02, 0.86)
	over_layer.add_child(dim2)
	var center2 := CenterContainer.new()
	center2.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	over_layer.add_child(center2)
	var card2 := PanelContainer.new()
	card2.custom_minimum_size = Vector2(600, 0)
	card2.add_theme_stylebox_override("panel", _card_style(24))
	center2.add_child(card2)
	var box2 := VBoxContainer.new()
	box2.add_theme_constant_override("separation", 14)
	card2.add_child(box2)
	box2.add_child(_label("Das Haus ist erloschen", 27, Color(0.55, 0.18, 0.12)))
	var t := _label("Ohne Erben endet die Dynastie. Beginne ein neues Spiel.", 17, INK_SOFT)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box2.add_child(t)
	box2.add_child(_button("Neu beginnen", func(): get_tree().reload_current_scene(), "crown"))

	# Titelbild
	start_layer = Control.new()
	start_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	start_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(start_layer)
	var art := TextureRect.new()
	art.texture = TEX_TITLE
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	start_layer.add_child(art)
	var dim3 := ColorRect.new()
	dim3.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim3.color = Color(0.02, 0.015, 0.01, 0.10)
	dim3.mouse_filter = Control.MOUSE_FILTER_IGNORE
	start_layer.add_child(dim3)

	# Das Titelbild enthält die Wortmarke bereits. Die Menüleiste sitzt deshalb
	# ohne zweites Logo im dunklen Bereich unter dem Bogen.
	var title_panel := VBoxContainer.new()
	title_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	title_panel.offset_left = -470
	title_panel.offset_top = -238
	title_panel.offset_right = -40
	title_panel.offset_bottom = -20
	title_panel.alignment = BoxContainer.ALIGNMENT_END
	title_panel.add_theme_constant_override("separation", 6)
	start_layer.add_child(title_panel)
	var title_menu := VBoxContainer.new()
	title_menu.add_theme_constant_override("separation", 7)
	title_panel.add_child(title_menu)
	for entry in [["Neues Spiel", _show_newgame, "crown"], ["Spiel laden", _load_from_title, "scroll"], ["Optionen", _show_options, "scroll"], ["Beenden", _quit_game, ""]]:
		var button := _title_button(str(entry[0]), entry[1], str(entry[2]))
		button.custom_minimum_size = Vector2(0, 48)
		button.add_theme_font_size_override("font_size", 18)
		title_menu.add_child(button)
	title_status = _label("", 12, Color(0.90, 0.75, 0.48))
	title_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_menu.add_child(title_status)

	var version := _label("Banger Queens · 2000 v. Chr. – 2200 n. Chr.", 12, Color(0.72, 0.60, 0.42))
	version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	version.offset_left = 24
	version.offset_top = -32
	version.offset_right = 420
	version.offset_bottom = -10
	start_layer.add_child(version)
	var fullscreen_hint := _label("F11 · Vollbild", 12, Color(0.58, 0.50, 0.38))
	fullscreen_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	fullscreen_hint.offset_left = 430
	fullscreen_hint.offset_top = -32
	fullscreen_hint.offset_right = 720
	fullscreen_hint.offset_bottom = -10
	fullscreen_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	start_layer.add_child(fullscreen_hint)

	# Hausauswahl für ein neues Spiel
	newgame_layer = Control.new()
	newgame_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	newgame_layer.visible = false
	newgame_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(newgame_layer)
	var dim_new := ColorRect.new()
	dim_new.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim_new.color = Color(0.02, 0.015, 0.01, 0.78)
	newgame_layer.add_child(dim_new)
	var center_new := CenterContainer.new()
	center_new.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	newgame_layer.add_child(center_new)
	var card_new := PanelContainer.new()
	card_new.custom_minimum_size = Vector2(880, 0)
	card_new.add_theme_stylebox_override("panel", _card_style(22))
	center_new.add_child(card_new)
	var box_new := VBoxContainer.new()
	box_new.add_theme_constant_override("separation", 8)
	card_new.add_child(box_new)
	var head_new := HBoxContainer.new()
	head_new.add_theme_constant_override("separation", 12)
	box_new.add_child(head_new)
	head_new.add_child(_label("Wähle dein Haus", 30, INK))
	head_new.add_child(_spacer())
	head_new.add_child(_button("Zurück", _hide_newgame, ""))
	var sub_new := _label("2000 v. Chr. · %d Spielregionen · neun Königreiche · drei Reiche" % DataScript.provinces().size(), 14, INK_SOFT)
	sub_new.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box_new.add_child(sub_new)
	box_new.add_child(_button("Eigenes Haus gründen", _show_house_designer, "crown"))
	var field_actions := HBoxContainer.new()
	field_actions.add_theme_constant_override("separation", 8)
	box_new.add_child(field_actions)
	_start_field_button = _button("Feldkampagne starten", _show_historical_field_start)
	_start_field_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field_actions.add_child(_start_field_button)
	_resume_field_button = _button("Feldkampagne fortsetzen", _resume_historical_field)
	_resume_field_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field_actions.add_child(_resume_field_button)
	historical_field_status = _label("", 14, INK_SOFT)
	historical_field_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	historical_field_status.hide()
	box_new.add_child(historical_field_status)
	newgame_layer.visibility_changed.connect(_sync_title_actions)
	var scroll3 := ScrollContainer.new()
	scroll3.custom_minimum_size = Vector2(0, 356)
	scroll3.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box_new.add_child(scroll3)
	start_box = VBoxContainer.new()
	start_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	start_box.add_theme_constant_override("separation", 6)
	scroll3.add_child(start_box)

	# Erstellung
	create_layer = Control.new()
	create_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	create_layer.visible = false
	create_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(create_layer)
	var dim4 := ColorRect.new()
	dim4.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim4.color = Color(0.04, 0.03, 0.02, 0.78)
	create_layer.add_child(dim4)
	var center4 := CenterContainer.new()
	center4.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	create_layer.add_child(center4)
	var card4 := PanelContainer.new()
	card4.custom_minimum_size = Vector2(880, 0)
	card4.add_theme_stylebox_override("panel", _card_style(22))
	center4.add_child(card4)
	var box4 := VBoxContainer.new()
	box4.add_theme_constant_override("separation", 8)
	card4.add_child(box4)
	box4.add_child(_label("Gründe dein Haus", 30, INK))
	box4.add_child(_label("2000 v. Chr. — du bestimmst Namen, Land und Gaben.", 14, INK_SOFT))

	var form := GridContainer.new()
	form.columns = 2
	form.add_theme_constant_override("h_separation", 14)
	form.add_theme_constant_override("v_separation", 6)
	box4.add_child(form)
	form.add_child(_label("Herrscher", 15, INK))
	edit_ruler = _field("Ari", "Name des Herrschers")
	form.add_child(edit_ruler)
	form.add_child(_label("Haus", 15, INK))
	edit_house = _field("Haus Neu", "Name deiner Dynastie")
	form.add_child(edit_house)
	form.add_child(_label("Grafschaft", 15, INK))
	edit_land = _field("", "Name deiner Grafschaft (optional)")
	form.add_child(edit_land)
	form.add_child(_label("Geschlecht", 15, INK))
	create_sex = OptionButton.new()
	create_sex.add_item("Mann")
	create_sex.add_item("Frau")
	create_sex.add_theme_stylebox_override("normal", _field_style())
	create_sex.add_theme_color_override("font_color", INK)
	form.add_child(create_sex)
	form.add_child(_label("Heimat", 15, INK))
	create_home = OptionButton.new()
	var provs: Array = DataScript.provinces()
	var houses: Array = DataScript.houses()
	for i in provs.size():
		var p: Dictionary = provs[i]
		create_home.add_item("%s · %s" % [p["name"], str(p["duchy_name"]).replace("Herzogtum ", "")])
		create_home.set_item_metadata(i, p["id"])
	create_home.add_theme_stylebox_override("normal", _field_style())
	create_home.add_theme_color_override("font_color", INK)
	form.add_child(create_home)

	var stats := VBoxContainer.new()
	stats.add_theme_constant_override("separation", 4)
	box4.add_child(stats)
	stats.add_child(_label("Gaben (20 Punkte frei)", 15, INK))
	for key in ["martial", "diplomacy", "stewardship", "intrigue"]:
		var row2 := HBoxContainer.new()
		row2.add_theme_constant_override("separation", 8)
		var name_label := _label(_stat_name(key), 14, INK)
		name_label.custom_minimum_size = Vector2(150, 0)
		row2.add_child(name_label)
		var minus := _button("−", func(): _adjust(key, -1), "")
		minus.custom_minimum_size = Vector2(42, 38)
		row2.add_child(minus)
		var value_label := _label(str(stat_values[key]), 17, INK)
		value_label.custom_minimum_size = Vector2(34, 0)
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row2.add_child(value_label)
		stat_labels[key] = value_label
		var plus := _button("+", func(): _adjust(key, 1), "")
		plus.custom_minimum_size = Vector2(42, 38)
		row2.add_child(plus)
		stats.add_child(row2)
	points_label = _label("Punkte übrig: 20", 14, INK_SOFT)
	stats.add_child(points_label)

	var create_actions := HBoxContainer.new()
	create_actions.add_theme_constant_override("separation", 10)
	create_actions.add_child(_button("Herrschaft beginnen", _create_begin, "crown"))
	create_actions.add_child(_button("Zurück", _hide_create, ""))
	box4.add_child(create_actions)

	# Stammbaum
	tree_layer = Control.new()
	tree_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tree_layer.visible = false
	tree_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(tree_layer)
	var dim6 := ColorRect.new()
	dim6.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim6.color = Color(0, 0, 0, 0.72)
	tree_layer.add_child(dim6)
	var center6 := CenterContainer.new()
	center6.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tree_layer.add_child(center6)
	var card6 := PanelContainer.new()
	card6.custom_minimum_size = Vector2(1140, 0)
	card6.add_theme_stylebox_override("panel", _card_style(20))
	center6.add_child(card6)
	var box6 := VBoxContainer.new()
	box6.add_theme_constant_override("separation", 6)
	card6.add_child(box6)
	var head6 := HBoxContainer.new()
	head6.add_theme_constant_override("separation", 12)
	box6.add_child(head6)
	tree_title = _label("Stammbaum", 23, INK)
	head6.add_child(tree_title)
	head6.add_child(_spacer())
	head6.add_child(_button("Schließen", _hide_tree, ""))
	var content6 := HBoxContainer.new()
	content6.add_theme_constant_override("separation", 10)
	box6.add_child(content6)
	var tree_scroll := ScrollContainer.new()
	tree_scroll.custom_minimum_size = Vector2(730, 470)
	tree_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content6.add_child(tree_scroll)
	tree_view = FamilyTreeScript.new()
	tree_view.custom_minimum_size = Vector2(720, 470)
	tree_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tree_scroll.add_child(tree_view)
	var list_scroll := ScrollContainer.new()
	list_scroll.custom_minimum_size = Vector2(330, 470)
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content6.add_child(list_scroll)
	tree_list = VBoxContainer.new()
	tree_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tree_list.add_theme_constant_override("separation", 5)
	list_scroll.add_child(tree_list)

	# Zielauswahl für Intrigen
	pick_layer = Control.new()
	pick_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pick_layer.visible = false
	pick_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(pick_layer)
	var dim5 := ColorRect.new()
	dim5.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim5.color = Color(0, 0, 0, 0.7)
	pick_layer.add_child(dim5)
	var center5 := CenterContainer.new()
	center5.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pick_layer.add_child(center5)
	var card5 := PanelContainer.new()
	card5.custom_minimum_size = Vector2(780, 0)
	card5.add_theme_stylebox_override("panel", _card_style(22))
	center5.add_child(card5)
	var box5 := VBoxContainer.new()
	box5.add_theme_constant_override("separation", 8)
	card5.add_child(box5)
	pick_title = _label("", 24, INK)
	box5.add_child(pick_title)
	var pick_scroll := ScrollContainer.new()
	pick_scroll.custom_minimum_size = Vector2(0, 420)
	pick_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box5.add_child(pick_scroll)
	pick_box = VBoxContainer.new()
	pick_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pick_box.add_theme_constant_override("separation", 6)
	pick_scroll.add_child(pick_box)
	box5.add_child(_button("Abbrechen", _hide_picker, ""))

	_build_customizer()
	_build_banner_generator()
	_build_options_layer()
	_build_quit_layer()

func _build_banner_generator() -> void:
	banner_generator = BannerGeneratorScript.new()
	add_child(banner_generator)
	banner_generator.applied.connect(_on_banner_applied)
	banner_generator.closed.connect(_on_banner_closed)

# --- Herrscher-Werkstatt -------------------------------------------------

func _show_province() -> void:
	# Alte Einstiege verwenden dieselbe rechte Ansicht und bewahren ihren Bereich.
	if game == null or selected.is_empty() or game.province(selected).is_empty():
		return
	var section: String = get_meta("modern_interface").province_inspector.current_section if has_meta("modern_interface") else ""
	_open_province_management(section)

func _option_row(text: String, control: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var l := _label(text, 14, INK)
	l.custom_minimum_size = Vector2(190, 0)
	row.add_child(l)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(control)
	return row

func _check_option(text: String) -> CheckButton:
	var c := CheckButton.new()
	c.text = text
	c.add_theme_font_size_override("font_size", 14)
	c.add_theme_color_override("font_color", INK)
	c.add_theme_color_override("font_hover_color", INK)
	return c

func _drop_option(items: Array) -> OptionButton:
	var o := OptionButton.new()
	for item in items:
		o.add_item(str(item))
	o.add_theme_stylebox_override("normal", _field_style())
	o.add_theme_stylebox_override("hover", _field_style())
	o.add_theme_stylebox_override("pressed", _field_style())
	o.add_theme_color_override("font_color", INK)
	o.add_theme_font_size_override("font_size", 14)
	return o

func _build_options_layer() -> void:
	options_layer = Control.new()
	options_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	options_layer.visible = false
	options_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(options_layer)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	options_layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	options_layer.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(860, 0)
	card.add_theme_stylebox_override("panel", _card_style(18))
	center.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	box.add_child(head)
	var title := _label("Optionen", 25, INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(_button("Schließen", _hide_options, ""))
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	box.add_child(tabs)
	for entry in [["bild", "Bild"], ["ton", "Ton"], ["spiel", "Spiel"]]:
		var key: String = str(entry[0])
		var tab := _button(str(entry[1]), Callable(self, "_select_options_tab").bind(key), "")
		tab.toggle_mode = true
		tab.custom_minimum_size = Vector2(110, 34)
		tab.add_theme_font_size_override("font_size", 14)
		options_tab_buttons[key] = tab
		tabs.add_child(tab)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(820, 300)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var pages := VBoxContainer.new()
	pages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pages.add_theme_constant_override("separation", 4)
	scroll.add_child(pages)
	for key in ["bild", "ton", "spiel"]:
		var page := VBoxContainer.new()
		page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		page.add_theme_constant_override("separation", 6)
		page.visible = str(key) == "bild"
		options_sections[str(key)] = page
		pages.add_child(page)

	var bild: VBoxContainer = options_sections["bild"]
	opt_window_mode = _drop_option(["Fenster", "Vollbild"])
	bild.add_child(_option_row("Fenstermodus", opt_window_mode))
	opt_resolution = _drop_option(["1280 × 720", "1600 × 900", "1920 × 1080"])
	bild.add_child(_option_row("Fensterauflösung", opt_resolution))
	opt_vsync = _drop_option(["Aus", "An", "Adaptiv"])
	bild.add_child(_option_row("VSync", opt_vsync))
	var scale_row := HBoxContainer.new()
	scale_row.add_theme_constant_override("separation", 10)
	var scale_label := _label("Oberflächengröße", 14, INK)
	scale_label.custom_minimum_size = Vector2(190, 0)
	scale_row.add_child(scale_label)
	opt_ui_scale = HSlider.new()
	opt_ui_scale.min_value = 80
	opt_ui_scale.max_value = 120
	opt_ui_scale.step = 5
	opt_ui_scale.custom_minimum_size = Vector2(320, 24)
	opt_ui_scale.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scale_row.add_child(opt_ui_scale)
	opt_ui_scale_label = _label("100 %", 12, INK_SOFT)
	opt_ui_scale_label.custom_minimum_size = Vector2(50, 0)
	scale_row.add_child(opt_ui_scale_label)
	bild.add_child(scale_row)
	var bild_hint := _label("Auflösung und Vollbild gelten sofort; die Oberfläche bleibt bei 1280 × 720 lesbar.", 11, INK_SOFT)
	bild_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bild.add_child(bild_hint)
	opt_theme = _drop_option(ModernInterfaceScript.THEME_NAMES)
	opt_theme.select(int(settings["ui_theme"]))
	opt_theme.item_selected.connect(func(index: int):
		if has_meta("modern_interface"):
			get_meta("modern_interface").set_appearance(index)
			_save_settings()
	)
	bild.add_child(_option_row("Lesbarkeitsthema", opt_theme))
	var opt_colorblind := _drop_option(ModernInterfaceScript.COLORBLIND_MODES)
	opt_colorblind.select(int(settings["colorblind_mode"]))
	opt_colorblind.item_selected.connect(func(index: int):
		ModernInterfaceScript.set_colorblind_mode(index)
		settings["colorblind_mode"] = index
		if is_instance_valid(historical_field_start) and historical_field_start.has_method("_refresh"):
			historical_field_start._refresh()
			if historical_field_start.map != null:
				historical_field_start.map.queue_redraw()
		_save_settings()
	)
	bild.add_child(_option_row("Farbenblind-Modus", opt_colorblind))
	opt_text_scale = _drop_option(["100 %", "125 %", "150 %", "200 %"])
	var text_sizes := [1.0, 1.25, 1.5, 2.0]
	opt_text_scale.select(maxi(0, text_sizes.find(float(settings["text_scale"]))))
	opt_text_scale.item_selected.connect(func(index: int):
		if has_meta("modern_interface"):
			get_meta("modern_interface").set_text_scale(float(text_sizes[index]))
			_save_settings()
	)
	bild.add_child(_option_row("Textgröße", opt_text_scale))
	var motion := _check_option("Kartenanimationen aktiv")
	motion.set_pressed_no_signal(bool(settings["map_motion"]))
	motion.toggled.connect(func(enabled: bool):
		settings["map_motion"] = enabled
		if map_view != null:
			map_view.set_map_motion_enabled(enabled)
		if not enabled and has_meta("modern_interface"):
			get_meta("modern_interface").map_miniature.stop_motion()
		_save_settings()
	)
	bild.add_child(_option_row("Kartenanimationen", motion))

	var ton: VBoxContainer = options_sections["ton"]
	opt_muted = _check_option("Ton aktiv")
	ton.add_child(_option_row("Gesamter Ton", opt_muted))
	var music_row := HBoxContainer.new()
	music_row.add_theme_constant_override("separation", 10)
	var music_label := _label("Musik", 14, INK)
	music_label.custom_minimum_size = Vector2(190, 0)
	music_row.add_child(music_label)
	opt_music = HSlider.new()
	opt_music.min_value = 0
	opt_music.max_value = 100
	opt_music.step = 1
	opt_music.custom_minimum_size = Vector2(320, 24)
	opt_music.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	music_row.add_child(opt_music)
	opt_music_label = _label("55 %", 12, INK_SOFT)
	opt_music_label.custom_minimum_size = Vector2(50, 0)
	music_row.add_child(opt_music_label)
	ton.add_child(music_row)
	var sfx_row := HBoxContainer.new()
	sfx_row.add_theme_constant_override("separation", 10)
	var sfx_label := _label("Effekte", 14, INK)
	sfx_label.custom_minimum_size = Vector2(190, 0)
	sfx_row.add_child(sfx_label)
	opt_sfx = HSlider.new()
	opt_sfx.min_value = 0
	opt_sfx.max_value = 100
	opt_sfx.step = 1
	opt_sfx.custom_minimum_size = Vector2(320, 24)
	opt_sfx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sfx_row.add_child(opt_sfx)
	opt_sfx_label = _label("75 %", 12, INK_SOFT)
	opt_sfx_label.custom_minimum_size = Vector2(50, 0)
	sfx_row.add_child(opt_sfx_label)
	ton.add_child(sfx_row)
	var ton_hint := _label("Musik und Effekte laufen auf getrennten Bussen; „Ton aus“ schaltet beide stumm.", 11, INK_SOFT)
	ton_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ton.add_child(ton_hint)

	var spiel: VBoxContainer = options_sections["spiel"]
	opt_autosave = _check_option("Automatisch jährlich speichern")
	spiel.add_child(_option_row("Speichern", opt_autosave))
	opt_pause_events = _check_option("Zeit bei Ereignissen anhalten")
	spiel.add_child(_option_row("Ereignisse", opt_pause_events))
	opt_start_speed = _drop_option(["Pause", "x1", "x2", "x3"])
	spiel.add_child(_option_row("Starttempo neuer Partien", opt_start_speed))
	var spiel_hint := _label("Speichern legt den Spielstand unter user://spielstand.json ab. Beim Schließen des Fensters wird eine laufende Partie zusätzlich automatisch gesichert.", 11, INK_SOFT)
	spiel_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	spiel.add_child(spiel_hint)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 6)
	box.add_child(footer)
	opt_save_btn = _button("Spiel speichern", _options_save, "scroll")
	opt_save_btn.custom_minimum_size = Vector2(150, 40)
	opt_save_btn.add_theme_font_size_override("font_size", 13)
	footer.add_child(opt_save_btn)
	opt_save_quit_btn = _button("Speichern & Beenden", _save_then_quit, "")
	opt_save_quit_btn.custom_minimum_size = Vector2(160, 40)
	opt_save_quit_btn.add_theme_font_size_override("font_size", 13)
	footer.add_child(opt_save_quit_btn)
	var quit_btn := _button("Beenden", _request_quit, "")
	quit_btn.custom_minimum_size = Vector2(110, 40)
	quit_btn.add_theme_font_size_override("font_size", 13)
	footer.add_child(quit_btn)
	var close_btn := _button("Zurück", _hide_options, "")
	close_btn.custom_minimum_size = Vector2(100, 40)
	close_btn.add_theme_font_size_override("font_size", 13)
	footer.add_child(close_btn)
	options_status = _label("", 11, INK_SOFT)
	options_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(options_status)

	opt_window_mode.item_selected.connect(_options_window_mode)
	opt_resolution.item_selected.connect(_options_resolution)
	opt_vsync.item_selected.connect(_options_vsync)
	opt_ui_scale.value_changed.connect(_options_ui_scale)
	opt_music.value_changed.connect(_options_music)
	opt_sfx.value_changed.connect(_options_sfx)
	opt_muted.toggled.connect(_options_muted)
	opt_autosave.toggled.connect(_options_autosave)
	opt_pause_events.toggled.connect(_options_pause_events)
	opt_start_speed.item_selected.connect(_options_start_speed)
	_select_options_tab("bild")

func _select_options_tab(key: String) -> void:
	for tab_key in options_sections.keys():
		var page: VBoxContainer = options_sections[tab_key]
		page.visible = str(tab_key) == key
		var b: Button = options_tab_buttons.get(tab_key)
		if b != null:
			b.button_pressed = str(tab_key) == key

func _refresh_options() -> void:
	if options_layer == null:
		return
	opt_window_mode.select(clampi(int(settings["window_mode"]), 0, 1))
	opt_resolution.select(clampi(int(settings["resolution"]), 0, RESOLUTIONS.size() - 1))
	opt_vsync.select(clampi(int(settings["vsync"]), 0, 2))
	opt_ui_scale.set_value_no_signal(float(settings["ui_scale"]) * 100.0)
	opt_ui_scale_label.text = "%d %%" % int(round(float(settings["ui_scale"]) * 100.0))
	opt_music.set_value_no_signal(float(settings["music"]))
	opt_music_label.text = "%d %%" % int(settings["music"])
	opt_sfx.set_value_no_signal(float(settings["sfx"]))
	opt_sfx_label.text = "%d %%" % int(settings["sfx"])
	opt_muted.set_pressed_no_signal(not bool(settings["muted"]))
	opt_autosave.set_pressed_no_signal(bool(settings["autosave"]))
	opt_pause_events.set_pressed_no_signal(bool(settings["pause_events"]))
	opt_start_speed.select(clampi(int(settings["start_speed"]), 0, 3))
	opt_save_btn.disabled = game == null
	opt_save_quit_btn.disabled = game == null
	options_status.text = ""

func _show_options() -> void:
	if options_layer == null:
		return
	_refresh_options()
	options_layer.visible = true
	options_layer.move_to_front()
	kernel.push_modal("optionen")
	_play_open()

func _hide_options() -> void:
	kernel.pop_modal("optionen")
	if options_layer != null:
		options_layer.visible = false

func _options_window_mode(index: int) -> void:
	settings["window_mode"] = clampi(index, 0, 1)
	_apply_display_settings(true)
	_save_settings()
	_refresh_options()

func _options_resolution(index: int) -> void:
	settings["resolution"] = clampi(index, 0, RESOLUTIONS.size() - 1)
	_apply_display_settings(true)
	_save_settings()

func _options_vsync(index: int) -> void:
	settings["vsync"] = clampi(index, 0, 2)
	_apply_display_settings(true)
	_save_settings()

func _options_ui_scale(value: float) -> void:
	settings["ui_scale"] = clampf(value / 100.0, 0.8, 1.2)
	if DisplayServer.get_name() != "headless":
		get_window().content_scale_factor = float(settings["ui_scale"])
	opt_ui_scale_label.text = "%d %%" % int(round(value))
	_save_settings()

func _options_music(value: float) -> void:
	settings["music"] = clampi(int(round(value)), 0, 100)
	_apply_audio_settings()
	_save_settings()

func _options_sfx(value: float) -> void:
	settings["sfx"] = clampi(int(round(value)), 0, 100)
	_apply_audio_settings()
	_save_settings()

func _options_muted(on: bool) -> void:
	settings["muted"] = not on
	_apply_audio_settings()
	_save_settings()

func _options_autosave(on: bool) -> void:
	settings["autosave"] = on
	_save_settings()

func _options_pause_events(on: bool) -> void:
	settings["pause_events"] = on
	_save_settings()

func _options_start_speed(index: int) -> void:
	settings["start_speed"] = clampi(index, 0, 3)
	_save_settings()

func _options_save() -> void:
	var results: Dictionary = _save()
	if options_status != null:
		options_status.text = str(results.get("message", ""))

func _build_quit_layer() -> void:
	quit_layer = Control.new()
	quit_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	quit_layer.visible = false
	quit_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(quit_layer)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.02, 0.82)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	quit_layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	quit_layer.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(640, 0)
	card.add_theme_stylebox_override("panel", _card_style(22))
	center.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	card.add_child(box)
	box.add_child(_label("Spiel beenden?", 24, INK))
	var text := _label("Eine laufende Partie kann gespeichert werden. Beim Schließen des Fensters speichert das Spiel automatisch.", 13, INK_SOFT)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(text)
	box.add_child(_button("Speichern & Beenden", _save_then_quit, "scroll"))
	box.add_child(_button("Ohne Speichern beenden", _finish_quit, ""))
	box.add_child(_button("Abbrechen", _hide_quit, ""))
	quit_status = _label("", 11, Color(0.55, 0.18, 0.12))
	quit_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(quit_status)

func _request_quit() -> void:
	if game == null:
		_finish_quit()
		return
	if quit_layer == null:
		_build_quit_layer()
	if quit_status != null:
		quit_status.text = ""
	quit_layer.visible = true
	quit_layer.move_to_front()
	kernel.push_modal("quit_confirm")
	_play_open()

func _hide_quit() -> void:
	kernel.pop_modal("quit_confirm")
	if quit_layer != null:
		quit_layer.visible = false

func _save_then_quit() -> void:
	if game == null:
		_finish_quit()
		return
	var result: Dictionary = _save()
	if bool(result.get("ok", false)):
		_finish_quit()
	elif quit_status != null:
		quit_status.text = str(result.get("message", "Speichern fehlgeschlagen."))

func _finish_quit() -> void:
	_save_settings()
	_stop_audio()
	get_tree().quit()

func _build_customizer() -> void:
	custom_layer = Control.new()
	custom_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	custom_layer.visible = false
	custom_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(custom_layer)
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.02, 0.02, 0.84)
	custom_layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	custom_layer.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(960, 0)
	card.add_theme_stylebox_override("panel", _card_style(18))
	center.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	card.add_child(box)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	box.add_child(head)
	head.add_child(_label("Herrscher gestalten", 26, INK))
	head.add_child(_spacer())
	head.add_child(_button("Schließen", _custom_cancel, ""))
	var sub := _label("Porträt, Wappen, Hausfarbe und Charakter deines Herrschers.", 13, INK_SOFT)
	box.add_child(sub)

	var content := HBoxContainer.new()
	content.add_theme_constant_override("separation", 18)
	box.add_child(content)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(330, 0)
	left.add_theme_constant_override("separation", 4)
	content.add_child(left)

	var preview_row := HBoxContainer.new()
	preview_row.add_theme_constant_override("separation", 10)
	left.add_child(preview_row)
	var portrait_frame := PanelContainer.new()
	portrait_frame.custom_minimum_size = Vector2(116, 142)
	portrait_frame.add_theme_stylebox_override("panel", _flat(Color(0.16, 0.11, 0.07, 0.92), Color(0.76, 0.58, 0.28), 2))
	preview_row.add_child(portrait_frame)
	custom_portrait_preview = TextureRect.new()
	custom_portrait_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	custom_portrait_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait_frame.add_child(custom_portrait_preview)
	var badge := VBoxContainer.new()
	badge.add_theme_constant_override("separation", 3)
	preview_row.add_child(badge)
	var crest_frame := PanelContainer.new()
	crest_frame.custom_minimum_size = Vector2(74, 88)
	crest_frame.add_theme_stylebox_override("panel", _flat(Color(0.16, 0.11, 0.07, 0.92), Color(0.76, 0.58, 0.28), 2))
	badge.add_child(crest_frame)
	custom_crest_preview = TextureRect.new()
	custom_crest_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	custom_crest_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest_frame.add_child(custom_crest_preview)
	badge.add_child(_label("Hausfarbe", 10, INK_SOFT))
	custom_color_swatch = ColorRect.new()
	custom_color_swatch.custom_minimum_size = Vector2(74, 18)
	badge.add_child(custom_color_swatch)

	left.add_child(_label("Porträt wählen", 13, INK))
	var portrait_scroll := ScrollContainer.new()
	portrait_scroll.custom_minimum_size = Vector2(0, 176)
	portrait_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(portrait_scroll)
	var portrait_grid := GridContainer.new()
	portrait_grid.columns = 6
	portrait_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	portrait_grid.add_theme_constant_override("h_separation", 3)
	portrait_grid.add_theme_constant_override("v_separation", 3)
	portrait_scroll.add_child(portrait_grid)
	custom_portrait_group = ButtonGroup.new()
	for i in PORTRAITS.size():
		var pb := Button.new()
		pb.toggle_mode = true
		pb.button_group = custom_portrait_group
		pb.custom_minimum_size = Vector2(48, 54)
		pb.icon = PORTRAITS[i]
		pb.add_theme_constant_override("icon_max_width", 42)
		pb.add_theme_stylebox_override("normal", _flat(Color(0.90, 0.83, 0.68), Color(0.45, 0.32, 0.17), 1))
		pb.add_theme_stylebox_override("hover", _flat(Color(0.98, 0.91, 0.75), Color(0.72, 0.52, 0.23), 2))
		pb.add_theme_stylebox_override("pressed", _flat(Color(0.82, 0.72, 0.52), Color(0.88, 0.68, 0.32), 2))
		pb.tooltip_text = "Porträt %d" % (i + 1)
		pb.pressed.connect(_custom_set_portrait.bind(i))
		portrait_grid.add_child(pb)
		custom_portrait_buttons.append(pb)

	left.add_child(_label("Wappen wählen", 13, INK))
	var crest_grid := GridContainer.new()
	crest_grid.columns = 5
	crest_grid.add_theme_constant_override("h_separation", 3)
	crest_grid.add_theme_constant_override("v_separation", 3)
	left.add_child(crest_grid)
	custom_crest_group = ButtonGroup.new()
	for i in CRESTS.size():
		var cb := Button.new()
		cb.toggle_mode = true
		cb.button_group = custom_crest_group
		cb.custom_minimum_size = Vector2(58, 48)
		cb.icon = CRESTS[i]
		cb.add_theme_constant_override("icon_max_width", 34)
		cb.add_theme_stylebox_override("normal", _flat(Color(0.90, 0.83, 0.68), Color(0.45, 0.32, 0.17), 1))
		cb.add_theme_stylebox_override("hover", _flat(Color(0.98, 0.91, 0.75), Color(0.72, 0.52, 0.23), 2))
		cb.add_theme_stylebox_override("pressed", _flat(Color(0.82, 0.72, 0.52), Color(0.88, 0.68, 0.32), 2))
		cb.tooltip_text = "Wappen %d" % (i + 1)
		cb.pressed.connect(_custom_set_crest.bind(i))
		crest_grid.add_child(cb)
		custom_crest_buttons.append(cb)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 5)
	content.add_child(right)
	var form := GridContainer.new()
	form.columns = 2
	form.add_theme_constant_override("h_separation", 12)
	form.add_theme_constant_override("v_separation", 5)
	right.add_child(form)
	form.add_child(_label("Name", 13, INK))
	custom_name = _field("", "Name des Herrschers")
	custom_name.custom_minimum_size = Vector2(300, 0)
	form.add_child(custom_name)
	form.add_child(_label("Haus", 13, INK))
	custom_house = _field("", "Name des Hauses")
	custom_house.custom_minimum_size = Vector2(300, 0)
	form.add_child(custom_house)
	form.add_child(_label("Geschlecht", 13, INK))
	custom_gender = OptionButton.new()
	custom_gender.add_item("Mann")
	custom_gender.add_item("Frau")
	custom_gender.add_theme_stylebox_override("normal", _field_style())
	custom_gender.add_theme_color_override("font_color", INK)
	form.add_child(custom_gender)
	form.add_child(_label("Alter", 13, INK))
	custom_age = SpinBox.new()
	custom_age.min_value = 16
	custom_age.max_value = 90
	custom_age.get_line_edit().add_theme_stylebox_override("normal", _field_style())
	custom_age.get_line_edit().add_theme_color_override("font_color", INK)
	form.add_child(custom_age)

	right.add_child(_label("Hausfarbe", 13, INK))
	var palette := HBoxContainer.new()
	palette.add_theme_constant_override("separation", 4)
	right.add_child(palette)
	for col in [
		Color(0.68, 0.30, 0.20), Color(0.22, 0.38, 0.62), Color(0.24, 0.50, 0.30),
		Color(0.76, 0.56, 0.20), Color(0.18, 0.50, 0.52), Color(0.46, 0.28, 0.58),
		Color(0.72, 0.60, 0.20), Color(0.34, 0.40, 0.48), Color(0.48, 0.54, 0.28),
		Color(0.58, 0.22, 0.28),
	]:
		var color_btn := Button.new()
		color_btn.custom_minimum_size = Vector2(30, 30)
		color_btn.tooltip_text = "Hausfarbe wählen"
		color_btn.add_theme_stylebox_override("normal", _flat(col, Color(0.20, 0.14, 0.08), 1, true))
		color_btn.add_theme_stylebox_override("hover", _flat(col.lightened(0.18), Color(0.90, 0.70, 0.34), 2, true))
		color_btn.add_theme_stylebox_override("pressed", _flat(col.darkened(0.18), Color(1.0, 0.82, 0.42), 2, true))
		color_btn.add_theme_stylebox_override("focus", ModernInterfaceScript.focus_surface(0))
		color_btn.pressed.connect(_custom_set_color.bind(col))
		palette.add_child(color_btn)

	right.add_child(_label("Charakterwerte", 15, INK))
	for key in ["martial", "diplomacy", "stewardship", "intrigue"]:
		var stat_row := HBoxContainer.new()
		stat_row.add_theme_constant_override("separation", 7)
		var stat_label := _label(_stat_name(key), 13, INK_SOFT)
		stat_label.custom_minimum_size = Vector2(145, 0)
		stat_row.add_child(stat_label)
		var minus := _button("−", Callable(self, "_custom_adjust").bind(key, -1), "")
		minus.custom_minimum_size = Vector2(36, 32)
		stat_row.add_child(minus)
		var value_label := _label("", 15, INK)
		value_label.custom_minimum_size = Vector2(34, 0)
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stat_row.add_child(value_label)
		custom_stat_labels[key] = value_label
		var plus := _button("+", Callable(self, "_custom_adjust").bind(key, 1), "")
		plus.custom_minimum_size = Vector2(36, 32)
		stat_row.add_child(plus)
		right.add_child(stat_row)

	custom_status = _label("Werte 3–20. Übernehmen speichert alle Änderungen im Spielstand.", 11, Color(0.44, 0.34, 0.22))
	custom_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(custom_status)

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	footer.add_theme_constant_override("separation", 8)
	box.add_child(footer)
	footer.add_child(_button("Banner-Generator", _open_banner_generator, "crown"))
	footer.add_child(_button("Abbrechen", _custom_cancel, ""))
	footer.add_child(_button("Übernehmen", _custom_apply, "crown"))

	custom_name.text_changed.connect(_custom_name_changed)
	custom_house.text_changed.connect(_custom_house_changed)
	custom_gender.item_selected.connect(_custom_gender_changed)
	custom_age.value_changed.connect(_custom_age_changed)

func _on_identity_gui_input(event: InputEvent) -> void:
	if game == null or game.game_over or custom_layer == null or custom_layer.visible:
		return
	var clicked := false
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		clicked = mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
	elif event is InputEventScreenTouch:
		clicked = (event as InputEventScreenTouch).pressed
	if clicked:
		_open_customizer()

func _open_customizer() -> void:
	if _lan_editor_blocked():
		return
	if game == null or game.game_over:
		return
	kernel.push_modal("customizer")
	custom_snapshot = game.house().duplicate(true)
	custom_prev_speed = int(game.speed)
	game.speed = 0
	var h: Dictionary = game.house()
	var r: Dictionary = h["ruler"]
	custom_name.text = str(r["name"])
	custom_house.text = str(h["name"])
	custom_gender.select(1 if str(r["gender"]) == "f" else 0)
	custom_age.set_value_no_signal(int(r["age"]))
	custom_layer.visible = true
	_refresh_customizer()
	refresh()

func _refresh_customizer() -> void:
	if game == null or custom_portrait_preview == null:
		return
	var h: Dictionary = game.house()
	var r: Dictionary = h["ruler"]
	var pcount: int = custom_portrait_buttons.size()
	var ccount: int = custom_crest_buttons.size()
	var pidx: int = posmod(int(r.get("portrait", 0)), maxi(1, pcount))
	var cidx: int = posmod(int(h.get("crest", game.player)), maxi(1, ccount))
	if not PORTRAITS.is_empty():
		custom_portrait_preview.texture = PORTRAITS[pidx % PORTRAITS.size()]
	var custom_tex := _house_crest_texture(h)
	if custom_tex != null:
		custom_crest_preview.texture = custom_tex
	elif not CRESTS.is_empty():
		custom_crest_preview.texture = CRESTS[cidx % CRESTS.size()]
	custom_color_swatch.color = h.get("color", Color(0.68, 0.30, 0.20))
	for i in pcount:
		custom_portrait_buttons[i].button_pressed = (i == pidx)
	for i in ccount:
		custom_crest_buttons[i].button_pressed = (i == cidx and custom_tex == null)
	for key in custom_stat_labels.keys():
		custom_stat_labels[key].text = str(int(r.get(key, 8)))
	custom_status.text = "%s · %s · %d Jahre · Wappen %d" % [r.get("name", ""), "Frau" if str(r.get("gender", "m")) == "f" else "Mann", int(r.get("age", 25)), cidx + 1]

func _custom_name_changed(value: String) -> void:
	if game == null or value.strip_edges() == "":
		return
	game.house()["ruler"]["name"] = value.strip_edges()
	_refresh_customizer()
	refresh()

func _custom_house_changed(value: String) -> void:
	if game == null or value.strip_edges() == "":
		return
	game.house()["name"] = value.strip_edges()
	refresh()

func _custom_gender_changed(index: int) -> void:
	if game == null:
		return
	game.house()["ruler"]["gender"] = "f" if index == 1 else "m"
	_refresh_customizer()
	refresh()

func _custom_age_changed(value: float) -> void:
	if game == null:
		return
	game.house()["ruler"]["age"] = clampi(int(value), 16, 90)
	_refresh_customizer()
	refresh()

func _custom_adjust(key: String, delta: int) -> void:
	if game == null:
		return
	var r: Dictionary = game.house()["ruler"]
	r[key] = clampi(int(r.get(key, 8)) + delta, 3, 20)
	_refresh_customizer()
	refresh()

func _custom_set_portrait(index: int) -> void:
	if game == null:
		return
	game.house()["ruler"]["portrait"] = index
	_refresh_customizer()
	refresh()

func _custom_set_crest(index: int) -> void:
	if game == null:
		return
	if index < 9:
		game.house().erase("crest_file")
	game.house()["crest"] = index
	_refresh_customizer()
	refresh()

func _custom_set_color(col: Color) -> void:
	if game == null:
		return
	game.house()["color"] = col
	_refresh_customizer()
	refresh()

func _custom_apply() -> void:
	if game == null:
		_close_customizer(false)
		return
	if custom_name.text.strip_edges() == "":
		custom_name.text = "Ari"
		game.house()["ruler"]["name"] = "Ari"
	if custom_house.text.strip_edges() == "":
		custom_house.text = "Haus Neu"
		game.house()["name"] = "Haus Neu"
	game.note("Herrscher, Wappen und Hausfarbe wurden angepasst.")
	_close_customizer(false)

func _custom_cancel() -> void:
	_close_customizer(true)

func _open_banner_generator() -> void:
	if _lan_editor_blocked():
		return
	if game == null or game.game_over or banner_generator == null:
		return
	if banner_generator.visible:
		return
	banner_prev_speed = int(game.speed)
	game.speed = 0
	banner_generator.open(game.house())

func _on_banner_closed() -> void:
	if game != null and custom_layer != null and not custom_layer.visible:
		game.speed = banner_prev_speed

func _on_banner_applied(design: Dictionary) -> void:
	if game == null:
		return
	var h: Dictionary = game.house()
	h["banner"] = design.duplicate(true)
	h["crest"] = 9
	var img: Image = await banner_generator.render_design(design, Vector2i(256, 320))
	if img != null:
		var path := "user://wappen_custom.png"
		if img.save_png(path) == OK:
			h["crest_file"] = path
			var tex := ImageTexture.create_from_image(img)
			while CRESTS.size() <= 9:
				CRESTS.append(null)
			CRESTS[9] = tex
			if map_view != null:
				map_view.set_crest_texture(9, tex)
	game.note("%s: Ein neues Hauswappen wird angenommen." % h["name"])
	if not custom_layer.visible:
		game.speed = banner_prev_speed
	refresh()
	if custom_layer.visible:
		_refresh_customizer()

func _house_crest_texture(h: Dictionary) -> Texture2D:
	var ci: int = int(h.get("crest", -1))
	var path := str(h.get("crest_file", ""))
	if path == "":
		return null
	_ensure_custom_crest(h)
	if ci >= 0 and ci < CRESTS.size() and CRESTS[ci] != null:
		return CRESTS[ci]
	return null

func _ensure_custom_crest(h: Dictionary) -> void:
	var path := str(h.get("crest_file", ""))
	var ci: int = int(h.get("crest", -1))
	if path == "" or ci < 0:
		return
	if ci < CRESTS.size() and CRESTS[ci] != null:
		return
	if not FileAccess.file_exists(path):
		return
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	if img == null:
		return
	var tex := ImageTexture.create_from_image(img)
	while CRESTS.size() <= ci:
		CRESTS.append(null)
	CRESTS[ci] = tex
	if map_view != null:
		map_view.set_crest_texture(ci, tex)

func _close_customizer(restore: bool) -> void:
	if custom_layer == null:
		return
	if restore and game != null and not custom_snapshot.is_empty():
		game.houses[game.player] = custom_snapshot.duplicate(true)
	custom_snapshot = {}
	custom_layer.visible = false
	kernel.pop_modal("customizer")
	if game != null:
		game.speed = custom_prev_speed
		refresh()

func _field(placeholder: String, fallback: String) -> LineEdit:
	var e := LineEdit.new()
	e.text = placeholder
	e.placeholder_text = fallback
	e.add_theme_stylebox_override("normal", _field_style())
	e.add_theme_stylebox_override("focus", _field_style())
	e.add_theme_color_override("font_color", ModernInterfaceScript.readable(INK))
	e.add_theme_color_override("caret_color", ModernInterfaceScript.readable(INK))
	e.add_theme_color_override("font_placeholder_color", ModernInterfaceScript.readable(INK_SOFT))
	e.add_theme_font_size_override("font_size", 15)
	return e

func _stat_name(key: String) -> String:
	match key:
		"martial": return "Kriegskunst"
		"diplomacy": return "Diplomatie"
		"stewardship": return "Verwaltung"
		"intrigue": return "Intrige"
	return key

func _show_newgame() -> void:
	if start_layer == null:
		return
	_title_return_focus = get_viewport().gui_get_focus_owner()
	kernel.push_modal("new_game")
	if newgame_layer != null:
		newgame_layer.visible = true
		_refresh_historical_field_entry()
		_start_field_button.grab_focus()
	if title_status != null:
		title_status.text = ""

func _refresh_historical_field_entry() -> void:
	_resume_field_button.disabled = not HistoricalFieldStoreScript.has_campaign()
	historical_field_status.hide()

func _sync_title_actions() -> void:
	var interface = get_meta("modern_interface", null)
	if interface != null:
		interface.set_title_actions_visible(not newgame_layer.visible and not is_instance_valid(historical_field_start))

func _resume_historical_field() -> void:
	var result := HistoricalFieldStoreScript.load_campaign()
	if not bool(result.ok):
		historical_field_status.text = result.message
		historical_field_status.show()
		return
	_show_historical_field_start(result.world, result.revision, result.recovered)

func _show_historical_field_start(world: RefCounted = null, revision := "", recovered := false) -> void:
	if is_instance_valid(historical_field_start):
		return
	historical_field_start = preload("res://scripts/HistoricalFieldStart.gd").new()
	if world != null:
		historical_field_start.rules = world
		historical_field_start.slot_revision = revision
		historical_field_start.recovered_checkpoint = recovered
	historical_field_start.battle_effects_enabled = bool(settings["map_motion"])
	historical_field_start.autosave_enabled = bool(settings["autosave"])
	historical_field_start.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	historical_field_start.closed.connect(_hide_historical_field_start)
	historical_field_start.founding_requested.connect(_show_field_designer)
	kernel.push_modal("historical_field_start")
	newgame_layer.hide()
	add_child(historical_field_start)

func _show_field_designer(field) -> void:
	if field != historical_field_start:
		return
	var home: String = str(field._place.get_selected_metadata())
	var draft: Dictionary = field.rules.founding_profile(home)
	if draft.is_empty():
		return
	var homes: Array = field.rules.sites.filter(func(site): return site.playable)
	var dialog = preload("res://scripts/HouseDesignerDialog.gd").new()
	dialog.configure(self, draft, field.start_designed_house, homes)
	dialog.cancelled.connect(field._founding_button.grab_focus)
	set_meta("singleplayer_designer", dialog)

func _hide_historical_field_start() -> void:
	kernel.pop_modal("historical_field_start")
	if is_instance_valid(historical_field_start):
		historical_field_start.hide()
		historical_field_start.queue_free()
		historical_field_start = null
	newgame_layer.show()
	_refresh_historical_field_entry()
	_start_field_button.grab_focus()

func _hide_newgame() -> void:
	kernel.pop_modal("new_game")
	if newgame_layer != null:
		newgame_layer.visible = false
	if is_instance_valid(_title_return_focus) and _title_return_focus.is_visible_in_tree():
		_title_return_focus.grab_focus()

func _load_from_title() -> void:
	if not SaveStoreScript.has_snapshot("user://spielstand.json"):
		if title_status != null:
			title_status.text = "Kein Spielstand gefunden."
		return
	var previous = game
	game = GameScript.new(DataScript, 0)
	kernel.bind_game(game)
	if _load():
		start_layer.visible = false
		if newgame_layer != null:
			newgame_layer.visible = false
	else:
		game = previous
		kernel.bind_game(game)
		if title_status != null:
			title_status.text = "Spielstand konnte nicht geladen werden."

func _quit_game() -> void:
	if game != null:
		_request_quit()
	else:
		_finish_quit()

func _show_start() -> void:
	_hide_event()
	if _lan_active():
		lan_session.close_session("Zurück zum Hauptmenü.")
	for c in start_box.get_children():
		c.queue_free()
	var all_houses: Array = DataScript.houses()
	var all_provinces: Array = DataScript.provinces()
	for i in all_houses.size():
		var h: Dictionary = all_houses[i]
		var count := 0
		for p in all_provinces:
			if int(p["owner"]) == i:
				count += 1
		var b := _button("%s  ·  %s  ·  %d Provinzen  ·  %d Gold" % [
			h["name"], h["ruler"]["name"], count, int(h["gold"])
		], Callable(self, "_start").bind(i), "")
		b.custom_minimum_size = Vector2(0, 42)
		if i < CRESTS.size():
			b.icon = CRESTS[i]
			b.add_theme_constant_override("icon_max_width", 26)
		start_box.add_child(b)
	start_layer.visible = true
	if court_layer != null:
		court_layer.visible = false
	if faith_layer != null:
		faith_layer.visible = false
	if newgame_layer != null:
		newgame_layer.visible = false
	if title_status != null:
		title_status.text = ""
	kernel.set_base_modal("start")

func _show_create() -> void:
	kernel.push_modal("create")
	create_layer.visible = true

func _hide_create() -> void:
	kernel.pop_modal("create")
	create_layer.visible = false

func _adjust(key: String, delta: int) -> void:
	var v: int = int(stat_values[key])
	if delta > 0 and stat_points > 0 and v < 20:
		stat_values[key] = v + 1
		stat_points -= 1
	elif delta < 0 and v > 3:
		stat_values[key] = v - 1
		stat_points += 1
	_update_points()

func _update_points() -> void:
	points_label.text = "Punkte übrig: %d" % stat_points
	for k in stat_labels.keys():
		stat_labels[k].text = str(stat_values[k])

func _show_house_designer() -> void:
	if _lan_active():
		_show_lan_menu()
		return
	var dialog = preload("res://scripts/HouseDesignerDialog.gd").new()
	dialog.configure(self, preload("res://scripts/HouseDesign.gd").defaults(DataScript), _start_designed_house)
	set_meta("singleplayer_designer",dialog)

func _start_designed_house(profile: Dictionary) -> void:
	var result: Dictionary = preload("res://scripts/HouseDesign.gd").validate(profile,DataScript)
	if not result.ok:
		title_status.text = str(result.message)
		return
	_create_begin(result.profile)

func _create_begin(design: Dictionary = {}) -> void:
	_hide_event()
	if _lan_active():
		lan_session.close_session("Einzelspieler gestartet.")
	var ruler: String = edit_ruler.text.strip_edges()
	if ruler == "":
		ruler = "Ari"
	var house_name: String = edit_house.text.strip_edges()
	if house_name == "":
		house_name = "Haus Neu"
	var land: String = edit_land.text.strip_edges()
	var pid: String = str(create_home.get_item_metadata(create_home.selected))
	var cfg := {
		"ruler": ruler, "house": house_name, "land": land,
		"gender": "m" if create_sex.selected == 0 else "f",
		"province": pid, "color": randi_range(0, 8), "crest": randi_range(0, 8),
		"martial": stat_values["martial"], "diplomacy": stat_values["diplomacy"],
		"stewardship": stat_values["stewardship"], "intrigue": stat_values["intrigue"],
	}
	if not design.is_empty():
		cfg.merge(design,true)
	game = GameScript.new(DataScript, 0, cfg)
	game.speed = clampi(int(settings["start_speed"]), 0, 3)
	kernel.bind_game(game)
	kernel.set_base_modal("game")
	selected = ""
	map_view.select("")
	create_layer.visible = false
	start_layer.visible = false
	if newgame_layer != null:
		newgame_layer.visible = false
	pick_layer.visible = false
	tree_layer.visible = false
	rule_layer.visible = false
	if court_layer != null:
		court_layer.visible = false
	if faith_layer != null:
		faith_layer.visible = false
	if custom_layer != null:
		custom_layer.visible = false
	refresh()

func _start(index: int) -> void:
	_hide_event()
	if _lan_active():
		lan_session.close_session("Einzelspieler gestartet.")
	game = GameScript.new(DataScript, index)
	game.speed = clampi(int(settings["start_speed"]), 0, 3)
	kernel.bind_game(game)
	kernel.set_base_modal("game")
	selected = ""
	map_view.select("")
	start_layer.visible = false
	if newgame_layer != null:
		newgame_layer.visible = false
	create_layer.visible = false
	pick_layer.visible = false
	tree_layer.visible = false
	rule_layer.visible = false
	if court_layer != null:
		court_layer.visible = false
	if faith_layer != null:
		faith_layer.visible = false
	if custom_layer != null:
		custom_layer.visible = false
	refresh()

# --- Aktionen ------------------------------------------------------------

func _map_mode_title(mode: String) -> String:
	return MapViewScript.MapModesScript.TITLES.get(MapViewScript.MapModesScript.canonical(mode), "Politik")

func _set_map_mode(mode: String) -> void:
	if map_view == null:
		return
	map_view.set_mode(mode)
	_sync_map_mode_buttons()
	map_view.queue_redraw()

func _on_map_mode_changed(mode: String) -> void:
	_sync_map_mode_buttons()
	if map_view != null and map_view.selected != "":
		refresh()
		_show_selected_map_section(mode)

func _sync_map_mode_buttons() -> void:
	if map_view == null:
		return
	for mode in map_mode_buttons.keys():
		var b: Button = map_mode_buttons[mode]
		b.button_pressed = str(mode) == map_view.map_mode
	if has_meta("modern_interface"):
		var ui = get_meta("modern_interface")
		if ui.title_tier != null:
			ui.title_tier.visible = map_view.map_mode == "titles"
			ui.title_tier.select(["duchy","kingdom","empire"].find(map_view.title_level))
	_refresh_map_header()

func _on_province_selected(id: String) -> void:
	kernel.select_province(id)
	selected = kernel.selection
	if map_view != null and map_view.selected != selected:
		map_view.select(selected)
	if id != "" and has_meta("modern_interface"):
		var ui = get_meta("modern_interface")
		if ui.map_focus:
			ui.set_map_focus(false)
		_side_hidden = false
		side_panel.show()
		side_toggle_btn.set_pressed_no_signal(true)
		ui.show_section("overview")
	refresh()
	_show_selected_map_section(map_view.map_mode)

func _show_selected_map_section(mode: String) -> void:
	if game == null or selected.is_empty() or not has_meta("modern_interface"):
		return
	var ui = get_meta("modern_interface")
	if ui.current_section != "overview":
		return
	if mode == "war":
		ui.province_inspector.show_section("army")
	elif mode == "economy":
		var province: Dictionary = game.province(selected)
		if not province.is_empty():
			ui.province_inspector.show_section("buildings" if int(province.owner) == game.player else "achievements")

func _on_army_selected(_house_index: int, id: String) -> void:
	_on_province_selected(id)
	if has_meta("modern_interface"):
		get_meta("modern_interface").province_inspector.show_section("army")

func _on_construction_selected(id: String, _project_id: int) -> void:
	if game==null or game.province(id).is_empty() or int(game.province(id).owner)!=game.player: return
	if selected!=id: _on_province_selected(id)
	if has_meta("modern_interface"):
		get_meta("modern_interface").province_inspector.show_section("buildings")

func _open_province_management(section: String = "buildings") -> void:
	_hide_rule()
	_hide_chronicle()
	if game == null: return
	var id := selected
	if id.is_empty(): id = str(game.house().capital)
	_on_province_selected(id)
	if has_meta("modern_interface"):
		get_meta("modern_interface").province_inspector.show_section(section)

func _focus_field_army() -> void:
	if game == null: return
	var army: Dictionary = game.army_for()
	if army.is_empty(): return
	var id := str(army.province)
	_set_map_mode("war")
	_on_province_selected(id)
	map_view.center_on(map_view._label_point(game.province(id)))
	get_meta("modern_interface").province_inspector.show_section("army")

func _on_province_activated(id: String) -> void:
	if id != "":
		_on_province_selected(id)

func _on_atlas_location_selected(_record: Dictionary) -> void:
	_refresh_map_header()
	if has_meta("modern_interface"):
		var province: Dictionary = game.province(selected) if game != null and not selected.is_empty() else {}
		get_meta("modern_interface").province_inspector.refresh_atlas_context(str(province.get("name", "")))

func _toggle_map_legend() -> void:
	if map_view == null:
		return
	map_view.legend_visible = not map_view.legend_visible
	map_view.queue_redraw()
	if legend_button != null:
		legend_button.set_pressed_no_signal(map_view.legend_visible)

func _toggle_side_panel() -> void:
	if side_panel == null:
		return
	_side_hidden = not _side_hidden
	side_panel.visible = not _side_hidden
	if side_toggle_btn != null:
		side_toggle_btn.set_pressed_no_signal(not _side_hidden)

func _refresh_map_header() -> void:
	if map_header_title == null or map_view == null:
		return
	var mode: String = map_view.map_mode
	map_header_title.text = _map_mode_title(mode).to_upper()
	if mode == "titles":
		map_header_title.text += "  ·  " + MapViewScript.MapModesScript.TIER_NAMES[map_view.title_level]
	if has_meta("modern_interface"):
		var miniature = get_meta("modern_interface").map_miniature
		if miniature != null:
			miniature.show_mode(mode, bool(settings["map_motion"]))
	if game == null:
		return
	var province: Dictionary = game.province(selected) if not selected.is_empty() else {}
	var detail: String = MapViewScript.MapModesScript.context_line(game, province, mode, map_view.title_level)
	if not map_view.atlas_location.is_empty():
		var context := "Außerhalb der Spielregionen" if province.is_empty() else "Spielregion " + detail
		detail = "Atlasort %s · %s" % [map_view.atlas_location, context]
	map_header_meta.text = detail
	map_header_meta.tooltip_text = detail

func _set_speed(value: int) -> void:
	_dispatch({"id": "set_speed", "value": value})

func _dispatch(command: Dictionary) -> Dictionary:
	if _lan_active():
		var network_result: Dictionary
		if command.get("id") == "save":
			network_result = lan_session.save_host()
		elif command.get("id") == "load":
			network_result = {"ok":false,"code":"host_only","message":"LAN-Spielstände werden vor dem Start in der WLAN-Lobby geladen."}
		else:
			var intent := command.duplicate(true)
			intent["selection"] = selected
			if intent.get("id") in ["apply_event", "decline_event"] and game != null:
				intent["event_instance"] = game.pending_event_instance()
			network_result = lan_session.submit(intent)
		if not str(network_result.get("message", "")).is_empty():
			lan_session.status = str(network_result.message)
		refresh()
		return network_result
	var result: Dictionary = kernel.dispatch(command)
	refresh()
	return result

func _open_picker(kind: String) -> void:
	if game == null or game.game_over:
		return
	pick_kind = kind
	var vm: Dictionary = ViewModelBuilder.picker(game, kind)
	pick_title.text = str(vm["title"])
	for c in pick_box.get_children():
		pick_box.remove_child(c)
		c.queue_free()
	for opt in vm["options"]:
		var i: int = int(opt["index"])
		var b := _button(str(opt["text"]), Callable(self, "_pick").bind(kind, i), "")
		if i < CRESTS.size():
			b.icon = CRESTS[i]
			b.add_theme_constant_override("icon_max_width", 24)
		b.disabled = not bool(opt["enabled"])
		pick_box.add_child(b)
	kernel.push_modal("picker")
	pick_layer.visible = true

func _hide_picker() -> void:
	kernel.pop_modal("picker")
	pick_layer.visible = false

func _pick(kind: String, target: int) -> void:
	if game == null:
		return
	_hide_picker()
	_dispatch({"id": kind, "target": target})

func _show_tree() -> void:
	if game == null:
		return
	kernel.push_modal("family_tree")
	tree_layer.visible = true
	_refresh_tree()

func _hide_tree() -> void:
	kernel.pop_modal("family_tree")
	tree_layer.visible = false

func _refresh_tree() -> void:
	if game == null:
		return
	var vm: Dictionary = ViewModelBuilder.tree(game)
	tree_title.text = str(vm["title"])
	tree_view.set_house(game, game.player)
	for c in tree_list.get_children():
		tree_list.remove_child(c)
		c.queue_free()
	tree_list.add_child(_label("Erbfolge", 18, INK))
	var order: Array = vm["order"]
	if order.is_empty():
		var empty := _label("Keine Nachkommen. Stirbt der Herrscher, erlischt das Haus.", 12, INK_SOFT)
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tree_list.add_child(empty)
	else:
		for i in order.size():
			var child: Dictionary = order[i]
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			if not PORTRAITS.is_empty():
				var mini := TextureRect.new()
				mini.texture = PORTRAITS[int(child.get("portrait", 0)) % PORTRAITS.size()]
				mini.custom_minimum_size = Vector2(38, 48)
				mini.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				mini.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				row.add_child(mini)
			var txt := VBoxContainer.new()
			txt.add_theme_constant_override("separation", 0)
			txt.add_child(_label("%d. %s" % [i + 1, child["name"]], 14, INK))
			txt.add_child(_label("%d Jahre · %s" % [int(child["age"]), "Erbe" if i == 0 else "nachrangig"], 11, INK_SOFT))
			row.add_child(txt)
			tree_list.add_child(row)
	tree_list.add_child(HSeparator.new())
	tree_list.add_child(_label(str(vm["spouse"]), 12, INK_SOFT))
	tree_list.add_child(_label(str(vm["ruler"]), 12, INK_SOFT))
	tree_list.add_child(_label(str(vm["law"]), 11, INK_SOFT))

func _write_save() -> bool:
	if _lan_active():
		return bool(lan_session.save_host().get("ok", false)) if lan_session.is_host else true
	if game == null:
		return false
	return SaveStoreScript.write_snapshot("user://spielstand.json", game.snapshot())

func _save() -> Dictionary:
	if _lan_active():
		return lan_session.save_host()
	if game == null:
		return {"ok": false, "code": "invalid", "message": "Kein Spiel aktiv.", "delta": {}, "refresh": []}
	if not _write_save():
		game.note("Speichern fehlgeschlagen.")
		refresh()
		return {"ok": false, "code": "blocked", "message": "Speichern fehlgeschlagen.", "delta": {}, "refresh": []}
	game.note("Spielstand gespeichert.")
	refresh()
	return {"ok": true, "code": "ok", "message": "Spielstand gespeichert.", "delta": {}, "refresh": []}

func _load() -> bool:
	if _lan_active():
		lan_session.status = "LAN-Spielstände werden in der WLAN-Lobby des Gastgebers geladen."
		_on_lan_status()
		return false
	if game == null:
		return false
	if not FileAccess.file_exists("user://spielstand.json"):
		game.note("Kein Spielstand gefunden.")
		refresh()
		return false
	var loaded: Dictionary = SaveStoreScript.load_snapshot("user://spielstand.json")
	if not bool(loaded.ok):
		game.note(str(loaded.message))
		refresh()
		return false
	if not game.restore(loaded.data):
		refresh()
		return false
	kernel.bind_game(game)
	kernel.set_base_modal("game")
	selected = ""
	map_view.select("")
	event_layer.visible = false
	tree_layer.visible = false
	rule_layer.visible = false
	if court_layer != null:
		court_layer.visible = false
	if faith_layer != null:
		faith_layer.visible = false
	if custom_layer != null:
		custom_layer.visible = false
	start_layer.visible = false
	if newgame_layer != null:
		newgame_layer.visible = false
	if options_layer != null:
		options_layer.visible = false
	if quit_layer != null:
		quit_layer.visible = false
	game.note("Spielstand geladen.")
	refresh()
	return true

func _choose(index: int) -> void:
	_resolve_event_command({"id": "apply_event", "option": index})

func _decline_event() -> void:
	_resolve_event_command({"id": "decline_event"})

func _resolve_event_command(command: Dictionary) -> void:
	var result: Dictionary = _dispatch(command)
	if not _lan_active() and bool(result.get("ok", false)):
		_hide_event()

func _hide_event() -> void:
	kernel.pop_modal("event")
	event_layer.visible = false

# --- Anzeige -------------------------------------------------------------

func refresh() -> void:
	if game == null:
		return
	var h: Dictionary = game.house()
	# Reports belong to the accepted game update, never the map's pan/draw path.
	production_report=game.regional_production_report()
	supply_snapshot=game.supply_report()
	march_plan = game.march_preview(selected) if map_view.map_mode == "war" and not selected.is_empty() and not game.game_over else {}
	_ensure_custom_crest(h)
	map_view.set_game(game)
	map_view.set_simulation_reports(production_report,supply_snapshot,game.provision_report().get("flows",[]),march_plan)
	map_view.queue_redraw()
	var vm: Dictionary = ViewModelBuilder.refresh(game, selected)
	date_label.text = str(vm["date"])
	gold_label.text = str(vm["gold"])
	prestige_label.text = str(vm["prestige"])
	renown_label.text = str(vm["renown"])
	for i in speed_buttons.size():
		var b: Button = speed_buttons[i]
		b.modulate = Color.WHITE
		b.set_pressed_no_signal(int(vm["speed"]) == i)
		b.disabled = _lan_active() and (not lan_session.is_host or lan_session.phase != "playing")

	var custom_tex := _house_crest_texture(h)
	if custom_tex != null:
		crest_rect.texture = custom_tex
	elif not CRESTS.is_empty():
		crest_rect.texture = CRESTS[posmod(int(h.get("crest", game.player)), CRESTS.size())]
	if not PORTRAITS.is_empty():
		portrait_rect.texture = PORTRAITS[int(h["ruler"]["portrait"]) % PORTRAITS.size()]

	title_label.text = str(vm["title"])
	title_label.tooltip_text = title_label.text
	info_label.text = str(vm["info"])
	family_label.text = str(vm["family"])
	hint_label.text = str(vm["hint"])
	if top_crest != null:
		top_crest.texture = crest_rect.texture
	if top_realm_label != null:
		top_realm_label.text = str(vm["title"])
	_refresh_map_header()

	var buttons: Dictionary = vm["buttons"]
	develop_btn.disabled = not bool(buttons["develop"])
	recruit_btn.disabled = not bool(buttons["recruit"])
	var selected_region: Dictionary = game.province(selected)
	if not selected_region.is_empty():
		var capacity: Dictionary = game.region_capacity(selected_region)
		develop_btn.text = "Ausbauen · %d Gold" % int(capacity.develop_cost)
		recruit_btn.text = "Werben · %d Gold · +%d" % [int(capacity.recruit_cost), int(capacity.recruit)]
	attack_btn.disabled = not bool(buttons["attack"])
	court_btn.disabled = not bool(buttons["court"])
	marry_btn.disabled = not bool(buttons["marry"])
	seduce_btn.disabled = not bool(buttons["seduce"])
	murder_btn.disabled = not bool(buttons["murder"])
	kidnap_btn.disabled = not bool(buttons["kidnap"])
	bed_btn.disabled = not bool(buttons["bed"])
	ransom_btn.visible = bool(buttons["ransom_visible"])
	force_btn.visible = bool(buttons["force_visible"])
	ransom_btn.disabled = not bool(buttons["ransom"])
	force_btn.disabled = not bool(buttons["force"])

	var log_lines: PackedStringArray = str(vm["log"]).split("\n")
	log_label.text = str(log_lines[log_lines.size() - 1]) if not log_lines.is_empty() else ""
	log_label.tooltip_text = str(vm["log"])
	if _lan_active() and not bool(vm["has_event"]) and event_layer.visible:
		_hide_event()
	if bool(vm["has_event"]) and not event_layer.visible and not (_lan_active() and lan_menu.visible):
		_show_event()
	elif bool(vm["has_event"]) and event_layer.visible and event_layer.get_meta("event_view", {}) != ViewModelBuilder.event(game):
		_show_event(false)
	if tree_layer.visible:
		_refresh_tree()
	if rule_layer != null and rule_layer.visible:
		_refresh_rule()
	if court_layer != null and court_layer.visible:
		_refresh_court()
	if faith_layer != null and faith_layer.visible:
		_refresh_faith()
	over_layer.visible = bool(vm["game_over"])
	if _lan_active():
		over_layer.visible = lan_session.all_houses_over
	if lan_game_menu_button != null:
		lan_game_menu_button.visible = _lan_active()
	_refresh_infrastructure()
	if has_meta("modern_interface"):
		get_meta("modern_interface").refresh_summary()
	if chronicle_layer != null and chronicle_layer.visible:
		_fill_chronicle()
	if _lan_active():
		_on_lan_status()

func _build_infrastructure_layer() -> void:
	infrastructure_layer = Control.new()
	infrastructure_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	infrastructure_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	infrastructure_layer.visible = false
	add_child(infrastructure_layer)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.025, 0.03, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	infrastructure_layer.add_child(dim)
	var panel := PanelContainer.new()
	panel.anchor_left = 0.20
	panel.anchor_top = 0.03
	panel.anchor_right = 0.99
	panel.anchor_bottom = 0.97
	panel.add_theme_stylebox_override("panel", _card_style(16))
	infrastructure_layer.add_child(panel)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	panel.add_child(body)
	var header := HBoxContainer.new()
	body.add_child(header)
	var title := _label("Forschung & Verkehrswege", 21, INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	header.add_child(title)
	var close := _button("Schließen", _hide_infrastructure, "")
	close.custom_minimum_size.y = 48
	header.add_child(close)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	infrastructure_body = VBoxContainer.new()
	infrastructure_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	infrastructure_body.add_theme_constant_override("separation", 12)
	scroll.add_child(infrastructure_body)

func _show_infrastructure() -> void:
	if game == null:
		return
	kernel.push_modal("infrastructure")
	_refresh_infrastructure()
	move_child(infrastructure_layer, get_child_count() - 1)
	infrastructure_layer.visible = true

func _hide_infrastructure() -> void:
	kernel.pop_modal("infrastructure")
	infrastructure_layer.visible = false

func _refresh_infrastructure() -> void:
	if game == null:
		return
	get_meta("research_panel").refresh(game,selected)
	sandbox_button.visible = game.calendar_index() >= 50399 and not game.campaign_sandbox

func _build_rule_layer() -> void:
	rule_layer = Control.new()
	rule_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rule_layer.visible = false
	rule_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(rule_layer)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.03, 0.02, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	rule_layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rule_layer.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(720, 0)
	card.add_theme_stylebox_override("panel", _card_style(14))
	center.add_child(card)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(680, 0)
	box.add_theme_constant_override("separation", 10)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	box.add_child(head)
	rule_title = _label("Herrschaft", 24, INK)
	rule_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(rule_title)
	var close := _button("Schließen", _hide_rule, "")
	close.custom_minimum_size = Vector2(120, 38)
	head.add_child(close)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 520)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	rule_body = VBoxContainer.new()
	rule_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rule_body.add_theme_constant_override("separation", 6)
	scroll.add_child(rule_body)

func _build_court_layer() -> void:
	court_layer = Control.new()
	court_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	court_layer.visible = false
	court_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(court_layer)
	var art := TextureRect.new()
	art.texture = TEX_COURT
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	court_layer.add_child(art)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.03, 0.02, 0.015, 0.44)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	court_layer.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	court_layer.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(900, 0)
	var card_style: StyleBoxFlat = _card_style(16)
	card_style.content_margin_top = 22
	card.add_theme_stylebox_override("panel", card_style)
	center.add_child(card)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(850, 0)
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	box.add_child(head)
	court_title = _label("Hof & Reliquien", 24, INK)
	court_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	court_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(court_title)
	var close := _button("Schließen", _hide_court, "")
	close.custom_minimum_size = Vector2(120, 38)
	head.add_child(close)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 550)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	court_body = VBoxContainer.new()
	court_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	court_body.add_theme_constant_override("separation", 6)
	scroll.add_child(court_body)

func _show_court() -> void:
	if game == null:
		return
	kernel.push_modal("hof")
	court_layer.visible = true
	_refresh_court()
	_play_open()

func _hide_court() -> void:
	kernel.pop_modal("hof")
	if court_layer != null:
		court_layer.visible = false
	if faith_layer != null:
		faith_layer.visible = false

func _clear_court_body() -> void:
	court_hall_preview = null
	court_hall_stage_label = null
	court_hall_stats_label = null
	court_hall_pips = null
	court_expectation_label = null
	court_expectation_track = null
	court_amenity_pips = []
	court_amenity_buttons = {}
	for child in court_body.get_children():
		court_body.remove_child(child)
		child.queue_free()

func _refresh_court() -> void:
	if game == null or court_body == null:
		return
	if not has_meta("court_management"):
		var presenter = preload("res://scripts/CourtManagementPanel.gd").new()
		set_meta("court_management", presenter)
		presenter.configure(self)
	get_meta("court_management").refresh(game)

func _forge_relic(relic_id: String) -> void:
	_dispatch({"id": "forge_relic", "relic": relic_id})

func _upgrade_court_hall() -> void:
	_dispatch({"id": "upgrade_court_hall"})

func _upgrade_court_amenity(amenity_id: String) -> void:
	_dispatch({"id": "upgrade_court_amenity", "amenity": amenity_id})

func _build_faith_layer() -> void:
	faith_layer = Control.new()
	faith_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	faith_layer.visible = false
	faith_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(faith_layer)
	var art := TextureRect.new()
	art.texture = TEX_FAITH
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	faith_layer.add_child(art)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.02, 0.03, 0.04, 0.58)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	faith_layer.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	faith_layer.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(900, 0)
	card.add_theme_stylebox_override("panel", _card_style(16))
	center.add_child(card)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(850, 0)
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	box.add_child(head)
	faith_title = _label("Glaube & Kirche", 24, INK)
	faith_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(faith_title)
	var close := _button("Schließen", _hide_faith, "")
	close.custom_minimum_size = Vector2(120, 38)
	head.add_child(close)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 540)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	faith_body = VBoxContainer.new()
	faith_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	faith_body.add_theme_constant_override("separation", 6)
	scroll.add_child(faith_body)

func _show_faith() -> void:
	if game == null:
		return
	kernel.push_modal("glaube")
	faith_layer.visible = true
	_refresh_faith()
	_play_open()

func _hide_faith() -> void:
	kernel.pop_modal("glaube")
	if faith_layer != null:
		faith_layer.visible = false

func _clear_faith_body() -> void:
	faith_heresy_icon = null
	faith_reform_icon = null
	faith_war_marker = null
	faith_war_marker_icon = null
	faith_war_marker_label = null
	for child in faith_body.get_children():
		faith_body.remove_child(child)
		child.queue_free()

func _refresh_faith() -> void:
	if game == null or faith_body == null:
		return
	_clear_faith_body()
	var vm: Dictionary = ViewModelBuilder.faith(game)
	faith_title.text = str(vm["title"])
	faith_body.add_child(_label(str(vm["summary"]), 14, INK_SOFT))
	faith_body.add_child(_label(str(vm["benefit"]), 12, INK_SOFT))
	faith_body.add_child(HSeparator.new())
	var current: Dictionary = vm["confession"]
	var current_row := HBoxContainer.new()
	current_row.add_theme_constant_override("separation", 10)
	var current_icon := TextureRect.new()
	current_icon.custom_minimum_size = Vector2(64, 64)
	current_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	current_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	current_icon.texture = TOKENS.get(str(current.get("icon", "")))
	current_row.add_child(current_icon)
	var current_text := _label("%s · %s\n%s" % [str(current.get("name", "—")), str(current.get("doctrine", "")), str(current.get("effect", ""))], 13, INK_SOFT)
	current_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	current_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	current_row.add_child(current_text)
	faith_body.add_child(current_row)
	var pilgrimage := _button("Wallfahrt · %d Gold · +%d Frömmigkeit" % [int(vm["pilgrimage_cost"]), int(vm["pilgrimage_piety"])], _pilgrimage, "")
	pilgrimage.custom_minimum_size = Vector2(0, 42)
	pilgrimage.disabled = not bool(vm["can_pilgrimage"])
	faith_body.add_child(pilgrimage)
	faith_body.add_child(HSeparator.new())
	var heresy_row := HBoxContainer.new()
	heresy_row.add_theme_constant_override("separation", 10)
	faith_heresy_icon = TextureRect.new()
	faith_heresy_icon.custom_minimum_size = Vector2(64, 64)
	faith_heresy_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	faith_heresy_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	faith_heresy_icon.texture = TOKENS.get(str(vm["heresy_icon"]))
	heresy_row.add_child(faith_heresy_icon)
	var heresy_text := _label("Ketzerei · %d/100\nJährliche Veränderung %+d. Ab 40 Ketzerei sinkt die Legitimität, ab 30 die Vasallenmeinung." % [int(vm["heresy"]), int(vm["heresy_growth"])], 12, INK_SOFT)
	heresy_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heresy_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heresy_row.add_child(heresy_text)
	faith_body.add_child(heresy_row)
	var suppress := _button(str(vm["suppress_text"]), _suppress_heresy, "")
	suppress.custom_minimum_size = Vector2(0, 38)
	suppress.disabled = not bool(vm["can_suppress"])
	faith_body.add_child(suppress)
	faith_body.add_child(HSeparator.new())
	var reform_row := HBoxContainer.new()
	reform_row.add_theme_constant_override("separation", 10)
	faith_reform_icon = TextureRect.new()
	faith_reform_icon.custom_minimum_size = Vector2(60, 60)
	faith_reform_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	faith_reform_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	faith_reform_icon.texture = TOKENS.get(str(vm["reform_icon"]))
	reform_row.add_child(faith_reform_icon)
	var reform_text := _label("Reformbewegung · Stufe %d/%d\nJede Stufe gibt +%d Kirchenmacht und senkt den jährlichen Ketzerei-Zuwachs um %d." % [int(vm["reform"]), int(vm["reform_max"]), game.FAITH_REFORM_POWER, game.FAITH_REFORM_HERESY_DRIFT], 12, INK_SOFT)
	reform_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reform_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reform_row.add_child(reform_text)
	faith_body.add_child(reform_row)
	var reform := _button(str(vm["reform_text"]), _reform_faith, "")
	reform.custom_minimum_size = Vector2(0, 38)
	reform.disabled = not bool(vm["can_reform"])
	faith_body.add_child(reform)
	faith_body.add_child(HSeparator.new())
	faith_body.add_child(_label("Heiliger Krieg", 18, INK))
	if int(vm["holy_war_target"]) >= 0:
		faith_war_marker = PanelContainer.new()
		faith_war_marker.custom_minimum_size = Vector2(0, 68)
		faith_war_marker.add_theme_stylebox_override("panel", _card_style(8))
		var marker_row := HBoxContainer.new()
		marker_row.add_theme_constant_override("separation", 10)
		faith_war_marker_icon = TextureRect.new()
		faith_war_marker_icon.custom_minimum_size = Vector2(60, 60)
		faith_war_marker_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		faith_war_marker_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		faith_war_marker_icon.texture = TOKENS.get(str(vm["holy_war_icon"]))
		marker_row.add_child(faith_war_marker_icon)
		faith_war_marker_label = _label("Kriegsziel: %s · %s\nHauptstadt %s · noch %d Monate · Anspruch %d Monate\nSieg: +%d Prestige, +%d Legitimität." % [str(vm["holy_war_target_name"]), str(vm["holy_war_confession"]), str(vm["holy_war_capital"]), int(vm["holy_war_months"]), int(vm["holy_war_claim_months"]), game.FAITH_HOLY_WAR_PRESTIGE, game.FAITH_HOLY_WAR_LEGITIMACY], 12, INK_SOFT)
		faith_war_marker_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		faith_war_marker_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		marker_row.add_child(faith_war_marker_label)
		faith_war_marker.add_child(marker_row)
		faith_body.add_child(faith_war_marker)
	else:
		faith_body.add_child(_label("Ein heiliger Krieg erhebt Anspruch auf die Hauptstadt eines Andersgläubigen oder Ketzers und nutzt die bestehenden Kriegskanten K1/K2.", 11, INK_SOFT))
	for target in vm["holy_war_targets"]:
		var war_row := HBoxContainer.new()
		war_row.add_theme_constant_override("separation", 8)
		var war_icon := TextureRect.new()
		war_icon.custom_minimum_size = Vector2(42, 42)
		war_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		war_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		war_icon.texture = TOKENS.get(str(target["icon"]))
		war_row.add_child(war_icon)
		var war_text := _label("%s · %s · Hauptstadt %s · Ketzerei %d/100" % [str(target["name"]), str(target["confession"]), str(target["capital"]), int(target["heresy"])], 11, INK_SOFT)
		war_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		war_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		war_row.add_child(war_text)
		var war_button := _button(str(target["button_text"]), Callable(self, "_declare_holy_war").bind(int(target["index"])), "")
		war_button.custom_minimum_size = Vector2(245, 38)
		war_button.disabled = bool(target["disabled"]) or int(vm["holy_war_target"]) >= 0
		war_row.add_child(war_button)
		faith_body.add_child(war_row)
	faith_body.add_child(HSeparator.new())
	faith_body.add_child(_label("Konfessionen", 18, INK))
	faith_body.add_child(_label("Ein Wechsel kostet Gold und Prestige und beunruhigt die Vasallen.", 11, INK_SOFT))
	for confession in vm["confessions"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(52, 52)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture = TOKENS.get(str(confession["icon"]))
		row.add_child(icon)
		var text := _label("%s · %s\n%s" % [str(confession["name"]), str(confession["doctrine"]), str(confession["effect"])], 12, INK_SOFT)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(text)
		var change := _button(str(confession["button_text"]), Callable(self, "_convert_faith").bind(str(confession["id"])), "")
		change.custom_minimum_size = Vector2(185, 40)
		change.disabled = bool(confession["disabled"])
		row.add_child(change)
		faith_body.add_child(row)
	faith_body.add_child(HSeparator.new())
	faith_body.add_child(_label("Heilige Stätten · %d/%d" % [int(vm["sites"].size()), int(game.FAITH_MAX_SITES)], 18, INK))
	if vm["sites"].is_empty():
		faith_body.add_child(_label("Noch keine Stätte geweiht. Jede Stätte gibt jährlich Prestige und Kirchenmacht.", 11, INK_SOFT))
	else:
		for site in vm["sites"]:
			faith_body.add_child(_label("◆ %s" % str(site["name"]), 12, INK_SOFT))
	var options_title := _label("Eigene Provinzen weihen · %d Gold · %d Frömmigkeit" % [int(vm["site_cost_gold"]), int(vm["site_cost_piety"])], 12, INK_SOFT)
	faith_body.add_child(options_title)
	for option in vm["site_options"]:
		var option_row := HBoxContainer.new()
		option_row.add_theme_constant_override("separation", 8)
		var name_label := _label(str(option["name"]), 12, INK)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		option_row.add_child(name_label)
		var consecrate := _button(str(option["button_text"]), Callable(self, "_consecrate_site").bind(str(option["id"])), "")
		consecrate.custom_minimum_size = Vector2(190, 38)
		consecrate.disabled = bool(option["disabled"])
		option_row.add_child(consecrate)
		faith_body.add_child(option_row)

func _pilgrimage() -> void:
	_dispatch({"id": "pilgrimage"})

func _convert_faith(confession: String) -> void:
	_dispatch({"id": "convert_faith", "confession": confession})

func _consecrate_site(province_id: String) -> void:
	_dispatch({"id": "consecrate_site", "province": province_id})

func _suppress_heresy() -> void:
	_dispatch({"id": "suppress_heresy"})

func _reform_faith() -> void:
	_dispatch({"id": "reform_faith"})

func _declare_holy_war(target: int) -> void:
	_dispatch({"id": "declare_holy_war", "target": target})

func _show_rule() -> void:
	if game == null:
		return
	kernel.push_modal("herrschaft")
	rule_layer.visible = true
	_refresh_rule()

func _hide_rule() -> void:
	kernel.pop_modal("herrschaft")
	if rule_layer != null:
		rule_layer.visible = false

func _clear_rule_body() -> void:
	for child in rule_body.get_children():
		rule_body.remove_child(child)
		child.queue_free()

func _refresh_rule() -> void:
	if game == null or rule_body == null:
		return
	_clear_rule_body()
	var vm: Dictionary = ViewModelBuilder.rule(game, selected)
	rule_title.text = str(vm["title"])
	rule_body.add_child(_label(str(vm["summary"]), 13, INK_SOFT))
	rule_body.add_child(_label(str(vm["faction"]), 12, INK_SOFT))
	rule_body.add_child(HSeparator.new())
	rule_body.add_child(_label("Vasallenverträge", 18, INK))
	rule_body.add_child(_label("Steuern %d Gold/Jahr · Aufgebot +%d · durchschnittliche Meinung %d" % [
		int(vm["vassal_tax"]), int(vm["vassal_levy"]), int(vm["vassal_opinion"])], 11, INK_SOFT))
	for vassal in vm["vassals"]:
		var vassal_row := HBoxContainer.new()
		vassal_row.add_theme_constant_override("separation", 8)
		var contract_icon := TextureRect.new()
		contract_icon.custom_minimum_size = Vector2(46, 46)
		contract_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		contract_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		contract_icon.texture = TOKENS.get(str(vassal["icon"]))
		contract_icon.tooltip_text = "Vertrags-Token aus der Blender-Pipeline"
		vassal_row.add_child(contract_icon)
		var vassal_text := _label("%s · %s Stufe %d/%d\n%s\n%s" % [
			str(vassal["name"]), str(vassal["contract"]), int(vassal["level"]), int(vassal["max"]),
			str(vassal["effect"]), str(vassal["next_effect"])], 11, INK_SOFT)
		vassal_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vassal_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vassal_row.add_child(vassal_text)
		var lower_button := _button(str(vassal["lower_text"]), Callable(self, "_change_vassal_contract").bind(int(vassal["index"]), int(vassal["lower_level"])), "")
		lower_button.custom_minimum_size = Vector2(78, 38)
		lower_button.disabled = not bool(vassal["can_lower"])
		vassal_row.add_child(lower_button)
		var raise_button := _button(str(vassal["raise_text"]), Callable(self, "_change_vassal_contract").bind(int(vassal["index"]), int(vassal["next_level"])), "")
		raise_button.custom_minimum_size = Vector2(142, 38)
		raise_button.disabled = not bool(vassal["can_raise"])
		vassal_row.add_child(raise_button)
		rule_body.add_child(vassal_row)
	rule_body.add_child(HSeparator.new())
	rule_body.add_child(_label("Rat", 18, INK))
	for office in vm["offices"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var office_icon := TextureRect.new()
		office_icon.custom_minimum_size = Vector2(42, 42)
		office_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		office_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		office_icon.texture = TOKENS.get(str(office["icon"]))
		office_icon.tooltip_text = "Rats-Token aus der Blender-Pipeline"
		row.add_child(office_icon)
		var row_label := _label("%s\n%s · Stimme: %s" % [str(office["text"]), str(office["effect"]), str(office["vote"])], 12, INK_SOFT)
		row_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(row_label)
		var change := _button("Wechseln", Callable(self, "_cycle_council").bind(str(office["id"])), "")
		change.custom_minimum_size = Vector2(110, 36)
		row.add_child(change)
		rule_body.add_child(row)
	rule_body.add_child(_label(str(vm["training"]), 11, INK_SOFT))
	rule_body.add_child(_label(str(vm["council_intrigue"]), 11, INK_SOFT))
	rule_body.add_child(_label("Ratssitz-Stimmen · Mehrheit 3/4, Schlüsselamt muss zustimmen", 11, INK_SOFT))
	for resolution in vm["resolutions"]:
		var resolution_row := HBoxContainer.new()
		resolution_row.add_theme_constant_override("separation", 8)
		var resolution_icon := TextureRect.new()
		resolution_icon.custom_minimum_size = Vector2(38, 38)
		resolution_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		resolution_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		resolution_icon.texture = TOKENS.get(str(resolution["icon"]))
		resolution_row.add_child(resolution_icon)
		var resolution_text := _label("%s · %s\n%s\n%s" % [
			str(resolution["name"]), str(resolution["votes_text"]), str(resolution["effect"]), str(resolution["cost_text"])], 11, INK_SOFT)
		resolution_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		resolution_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		resolution_row.add_child(resolution_text)
		var enact := _button("Beschließen", Callable(self, "_enact_council_resolution").bind(str(resolution["id"])), "")
		enact.custom_minimum_size = Vector2(112, 38)
		enact.disabled = not bool(resolution["can_enact"])
		resolution_row.add_child(enact)
		rule_body.add_child(resolution_row)
	rule_body.add_child(HSeparator.new())
	rule_body.add_child(_label("Gesetz", 18, INK))
	var law_button := _button(str(vm["law"]), _toggle_succession, "")
	rule_body.add_child(law_button)
	var tax_button := _button(str(vm["tax"]), _toggle_tax, "")
	rule_body.add_child(tax_button)
	rule_body.add_child(_label(str(vm["heir"]), 12, INK_SOFT))
	rule_body.add_child(HSeparator.new())
	rule_body.add_child(_label("Dynastie · Ruhm %d" % int(vm["renown_value"]), 18, INK))
	rule_body.add_child(_label(str(vm["renown_hint"]), 11, INK_SOFT))
	for legacy in vm["legacies"]:
		var legacy_row := HBoxContainer.new()
		legacy_row.add_theme_constant_override("separation", 8)
		var legacy_icon := TextureRect.new()
		legacy_icon.custom_minimum_size = Vector2(46, 46)
		legacy_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		legacy_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		legacy_icon.texture = TOKENS.get(str(legacy["icon"]))
		legacy_icon.tooltip_text = "Vermächtnis-Token aus der Blender-Pipeline"
		legacy_row.add_child(legacy_icon)
		var legacy_text := _label("%s · Stufe %d/%d\n%s" % [str(legacy["name"]), int(legacy["level"]), int(legacy["max"]), str(legacy["effect"])], 11, INK_SOFT)
		legacy_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		legacy_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		legacy_row.add_child(legacy_text)
		var legacy_button := _button(
			"Maximalstufe" if bool(legacy["maxed"]) else "Stufe %d · %d Ruhm" % [int(legacy["level"]) + 1, int(legacy["cost"])],
			Callable(self, "_unlock_legacy").bind(str(legacy["id"])), "")
		legacy_button.custom_minimum_size = Vector2(150, 42)
		legacy_button.disabled = bool(legacy["maxed"]) or bool(legacy["disabled"])
		legacy_row.add_child(legacy_button)
		rule_body.add_child(legacy_row)
	rule_body.add_child(HSeparator.new())
	rule_body.add_child(_label("Provinzen verwalten", 18, INK))
	rule_body.add_child(_label("Ausbau, Wissen, Heere und Diplomatie findest du direkt nach einem Kartenklick in der Provinzseite.", 12, INK_SOFT))
	rule_body.add_child(_button("Provinzverwaltung öffnen", _open_province_management, ""))

func _cycle_council(office: String) -> void:
	_dispatch({"id": "council_assign", "office": office})

func _change_vassal_contract(vassal_index: int, target_level: int) -> void:
	_dispatch({"id": "vassal_contract", "vassal": vassal_index, "level": target_level})

func _enact_council_resolution(resolution_id: String) -> void:
	_dispatch({"id": "council_resolution", "resolution": resolution_id})

func _toggle_succession() -> void:
	_dispatch({"id": "law_succession"})

func _build_system(key: String) -> void:
	_dispatch({"id": "build", "key": key})

func _toggle_tax() -> void:
	_dispatch({"id": "set_tax"})

func _unlock_legacy(track: String) -> void:
	_dispatch({"id": "legacy", "track": track})

func _fabricate_claim() -> void:
	_dispatch({"id": "claim"})

func _raise_army() -> void:
	_dispatch({"id": "army"})

func _advance_siege() -> void:
	_dispatch({"id": "siege"})

func _raise_fleet() -> void:
	_dispatch({"id": "fleet"})

func _blockade_coast() -> void:
	_dispatch({"id": "blockade"})

func _make_peace() -> void:
	_dispatch({"id": "peace"})

func _discover_secret() -> void:
	_dispatch({"id": "secret_discover"})

func _expose_secret() -> void:
	_dispatch({"id": "secret_expose"})

const UndertakingPanel = preload("res://scripts/UndertakingPanel.gd")
var chronicle_layer: Control
var chronicle_body: VBoxContainer
var _chronicle_span: int = 60

func is_coastal_province(province_id: String) -> bool:
	if game == null:
		return false
	return game.is_coastal(province_id)

func _fleet_at(province_id: String) -> Dictionary:
	if game == null:
		return {}
	for h in game.houses:
		for fleet in h.get("fleets", []):
			if str(fleet.get("station", "")) == province_id:
				return fleet
	return {}

func _fleet_tokens(fleet: Dictionary) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(38, 38)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = TOKENS.get("unit_fleet")
	icon.tooltip_text = "Flotte"
	row.add_child(icon)
	row.add_child(_label("%d Schiffe" % int(fleet.get("ships", 0)), 10, INK_SOFT))
	return row

func _army_tokens(strength: int, house_index: int = -1) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var comp: Dictionary = game.army_composition(strength,house_index)
	for entry in [["levy", "Fußvolk"], ["archer", "Bogenschützen"], ["knight", "Reiterei"], ["siege", "Belagerung"]]:
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 1)
		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(38, 38)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture = load("res://assets/ui/tokens/unit_%s.png" % str(entry[0]))
		icon.tooltip_text = str(entry[1])
		cell.add_child(icon)
		cell.add_child(_label("%s %d" % [str(entry[1]), int(comp[entry[0]])], 10, INK_SOFT))
		row.add_child(cell)
	return row

func _show_chronicle() -> void:
	if chronicle_layer == null:
		_build_chronicle_layer()
	_fill_chronicle()
	chronicle_layer.visible = true
	kernel.push_modal("chronik")

func _focus_undertaking(province_id: String, mode: String) -> void:
	if game==null or game.province(province_id).is_empty(): return
	_hide_chronicle()
	_set_map_mode(mode)
	_on_province_selected(province_id)
	map_view.center_on(map_view._label_point(game.province(province_id)))

func _hide_chronicle() -> void:
	kernel.pop_modal("chronik")
	if chronicle_layer != null:
		chronicle_layer.visible = false

func _build_chronicle_layer() -> void:
	chronicle_layer = Control.new()
	chronicle_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	chronicle_layer.visible = false
	chronicle_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(chronicle_layer)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.03, 0.02, 0.74)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	chronicle_layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	chronicle_layer.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(820, 680)
	card.add_theme_stylebox_override("panel", _card_style(16))
	center.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	var title := _label("Chronik", 24, INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(_button("Schließen", _hide_chronicle, ""))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(764, 590)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	chronicle_body = VBoxContainer.new()
	chronicle_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chronicle_body.add_theme_constant_override("separation", 6)
	scroll.add_child(chronicle_body)

func _chronicle_span_name(span: int) -> String:
	match span:
		12:
			return "12 Monate"
		60:
			return "5 Jahre"
		240:
			return "20 Jahre"
	return "gesamter Verlauf"

func _set_chronicle_span(span: int) -> void:
	_chronicle_span = span
	_fill_chronicle()

func _slice_history(raw: Array, span: int) -> Array:
	if raw == null or raw.is_empty():
		return []
	if span <= 0:
		return raw.duplicate()
	var last_t: int = int(raw[raw.size() - 1].get("t", 0))
	var out: Array = []
	for e in raw:
		if int(e.get("t", 0)) > last_t - span:
			out.append(e)
	return out

func _comparison_points(span: int) -> Dictionary:
	var series: Array = []
	var points: Array = []
	var latest: Array = []
	var hh: Array = game.house_history
	# Der Vergleich übernimmt exakt die Monatspunkte der eigenen Graphen.
	var own: Array = _slice_history(game.history, span)
	for i in game.houses.size():
		series.append([str(i), game.houses[i]["color"], ""])
		latest.append({})
	var last_t: int = 0
	if not own.is_empty():
		last_t = int(own[own.size() - 1].get("t", 0))
	else:
		for i in game.houses.size():
			var series_data: Array = hh[i] if i < hh.size() else []
			if not series_data.is_empty():
				last_t = maxi(last_t, int(series_data[series_data.size() - 1].get("t", 0)))
	# Jede Hausreihe wird am selben Zeitachsenpunkt abgetastet (letzter Wert
	# bis dahin), damit alle Reihen dieselbe Punktzahl und X-Skala besitzen.
	var cursors: Array = []
	cursors.resize(game.houses.size())
	cursors.fill(0)
	for e in own:
		var t: int = int(e.get("t", 0))
		var point: Dictionary = {"t": t}
		for i in game.houses.size():
			var series_data: Array = hh[i] if i < hh.size() else []
			var c: int = int(cursors[i])
			while c + 1 < series_data.size() and int(series_data[c + 1].get("t", 0)) <= t:
				c += 1
			cursors[i] = c
			if c < series_data.size() and int(series_data[c].get("t", 0)) <= t:
				point[str(i)] = int(series_data[c].get("gold", 0))
			else:
				point[str(i)] = 0
		points.append(point)
	for i in game.houses.size():
		var series_data: Array = hh[i] if i < hh.size() else []
		var sample: Dictionary = {}
		for j in range(series_data.size() - 1, -1, -1):
			if int(series_data[j].get("t", 0)) <= last_t:
				sample = series_data[j]
				break
		if sample.is_empty() and not series_data.is_empty():
			sample = series_data[series_data.size() - 1]
		if sample.is_empty():
			var h: Dictionary = game.houses[i]
			var troops := 0
			for a in h.get("armies", []):
				troops += int(a.get("strength", 0))
			latest[i] = {
				"t": last_t,
				"gold": int(h["gold"]),
				"prestige": int(h["prestige"]),
				"army": troops,
			}
		else:
			latest[i] = {
				"t": int(sample.get("t", last_t)),
				"gold": int(sample.get("gold", 0)),
				"prestige": int(sample.get("prestige", 0)),
				"army": int(sample.get("army", 0)),
			}
	return {"series": series, "points": points, "latest": latest}

func _chronicle_ranking(cmp: Dictionary) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.name = "HausRangliste"
	box.add_theme_constant_override("separation", 2)
	box.add_child(_label("Rangliste am Fensterende", 11, INK_SOFT))
	var latest: Array = cmp.get("latest", [])
	var rows: Array = []
	for i in game.houses.size():
		var stat: Dictionary = latest[i] if i < latest.size() else {}
		rows.append([int(stat.get("gold", game.houses[i]["gold"])), i, stat])
	rows.sort_custom(_sort_rank_rows)
	for row in rows:
		var i: int = int(row[1])
		var stat: Dictionary = row[2]
		var hh: Dictionary = game.houses[i]
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 6)
		var swatch := ColorRect.new()
		swatch.custom_minimum_size = Vector2(12, 12)
		swatch.color = hh["color"]
		line.add_child(swatch)
		line.add_child(_label("%s: %d Gold · %d Prestige · %d Truppen" % [
			str(hh["name"]), int(stat.get("gold", 0)), int(stat.get("prestige", 0)), int(stat.get("army", 0))
		], 11, INK_SOFT))
		box.add_child(line)
	return box

func _sort_rank_rows(a: Array, b: Array) -> bool:
	if int(a[0]) == int(b[0]):
		return int(a[1]) < int(b[1])
	return int(a[0]) > int(b[0])

func _fill_chronicle() -> void:
	if game == null or chronicle_body == null:
		return
	for c in chronicle_body.get_children():
		chronicle_body.remove_child(c)
		c.queue_free()
	var h: Dictionary = game.house()
	chronicle_body.add_child(_label("%s · %s" % [str(h["name"]), str(ViewModelBuilder.refresh(game, selected)["date"])], 15, INK_SOFT))
	var undertakings := UndertakingPanel.new()
	undertakings.configure(self)
	chronicle_body.add_child(undertakings)

	var filters := HBoxContainer.new()
	filters.add_theme_constant_override("separation", 6)
	filters.add_child(_label("Zeitraum", 12, INK_SOFT))
	for entry in [[12, "12 Monate"], [60, "5 Jahre"], [240, "20 Jahre"], [0, "Alles"]]:
		var b := _button(str(entry[1]), Callable(self, "_set_chronicle_span").bind(int(entry[0])), "")
		b.custom_minimum_size = Vector2(88, 32)
		b.add_theme_font_size_override("font_size", 12)
		if int(entry[0]) == _chronicle_span:
			b.modulate = Color(1.0, 0.85, 0.42)
		filters.add_child(b)
	chronicle_body.add_child(filters)

	var span_label := _chronicle_span_name(_chronicle_span)
	var hist: Array = _slice_history(game.history, _chronicle_span)
	if hist.size() < 2:
		chronicle_body.add_child(_label("Noch kein Verlauf — einige Monate vergehen lassen.", 12, INK_SOFT))
	else:
		var chart_script = load("res://scripts/ChronicleChart.gd")
		chronicle_body.add_child(chart_script.new("Gold & Prestige · %s" % span_label, [["gold", Color(0.87, 0.69, 0.26), "Gold"], ["prestige", Color(0.38, 0.62, 0.88), "Prestige"]], hist, 734, 132))
		chronicle_body.add_child(chart_script.new("Macht & Legitimität · %s" % span_label, [["army", Color(0.72, 0.30, 0.24), "Truppen"], ["legitimacy", Color(0.34, 0.60, 0.34), "Legit."]], hist, 734, 132))

	chronicle_body.add_child(_label("Vergleich der Häuser — Gold · %s" % span_label, 17, INK))
	var cmp: Dictionary = _comparison_points(_chronicle_span)
	if (cmp["points"] as Array).size() < 2:
		chronicle_body.add_child(_label("Vergleich braucht mindestens zwei Monatspunkte — Rangliste zeigt den letzten Stand.", 12, INK_SOFT))
	else:
		var chart_script = load("res://scripts/ChronicleChart.gd")
		chronicle_body.add_child(chart_script.new("Gold je Haus · %s" % span_label, cmp["series"], cmp["points"], 734, 150, false))
	chronicle_body.add_child(_chronicle_ranking(cmp))

	chronicle_body.add_child(_label("Geschichte", 17, INK))
	var lines: Array = game.log_lines
	var from: int = maxi(0, lines.size() - 8)
	for i in range(from, lines.size()):
		chronicle_body.add_child(_label(str(lines[i]), 12, INK_SOFT))
	chronicle_body.add_child(HSeparator.new())
	chronicle_body.add_child(_label("Reich & Wirtschaft", 17, INK))
	chronicle_body.add_child(_label("Gold %d · Steuersatz %d/2 · Legitimität %d/100" % [int(h["gold"]), int(h["laws"]["tax"]), int(h["legitimacy"])], 12, INK_SOFT))
	chronicle_body.add_child(_button("Herrschaft verwalten", func(): _hide_chronicle(); _show_rule(), ""))
	chronicle_body.add_child(_button("Provinzverwaltung öffnen", _open_province_management, ""))
	chronicle_body.add_child(_button("Feldarmee auf der Karte", func(): _hide_chronicle(); _focus_field_army(), ""))

func _apply_event_art(art_key: String) -> void:
	var tex = EVENT_ARTS.get(art_key) if art_key != "" else null
	event_art.texture = tex
	event_art.visible = tex != null
	if event_art_fallback != null:
		event_art_fallback.visible = tex == null

func _show_event(play_sound: bool = true) -> void:
	var focus_index := -1
	var focused := get_viewport().gui_get_focus_owner()
	if focused is Button and focused.get_parent() != null and focused.get_parent().get_parent() == event_buttons:
		focus_index = focused.get_parent().get_index()
	var vm: Dictionary = ViewModelBuilder.event(game)
	event_layer.set_meta("event_view", vm)
	event_title.text = str(vm["title"])
	event_text.text = str(vm["text"])
	var outline := Color(1, 1, 1, 0.95) if ModernInterfaceScript.is_light() else Color(0.015, 0.035, 0.05, 0.95)
	event_title.add_theme_color_override("font_outline_color", outline)
	event_text.add_theme_color_override("font_outline_color", outline)
	var art_key: String = str(vm.get("art", ""))
	if art_key.is_empty():
		art_key = str(EVENT_ART_KEYS.get(str(vm.get("id", "")), ""))
	_apply_event_art(art_key)
	for c in event_buttons.get_children():
		event_buttons.remove_child(c)
		c.queue_free()
	var options: Array = vm["options"]
	var tags := RegEx.new()
	tags.compile("\\[[^\\]]*\\]")
	for i in options.size():
		var opt: Dictionary = options[i]
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 1)
		var label := str(opt["label"])
		var cut := label.find("  (")
		if cut > 0:
			label = label.substr(0, cut)
		var effects: String = tags.sub(str(opt["chips"]), "", true)
		var choose := _button("", Callable(self, "_choose").bind(i), "")
		choose.accessibility_name = label + (" — " + effects if effects != "" else "")
		var reason: String = str(opt.get("reason", ""))
		choose.disabled = not bool(opt.get("enabled", true))
		if not reason.is_empty():
			choose.accessibility_name += " — " + reason
		choose.tooltip_text = choose.accessibility_name
		choose.custom_minimum_size = Vector2(0, 64 * ModernInterfaceScript.text_scale)
		choose.set_meta("rich_choice", true)
		# Ein gemeinsamer Trefferbereich mit zugänglichem Namen und farbigen Werten.
		for role in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
			choose.add_theme_color_override(role, Color.TRANSPARENT)
		var inset := MarginContainer.new()
		inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inset.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		for edge in ["left", "right", "top", "bottom"]:
			inset.add_theme_constant_override("margin_" + edge, 8)
		choose.add_child(inset)
		var content := VBoxContainer.new()
		content.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.alignment = BoxContainer.ALIGNMENT_CENTER
		content.add_theme_constant_override("separation", 2)
		inset.add_child(content)
		var action_title := _label(label, 16, INK)
		action_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		action_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		content.add_child(action_title)
		var effect_values := RichTextLabel.new()
		effect_values.bbcode_enabled = true
		effect_values.fit_content = true
		effect_values.scroll_active = false
		effect_values.mouse_filter = Control.MOUSE_FILTER_IGNORE
		effect_values.set_meta("atlas_effect_source", str(opt["chips"]))
		effect_values.add_theme_font_size_override("normal_font_size", int(round(14 * ModernInterfaceScript.text_scale)))
		effect_values.add_theme_font_size_override("bold_font_size", int(round(14 * ModernInterfaceScript.text_scale)))
		effect_values.text = "[center]" + ModernInterfaceScript.effect_markup(str(opt["chips"])) + "[/center]"
		content.add_child(effect_values)
		row.add_child(choose)
		event_buttons.add_child(row)
	if bool(vm.get("decline_enabled", false)):
		var row := VBoxContainer.new()
		var decline := _button("Derzeit ablehnen · ohne Unterstützung", Callable(self, "_decline_event"), "")
		decline.custom_minimum_size = Vector2(0, 48 * ModernInterfaceScript.text_scale)
		decline.accessibility_name = "Derzeit ablehnen · ohne Unterstützung und ohne Belohnung"
		decline.tooltip_text = decline.accessibility_name
		row.add_child(decline)
		event_buttons.add_child(row)
	kernel.push_modal("event")
	event_layer.visible = true
	if has_meta("modern_interface"):
		get_meta("modern_interface")._scale_text(event_layer)
		get_meta("modern_interface")._fit_dialogs()
		get_meta("modern_interface").call_deferred("_fit_dialogs")
	if focus_index >= 0:
		var rows := event_buttons.get_children()
		var next_focus: Button = rows[focus_index].get_child(0) if focus_index < rows.size() else null
		if next_focus == null or next_focus.disabled:
			for row in rows:
				if not row.get_child(0).disabled:
					next_focus = row.get_child(0)
					break
		if next_focus != null and not next_focus.disabled:
			next_focus.grab_focus()
	if play_sound:
		_play_open()

# --- Zeitlauf ------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		var top: String = kernel.top_modal()
		if top == "historical_field_start" and is_instance_valid(historical_field_start):
			historical_field_start.request_back()
			get_viewport().set_input_as_handled()
			return
		if top == "house_designer":
			var designer = lan_menu.designer if lan_menu != null and is_instance_valid(lan_menu.designer) else get_meta("singleplayer_designer",null)
			if is_instance_valid(designer): designer.cancel()
			get_viewport().set_input_as_handled()
			return
		if top == "lan":
			lan_menu.hide_menu()
			get_viewport().set_input_as_handled()
			return
		if top == "game" and has_meta("modern_interface") and get_meta("modern_interface").map_focus:
			get_meta("modern_interface").set_map_focus(false)
			get_viewport().set_input_as_handled()
			return
		if top == "infrastructure":
			_hide_infrastructure()
			get_viewport().set_input_as_handled()
			return
		if top == "game" and selected != "":
			selected = ""
			if map_view != null:
				map_view.select("")
			refresh()
			get_viewport().set_input_as_handled()
			return
		if top == "optionen":
			_hide_options()
			get_viewport().set_input_as_handled()
			return
		if top == "quit_confirm":
			_hide_quit()
			get_viewport().set_input_as_handled()
			return
		if top == "hof":
			_hide_court()
			get_viewport().set_input_as_handled()
			return
		if top == "glaube":
			_hide_faith()
			get_viewport().set_input_as_handled()
			return
		if top == "herrschaft":
			_hide_rule()
			get_viewport().set_input_as_handled()
			return
		if top == "customizer":
			_custom_cancel()
			get_viewport().set_input_as_handled()
			return
		if top == "create":
			_hide_create()
			get_viewport().set_input_as_handled()
			return
		if top == "new_game":
			_hide_newgame()
			get_viewport().set_input_as_handled()
			return
	if event is InputEventKey and event.pressed and event.keycode == KEY_F11:
		settings["window_mode"] = 0 if int(settings["window_mode"]) == 1 else 1
		_apply_display_settings(true)
		_save_settings()
		_refresh_options()
		return
	if event is InputEventKey and event.pressed and not event.echo and game != null and kernel.top_modal() == "game" and not _text_input_active():
		var handled := true
		match event.keycode:
			KEY_1:
				_set_map_mode("political")
			KEY_2:
				_set_map_mode("terrain")
			KEY_3:
				_set_map_mode("titles")
			KEY_4:
				_set_map_mode("economy")
			KEY_5:
				_set_map_mode("war")
			KEY_6:
				_set_map_mode("war")
			KEY_M:
				var modes: Array = MapViewScript.MAP_MODES
				var idx: int = modes.find(str(map_view.map_mode))
				_set_map_mode(str(modes[(idx + 1) % modes.size()]))
			KEY_0:
				map_view.reset_view()
			KEY_EQUAL, KEY_PLUS:
				map_view.zoom_by(1.18)
			KEY_MINUS:
				map_view.zoom_by(0.85)
			KEY_H:
				_toggle_side_panel()
			KEY_L:
				_toggle_map_legend()
			_:
				handled = false
		if handled:
			get_viewport().set_input_as_handled()

func _text_input_active() -> bool:
	var focus := get_viewport().gui_get_focus_owner()
	return focus is LineEdit or focus is TextEdit

func _process(delta: float) -> void:
	if _lan_active():
		return
	if game == null or game.game_over:
		return
	if game.pending_event != null and bool(settings["pause_events"]):
		return
	if game.speed <= 0:
		return
	accum += delta
	var interval: float = [0.0, 1.4, 0.8, 0.35][clampi(game.speed, 0, 3)]
	if accum >= interval:
		accum = 0.0
		game.advance_month()
		if game.calendar_index() >= 50399 and not game.campaign_sandbox:
			_show_infrastructure()
		if bool(settings["autosave"]) and game.month == 1:
			_write_save()
		refresh()
