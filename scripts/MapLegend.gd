extends PanelContainer
## Legende im Kartenfenster. Der Text bricht um und scrollt innerhalb des Rahmens.

const Ui = preload("res://scripts/ModernInterface.gd")
const EDGE := 12.0
const PADDING := 10.0
const TITLE_FONT := 14
const BODY_FONT := 12

var _scroll := ScrollContainer.new()
var _entries := VBoxContainer.new()

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events = false
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color("151d1aeb")
	frame.border_color = Color("8a7750")
	frame.set_border_width_all(1)
	frame.set_corner_radius_all(5)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		frame.set_content_margin(side, PADDING)
	add_theme_stylebox_override("panel", frame)

	_scroll.name = "LegendScroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.mouse_filter = MOUSE_FILTER_STOP
	_scroll.mouse_force_pass_scroll_events = false
	_scroll.scroll_deadzone = 6
	_scroll.draw_focus_border = true
	_scroll.get_v_scroll_bar().focus_mode = FOCUS_ALL
	_scroll.get_v_scroll_bar().mouse_force_pass_scroll_events = false
	add_child(_scroll)
	_entries.mouse_filter = MOUSE_FILTER_IGNORE
	_entries.size_flags_horizontal = SIZE_EXPAND_FILL
	_entries.add_theme_constant_override("separation", 5)
	_scroll.add_child(_entries)
	_entries.minimum_size_changed.connect(_layout)
	(get_parent() as Control).resized.connect(_layout)

func set_entries(title: String, rows: Array, explanations: Array) -> void:
	for child in _entries.get_children():
		_entries.remove_child(child)
		child.queue_free()
	_entries.add_child(_label("Karte · " + title, TITLE_FONT, Color("f6e9c7")))
	var rule := HSeparator.new()
	rule.mouse_filter = MOUSE_FILTER_IGNORE
	_entries.add_child(rule)
	for row in rows:
		var item := HBoxContainer.new()
		item.mouse_filter = MOUSE_FILTER_IGNORE
		item.add_theme_constant_override("separation", 8)
		_entries.add_child(item)
		var sample := ColorRect.new()
		sample.color = row[1]
		sample.custom_minimum_size = Vector2(23, maxf(2.0, float(row[2])))
		sample.size_flags_vertical = SIZE_SHRINK_CENTER
		sample.mouse_filter = MOUSE_FILTER_IGNORE
		item.add_child(sample)
		item.add_child(_label(str(row[0]), BODY_FONT, Color("fff8e7")))
	for line in explanations:
		_entries.add_child(_label(str(line), BODY_FONT, Color("e3dac5")))
	_scroll.scroll_vertical = 0
	_layout()

func _layout() -> void:
	var canvas := (get_parent() as Control).size
	var text_scale := float(Ui.text_scale)
	var width := minf(294.0 * text_scale, canvas.x * 0.45)
	var height_limit := minf(canvas.y - EDGE * 2.0, maxf(150.0, canvas.y * 0.50))
	var content_height := _entries.get_combined_minimum_size().y + PADDING * 2.0
	size = Vector2(width, minf(content_height, height_limit))
	position = Vector2(EDGE, canvas.y - size.y - EDGE)

static func _label(text: String, base: int, ink: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = SIZE_EXPAND_FILL
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", ink)
	label.add_theme_font_size_override("font_size", roundi(base * Ui.text_scale))
	label.set_meta("atlas_font_size", base)
	return label
