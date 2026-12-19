extends VBoxContainer
## Datumswahl und Fortschritt auf der Feldkarte.

signal closed
signal start_requested(destination: int, pause_events: bool)
signal pause_requested

const Clock = preload("res://scripts/HistoricalFieldTime.gd")
const World = Clock.World
const UI = preload("res://scripts/ModernInterface.gd")
const PRESETS := [12, 120, 1200, 0]
const REASONS := {
	"manual": "Zeitlauf angehalten.",
	"target": "Zieldatum erreicht.",
	"new_demand": "Eine neue Grenzforderung wartet.",
	"due_demand": "Kläre die fällige Grenzforderung.",
	"succession": "Wähle die nächste Herrschaft.",
	"event": "Ein Ereignis wartet auf deine Entscheidung.",
	"research": "Deine Forschung ist abgeschlossen.",
	"works": "Deine Baustelle ist fertig.",
	"court": "Der Hofauftrag ist beendet.",
	"battle": "Das Gefecht hält den Zeitlauf an.",
	"end": "Ende der Kampagne erreicht.",
	"defeated": "Dein Haus hat sein letztes Feld verloren.",
	"unavailable": "Der Zeitlauf ist in dieser Lage gesperrt.",
}

var rules: World
var clock: Clock
var _span: OptionButton
var _date_inputs: VBoxContainer
var _year: SpinBox
var _era: OptionButton
var _month: OptionButton
var _event_pause: Button
var _summary: Label
var _result: Label
var _progress: ProgressBar
var _run: Button
var _close: Button

func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 7)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 7)
	scroll.add_child(content)
	content.add_child(_label("Zeitlauf", 19))
	_summary = _label("", 14)
	content.add_child(_summary)
	_span = _option("Zeitraum", ["1 Jahr", "10 Jahre", "100 Jahre", "Genaues Datum"])
	_span.item_selected.connect(func(_index): refresh())
	content.add_child(_span)
	_date_inputs = VBoxContainer.new()
	_date_inputs.add_theme_constant_override("separation", 6)
	content.add_child(_date_inputs)
	_month = _option("Zielmonat", World.Calendar.MONTH_NAMES)
	_month.item_selected.connect(func(_index): refresh())
	_date_inputs.add_child(_month)
	_year = SpinBox.new()
	_year.min_value = 1
	_year.max_value = 2000
	_year.custom_minimum_size.y = 44
	_year.accessibility_name = "Zieljahr"
	_year.get_line_edit().max_length = 4
	_year.get_line_edit().add_theme_font_size_override("font_size", _pixels(14))
	_year.value_changed.connect(func(_value): refresh())
	_date_inputs.add_child(_year)
	_era = _option("Zeitrechnung", ["v. Chr.", "n. Chr."])
	_era.item_selected.connect(func(index):
		_year.max_value = 2000 if index == 0 else 2200
		refresh())
	_date_inputs.add_child(_era)
	_date_inputs.hide()
	_progress = ProgressBar.new()
	_progress.show_percentage = false
	_progress.custom_minimum_size.y = 8
	_progress.add_theme_stylebox_override("background", UI.surface(Color("342925"), 4))
	var fill := StyleBoxFlat.new()
	fill.bg_color = UI.readable(Color("afcdb0"))
	fill.set_corner_radius_all(4)
	_progress.add_theme_stylebox_override("fill", fill)
	content.add_child(_progress)
	_result = _label("", 13)
	content.add_child(_result)
	_event_pause = _button("Ereignispause an", func(): refresh())
	_event_pause.toggle_mode = true
	_event_pause.set_pressed_no_signal(true)
	_event_pause.tooltip_text = "Hält auch bei Ereignissen an, über die du freiwillig entscheiden kannst."
	add_child(_event_pause)
	_run = _button("Zeitlauf starten", _activate)
	add_child(_run)
	_close = _button("Zur Feldübersicht", closed.emit)
	add_child(_close)

func open(world: World, controller: Clock) -> void:
	if rules == null or clock != controller:
		var date := World.Calendar.from_index(world.month - 1)
		_era.select(0 if date.year < 0 else 1)
		_year.max_value = 2000 if date.year < 0 else 2200
		_year.set_value_no_signal(absi(int(date.year)))
		_month.select(int(date.month) - 1)
		_span.select(0)
	rules = world
	clock = controller
	show()
	refresh()
	_close.grab_focus()

func destination() -> int:
	var preset: int = PRESETS[_span.selected]
	if preset > 0:
		return mini(rules.month + preset, World.Calendar.LAST_MONTH + 1)
	var year := int(_year.value) * (-1 if _era.selected == 0 else 1)
	return World.Calendar.to_index(year, _month.selected + 1) + 1

func refresh() -> void:
	if rules == null:
		return
	var selected := destination()
	var target := clock.target if clock.running else selected
	var target_caption := "Nächstes Ziel" if not clock.running and clock.advanced > 0 else "Ziel"
	_summary.text = "Heute · %s\n%s · %s" % [rules.date_text(), target_caption, World.Calendar.format_index(target - 1)]
	_date_inputs.visible = PRESETS[_span.selected] == 0
	_span.disabled = clock.running
	_year.editable = not clock.running
	_month.disabled = clock.running
	_era.disabled = clock.running
	_event_pause.disabled = clock.running
	_event_pause.text = "Ereignispause an" if _event_pause.button_pressed else "Ereignispause aus"
	_progress.visible = clock.target > clock.began
	_progress.max_value = maxi(1, clock.target - clock.began)
	_progress.set_value_no_signal(clock.advanced)
	_result.visible = clock.running or not clock.reason.is_empty() or selected <= rules.month
	_result.text = "Fortschritt · %d von %d Monaten" % [clock.advanced, clock.target - clock.began] if clock.running else str(REASONS.get(clock.reason, "Wähle ein zukünftiges Datum."))
	if not clock.running and clock.advanced > 0:
		_result.text += "\n%d Monate im letzten Lauf" % clock.advanced
	_run.text = "Zeit anhalten" if clock.running else "Zeitlauf starten"
	_run.disabled = not clock.running and (selected <= rules.month or rules.is_defeated() or rules.campaign_complete())

func _activate() -> void:
	if clock.running:
		pause_requested.emit()
	else:
		start_requested.emit(destination(), _event_pause.button_pressed)

static func _option(title: String, values: Array) -> OptionButton:
	var option := OptionButton.new()
	option.custom_minimum_size.y = 44
	option.accessibility_name = title
	option.add_theme_font_size_override("font_size", _pixels(14))
	for caption: String in values:
		option.add_item(caption)
	return option

static func _pixels(base: int) -> int:
	return roundi(base * UI.text_scale)

static func _label(caption: String, pixels: int) -> Label:
	var label := Label.new()
	label.text = caption
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", _pixels(pixels))
	label.add_theme_color_override("font_color", UI.readable(Color("fff6df")))
	return label

static func _button(caption: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 44
	button.add_theme_font_size_override("font_size", _pixels(14))
	button.pressed.connect(callback)
	return button
