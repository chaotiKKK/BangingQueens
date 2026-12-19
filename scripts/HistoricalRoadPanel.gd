extends VBoxContainer
## Der Reiter zeigt genau die Verbindung des ausgewählten Felds.

signal closed
signal research_requested
signal construction_requested(target: String)
signal upgrade_requested(target: String)

const Fields = preload("res://scripts/HistoricalFields.gd")
const UI = preload("res://scripts/ModernInterface.gd")

var rules: Fields
var _source: Label
var _detail: Label
var _destination: OptionButton
var _research: Button
var _build: Button
var _upgrade: Button
var _close: Button

func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 7)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 7)
	scroll.add_child(content)
	content.add_child(_label("Wegenetz", 19))
	_source = _label("", 14)
	content.add_child(_source)
	var record := PanelContainer.new()
	record.add_theme_stylebox_override("panel", UI.surface(Color("3c3429"), 8))
	content.add_child(record)
	_detail = _label("", 13)
	record.add_child(_detail)
	_destination = OptionButton.new()
	_destination.accessibility_name = "Zielfeld der Straße"
	_destination.custom_minimum_size.y = 44
	_destination.add_theme_font_size_override("font_size", roundi(14 * UI.text_scale))
	_destination.item_selected.connect(func(_index): _preview())
	add_child(_destination)
	_research = _button("Wegebau erforschen · %d" % Fields.Roads.RESEARCH_FEE, research_requested.emit)
	add_child(_research)
	_build = _button("Straße bauen · %d" % Fields.Roads.COST, func(): construction_requested.emit(_target()))
	add_child(_build)
	_upgrade = _button("Verbindung ausbauen", func(): upgrade_requested.emit(_target()))
	add_child(_upgrade)
	_close = _button("Zur Feldübersicht", closed.emit)
	add_child(_close)

func open(world: Fields) -> void:
	rules = world
	show()
	refresh()
	_close.grab_focus()

func refresh() -> void:
	if rules == null:
		return
	var previous := _target()
	_destination.clear()
	var neighbors := rules.road_destinations(rules.selected)
	for id in neighbors:
		_destination.add_item(_field_name(id))
		_destination.set_item_metadata(_destination.item_count - 1, id)
	var index := neighbors.find(previous)
	if not neighbors.is_empty():
		_destination.select(maxi(0, index))
	_destination.visible = not neighbors.is_empty()
	var trained := rules.unlocked.has("roads")
	var owns: bool = rules.fields[rules.selected].owner == rules.player
	_research.visible = owns and not trained
	_research.disabled = rules.materials < Fields.Roads.RESEARCH_FEE or rules.campaign_complete()
	_source.text = "Startfeld %s" % _field_name(rules.selected)
	_preview()

func _target() -> String:
	return str(_destination.get_item_metadata(_destination.selected)) if _destination.selected >= 0 else ""

func _preview() -> void:
	var quote := rules.road_preview(rules.selected, _target())
	var existing: Dictionary = quote.get("existing", {})
	var upgrade := rules.road_upgrade_preview(rules.selected, _target())
	var lines: PackedStringArray = []
	if not existing.is_empty() and int(existing.due) > 0:
		lines.append("Im Bau · noch %d Monate" % (int(existing.due) - rules.month))
		lines.append("Fertigstellung %s" % Fields.Calendar.format_index(int(existing.due) - 1))
	elif not existing.is_empty():
		var level := int(existing.get("surface", 0))
		lines.append("Fertig · %s in Betrieb" % Fields.Roads.LEVELS[level].name)
		if existing.has("work_due"):
			lines.append("%s im Bau · noch %d Mon." % [Fields.Roads.LEVELS[level + 1].name, int(existing.work_due) - rules.month])
		elif upgrade.has("name"):
			lines.append("%s · %d Werkstoffe · %d Monate" % [upgrade.name, upgrade.cost, upgrade.months])
			if not upgrade.ok:
				lines.append(upgrade.reason)
	else:
		lines.append("%d Werkstoffe · %d Monate Bauzeit" % [Fields.Roads.COST, Fields.Roads.MONTHS])
		if not quote.ok:
			lines.append(str(quote.reason))
	var supply := rules.road_supply(rules.selected)
	if supply > 0:
		lines.append("+%d Versorgung für Gefechte ab diesem Feld" % supply)
	elif not existing.is_empty() and int(existing.due) == 0:
		lines.append("Ein Speicher an der eigenen Verbindung liefert Nachschub.")
	_detail.text = "\n".join(lines)
	_build.visible = not _target().is_empty() and rules.unlocked.has("roads") and existing.is_empty()
	_build.disabled = not quote.ok
	_upgrade.visible = upgrade.has("name") and not existing.has("work_due")
	_upgrade.disabled = not upgrade.ok

func _field_name(id: String) -> String:
	var field: Dictionary = rules.fields[id]
	var place := rules.site_by_id(field.owner)
	if not place.is_empty() and place.field == id:
		return str(place.name)
	return "%s · %s" % [id, Fields.TRAITS[int(field.trait)]]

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
	button.add_theme_color_override("font_color", UI.readable(Color("fff6df")))
	button.pressed.connect(callback)
	return button
