extends VBoxContainer
## Hofentscheidungen und Zielfeld bleiben neben der Karte erreichbar.

signal closed
signal dispatch(kind: String)
signal locate(target: String)

const Fields = preload("res://scripts/HistoricalFields.gd")
const UI = preload("res://scripts/ModernInterface.gd")

var rules: Fields
var _view: Label
var _chooser: OptionButton
var _action: Button
var _locate: Button
var _focus_target := ""

func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 8)
	var scroll := ScrollContainer.new()
	scroll.name = "Hofbericht"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 7)
	scroll.add_child(content)
	content.add_child(_label("Aufträge des Hofes", 19))
	var record := PanelContainer.new()
	record.add_theme_stylebox_override("panel", UI.surface(Color("3c3429"), 8))
	content.add_child(record)
	_view = _label("", 13)
	record.add_child(_view)
	_chooser = OptionButton.new()
	_chooser.accessibility_name = "Auftrag des Hofes wählen"
	_chooser.custom_minimum_size.y = 44
	_chooser.add_theme_font_size_override("font_size", roundi(14 * UI.text_scale))
	for kind in Fields.Council.ACTIONS:
		_chooser.add_item(Fields.Council.ACTIONS[kind].name)
		_chooser.set_item_metadata(_chooser.item_count - 1, kind)
	_chooser.select(0)
	_chooser.item_selected.connect(func(_index): refresh())
	add_child(_chooser)
	_action = _button("Auftrag erteilen", func(): dispatch.emit(str(_chooser.get_selected_metadata())))
	add_child(_action)
	_locate = _button("Zum markierten Feld", func(): locate.emit(_focus_target))
	add_child(_locate)
	add_child(_button("Zur Feldübersicht", closed.emit))

func open(world: Fields) -> void:
	rules = world
	show()
	get_node("Hofbericht").set("scroll_vertical", 0)
	refresh()
	_chooser.grab_focus()

func refresh() -> void:
	if rules == null:
		return
	var kind := str(_chooser.get_selected_metadata())
	var choice: Dictionary = Fields.Council.ACTIONS[kind]
	var quote := rules.council_preview(kind, rules.selected)
	var task := rules.council_order()
	var effects := rules.council_effects()
	_action.text = "Auftrag erteilen · %d" % choice.cost
	_action.disabled = not quote.ok
	_chooser.disabled = not task.is_empty()
	_focus_target = ""
	var text: PackedStringArray = []
	if task.is_empty():
		text.append("%s · %s" % [choice.office, choice.name])
		text.append("%d Werkstoffe · %d Monate" % [choice.cost, Fields.Council.MONTHS])
		match kind:
			"guard":
				text.append("+%d Rekruten bei der örtlichen Verteidigung" % Fields.Council.GUARDS)
			"supply":
				text.append("+%d Versorgung aus dem örtlichen Speicher" % Fields.Council.SUPPLY)
			"envoy":
				text.append("Versorgungspakt mit dem ausgewählten Nachbarn")
		var selected: Dictionary = rules.fields[rules.selected]
		if quote.ok:
			text.append("Ziel %s" % _field_title(selected))
		else:
			text.append(str(quote.reason))
	else:
		var name: String = Fields.Council.ACTIONS[task.kind].name
		var date := Fields.Calendar.format_index(int(task.due) - 1)
		text.append("%s unterwegs · %d Monate" % [name, int(task.due) - rules.month])
		text.append("Ziel %s · Abschluss %s" % [_field_title(rules.fields[task.target]), date])
		_focus_target = task.target
	for current in effects:
		var effect: Dictionary = effects[current]
		text.append("%s · %d Monate · %s" % [Fields.Council.ACTIONS[current].name,
			int(effect.until) - rules.month, _field_title(rules.fields[effect.target])])
		if _focus_target.is_empty():
			_focus_target = effect.target
	_view.text = "\n".join(text)
	_locate.visible = not _focus_target.is_empty()

func _field_title(field: Dictionary) -> String:
	if field.owner == rules.player:
		var site := rules.site_by_id(rules.player)
		return site.name if site.field == field.id else str(field.id)
	if not str(field.owner).is_empty():
		var owner := rules.site_by_id(field.owner)
		return str(owner.get("name", field.id))
	return str(field.id)

static func _label(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", roundi(size * UI.text_scale))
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
