extends VBoxContainer
## Bebilderte Entscheidung mit festen Tasten neben der Feldkarte.

signal closed
signal chosen(id: String, index: int)
signal locate(target: String)

const Fields = preload("res://scripts/HistoricalFields.gd")
const UI = preload("res://scripts/ModernInterface.gd")
const ART := {
	"harvest": "event_harvest.png", "merchant": "event_merchant.png", "tithe": "event_tithe.png",
	"battle": "event_battle.png", "fever": "event_fever.png", "reception": "event_court_reception.png",
}

var rules: Fields
var _heading: Label
var _picture: TextureRect
var _story: Label
var _target: Label
var _actions: Array[Button] = []
var _action_names: Array[Label] = []
var _effects: Array[Label] = []
var _costs: Array[Label] = []
var _location: Button
var _back: Button
var _art_key := ""

func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 6)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 6)
	scroll.add_child(content)
	_heading = _label(18)
	content.add_child(_heading)
	_picture = TextureRect.new()
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_picture.custom_minimum_size.y = 80 if UI.text_scale >= 1.5 else 126
	_picture.clip_contents = true
	content.add_child(_picture)
	_target = _label(12)
	content.add_child(_target)
	_story = _label(13)
	content.add_child(_story)

	for index in 2:
		var action := _button("", _submit.bind(index))
		action.custom_minimum_size.y = maxi(52, roundi(43 * UI.text_scale))
		action.clip_contents = true
		add_child(action)
		_actions.append(action)
		var box := VBoxContainer.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_theme_constant_override("separation", 1)
		box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		box.offset_left = 8
		box.offset_top = 4
		box.offset_right = -8
		box.offset_bottom = -4
		action.add_child(box)
		var title := _label(13)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(title)
		_action_names.append(title)
		var effects := HBoxContainer.new()
		effects.alignment = BoxContainer.ALIGNMENT_CENTER
		effects.mouse_filter = Control.MOUSE_FILTER_IGNORE
		effects.add_theme_constant_override("separation", 10)
		box.add_child(effects)
		var stock := _label(10)
		stock.autowrap_mode = TextServer.AUTOWRAP_OFF
		effects.add_child(stock)
		_costs.append(stock)
		var extra := _label(10)
		extra.autowrap_mode = TextServer.AUTOWRAP_OFF
		effects.add_child(extra)
		_effects.append(extra)
	var navigation := HBoxContainer.new()
	navigation.add_theme_constant_override("separation", 6)
	add_child(navigation)
	_location = _button("Zum Feld", func(): locate.emit(str(rules.pending_event().get("target", ""))))
	_location.accessibility_name = "Zum Ereignisfeld"
	_location.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	navigation.add_child(_location)
	_back = _button("Übersicht", closed.emit)
	_back.accessibility_name = "Zur Feldübersicht"
	_back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	navigation.add_child(_back)

func open(world: Fields) -> void:
	rules = world
	show()
	refresh()
	_back.grab_focus()

func refresh() -> void:
	var entry := rules.pending_event()
	if entry.is_empty():
		return
	var story: Dictionary = Fields.Events.STORIES[entry.id]
	_heading.text = story.title
	_story.text = story.text
	_target.text = "Feld %s · Entscheidung bis %s" % [entry.target,
		Fields.Calendar.format_index(int(entry.opened) + Fields.Events.LIFETIME - 2)]
	if _art_key != story.art:
		_art_key = story.art
		_picture.texture = load("res://assets/ui/events/" + ART[_art_key])
	for index in _actions.size():
		var choice := rules.event_choice(index)
		var stock := int(choice.get("stock", 0))
		var extra := int(choice.get("supply", 0))
		var result := effect_text(choice)
		_action_names[index].text = str(choice.label)
		_costs[index].text = "%s Werkstoffe" % _signed(stock) if stock != 0 else ""
		_costs[index].visible = stock != 0
		_costs[index].add_theme_color_override("font_color", _effect_color(stock))
		_effects[index].text = result if stock == 0 else _benefit(choice)
		_effects[index].visible = not _effects[index].text.is_empty()
		_effects[index].add_theme_color_override("font_color", _effect_color(extra if extra != 0 else (1 if choice.has("recover") or choice.has("accelerate") else 0)))
		var minimum := 18.0
		for value in [_costs[index], _effects[index]]:
			if value.visible:
				minimum += value.get_combined_minimum_size().x
		if _costs[index].visible and _effects[index].visible:
			minimum += 10
		_actions[index].custom_minimum_size.x = ceilf(minimum)
		_actions[index].accessibility_name = "%s. %s" % [choice.label, result]
		_actions[index].tooltip_text = result if choice.ok else "Für diese Entscheidung fehlen Werkstoffe."
		_actions[index].disabled = not choice.ok
		_action_names[index].modulate.a = 1.0 if choice.ok else 0.60

func _submit(index: int) -> void:
	chosen.emit(str(rules.pending_event().get("id", "")), index)

static func effect_text(choice: Dictionary) -> String:
	var segments: PackedStringArray = []
	var stock := int(choice.get("stock", 0))
	if stock != 0:
		segments.append("%s Werkstoffe" % _signed(stock))
	var effect := _benefit(choice)
	if not effect.is_empty():
		segments.append(effect)
	return "Plan bleibt bestehen" if segments.is_empty() else " · ".join(segments)

static func _benefit(choice: Dictionary) -> String:
	if choice.has("supply"):
		return "%s Versorgung" % _signed(int(choice.supply))
	if choice.has("recover"):
		return "Bis zu %d Rückkehrer" % choice.recover
	if choice.get("accelerate", false):
		return "−1 Monat Bauzeit"
	return ""

static func _signed(value: int) -> String:
	return ("+" if value >= 0 else "−") + str(absi(value))

static func _effect_color(value: int) -> Color:
	if UI.is_light():
		return Color("195826") if value > 0 else (Color("8e2720") if value < 0 else Color("604508"))
	return Color("a8efb0") if value > 0 else (Color("ffaea0") if value < 0 else Color("f6db92"))

static func _label(pixels: int) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", roundi(pixels * UI.text_scale))
	label.add_theme_color_override("font_color", UI.readable(Color("fff6df")))
	return label

static func _button(caption: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 44
	button.add_theme_font_size_override("font_size", roundi(14 * UI.text_scale))
	button.add_theme_color_override("font_color", UI.readable(Color("fff6df")))
	button.pressed.connect(callback)
	return button
