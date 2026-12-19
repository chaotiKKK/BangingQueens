extends VBoxContainer
## Forschungsauftrag und die daraus verfügbaren Bauweisen.

signal closed
signal research_requested(kind: String)

const World = preload("res://scripts/HistoricalFields.gd")
const UI = preload("res://scripts/ModernInterface.gd")

var rules: World
var _selection := "survey"
var _choices := {}
var _summary: Label
var _detail: Label
var _start: Button
var _close: Button

func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 6)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 7)
	scroll.add_child(content)
	content.add_child(_label("Forschung", 19))
	_summary = _label("", 13)
	content.add_child(_summary)
	var group := ButtonGroup.new()
	for kind: String in World.Innovations.PROJECTS:
		var choice := _button(World.Innovations.name_of(kind), _choose.bind(kind))
		choice.toggle_mode = true
		choice.button_group = group
		content.add_child(choice)
		_choices[kind] = choice
	var inset := PanelContainer.new()
	inset.add_theme_stylebox_override("panel", UI.surface(Color("4d4434"), 8))
	content.add_child(inset)
	_detail = _label("", 13)
	inset.add_child(_detail)
	_start = _button("Forschung beginnen", func(): research_requested.emit(_selection))
	add_child(_start)
	_close = _button("Zur Feldübersicht", closed.emit)
	add_child(_close)

func open(world: World) -> void:
	rules = world
	var active: Dictionary = rules.innovation_state().active
	if not active.is_empty():
		_selection = active.kind
	show()
	refresh()
	_close.grab_focus()

func _choose(kind: String) -> void:
	_selection = kind
	refresh()

func refresh() -> void:
	var state := rules.innovation_state()
	var active: Dictionary = state.active
	_summary.text = "%d Werkstoffe" % rules.materials
	if not active.is_empty():
		_summary.text += " · %s noch %d Mon." % [World.Innovations.name_of(active.kind), int(active.due) - rules.month]
	for kind: String in _choices:
		var choice: Button = _choices[kind]
		choice.set_pressed_no_signal(kind == _selection)
		choice.text = World.Innovations.name_of(kind) + (" ✓" if kind in state.known else "")
	var spec: Dictionary = World.Innovations.PROJECTS[_selection]
	var preview := rules.innovation_preview(_selection)
	var status: String = preview.reason
	if active.get("kind") == _selection:
		status = "Fertigstellung %s" % World.Calendar.format_index(int(active.due) - 1)
	_detail.text = "%s\n%d Werkstoffe · %d Monate\n%s" % [spec.name, spec.cost, spec.months, spec.effect]
	if not status.is_empty():
		_detail.text += "\n" + status
	_start.disabled = not preview.ok

static func _label(caption: String, pixels: int) -> Label:
	var label := Label.new()
	label.text = caption
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", roundi(pixels * UI.text_scale))
	label.add_theme_color_override("font_color", UI.readable(Color("fff6df")))
	return label

static func _button(caption: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 44
	button.add_theme_font_size_override("font_size", roundi(14 * UI.text_scale))
	button.pressed.connect(callback)
	return button
