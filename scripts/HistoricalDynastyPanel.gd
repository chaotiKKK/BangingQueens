extends VBoxContainer
## Die Nachfolge bleibt neben der Feldkarte sichtbar.

signal closed
signal proclaimed(route: String)

const Interface = preload("res://scripts/ModernInterface.gd")
const Fields = preload("res://scripts/HistoricalFields.gd")

var portraits: Array = []
var crests: Array = []
var _portrait: TextureRect
var _crest: TextureRect
var _name: Label
var _record: Label
var _progress: ProgressBar
var _choice_details: Label
var _options: Dictionary = {}
var _routes: OptionButton
var _apply: Button
var _scroll: ScrollContainer
var back_button: Button

func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 8)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.follow_focus = true
	add_child(_scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 7)
	_scroll.add_child(content)

	var display := PanelContainer.new()
	display.add_theme_stylebox_override("panel", Interface.surface(Color("3c3429"), 9))
	content.add_child(display)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	display.add_child(row)
	_portrait = _image(Vector2(60, 82))
	row.add_child(_portrait)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(titles)
	_crest = _image(Vector2(24, 29))
	titles.add_child(_crest)
	_name = _label(18, Color("fff6df"))
	titles.add_child(_name)
	_record = _label(13, Color("e6d4b8"))
	content.add_child(_record)
	_progress = ProgressBar.new()
	_progress.show_percentage = false
	_progress.custom_minimum_size.y = 8
	_progress.add_theme_stylebox_override("background", Interface.surface(Color("342925"), 4))
	var fill := StyleBoxFlat.new()
	fill.bg_color = Interface.readable(Color("afcdb0"))
	fill.set_corner_radius_all(4)
	_progress.add_theme_stylebox_override("fill", fill)
	content.add_child(_progress)
	content.add_child(HSeparator.new())

	var candidate_card := PanelContainer.new()
	candidate_card.add_theme_stylebox_override("panel", Interface.surface(Color("25382d"), 7))
	content.add_child(candidate_card)
	_choice_details = _label(13, Color("e6d4b8"))
	candidate_card.add_child(_choice_details)
	_routes = OptionButton.new()
	_routes.accessibility_name = "Weg der Nachfolge"
	_routes.custom_minimum_size.y = 44
	_routes.add_theme_font_size_override("font_size", roundi(14 * Interface.text_scale))
	for route: String in Fields.Dynasty.ROUTES:
		_routes.add_item(Fields.Dynasty.ROUTES[route].title)
		_routes.set_item_metadata(_routes.item_count - 1, route)
	_routes.item_selected.connect(func(_index): _refresh_selection())
	add_child(_routes)
	_apply = _button("Nachfolge bestätigen", func(): proclaimed.emit(str(_routes.get_selected_metadata())))
	add_child(_apply)
	back_button = _button("Zur Feldübersicht", closed.emit)
	add_child(back_button)

func refresh(world: Fields) -> void:
	var ruler := world.ruler_summary()
	if ruler.is_empty():
		return
	_name.text = "%s\n%s" % [ruler.house, ruler.name]
	if not portraits.is_empty():
		_portrait.texture = portraits[int(ruler.portrait)]
	if not crests.is_empty():
		_crest.texture = crests[int(ruler.crest)]
	var date := Fields.Calendar.format_index(int(ruler.since) - 1)
	var end := Fields.Calendar.format_index(int(ruler.end) - 1)
	_record.text = "%d Jahre · Herrschaft seit %s\nAmtsende %s" % [ruler.age, date, end]
	if ruler.has("trait") and not str(ruler.trait).is_empty():
		_record.text += "\nEigenschaft: %s" % ruler.trait
	if not str(ruler.predecessor).is_empty():
		_record.text += "\nFolgt auf %s (%s)." % [ruler.predecessor, Fields.Dynasty.ROUTES[ruler.method].title]
	if world.succession_due():
		_record.text += "\nWähle jetzt die Nachfolge."
	elif world.month < int(ruler.since) + Fields.Dynasty.MIN_REIGN:
		_record.text += "\nEin Wechsel ist nach zwölf Monaten möglich."
	var span := maxi(1, int(ruler.end) - int(ruler.since))
	var done := clampi(world.month - int(ruler.since), 0, span)
	_progress.max_value = span
	_progress.set_value_no_signal(done)
	_options = world.succession_options()
	_refresh_selection()

func _refresh_selection() -> void:
	var route := str(_routes.get_selected_metadata())
	if not _options.has(route):
		return
	var option: Dictionary = _options[route]
	var note := "%s · %d Jahre\n" % [option.candidate.name, option.candidate.age]
	match route:
		"adoption":
			note += "Aufnahme ins Haus · %d Werkstoffe" % option.cost
		"cadet":
			note += "Zwei eigene Felder · %d Werkstoffe" % option.cost
		"election":
			note += "Der Rat wählt · ohne Werkstoffkosten"
		"political":
			note += "Aktiver Versorgungspakt erforderlich" if option.partner == "" else "Mit einem Vertragspartner · erneuert den Pakt für sechs Monate"
	_choice_details.text = note
	_apply.text = "%s bestätigen" % option.title if route != "political" else "Nachfolger bestätigen"
	_apply.disabled = not option.eligible

func open(world: Fields) -> void:
	show()
	refresh(world)
	_scroll.scroll_vertical = 0
	if world.succession_due():
		for index in _routes.item_count:
			if bool(_options[_routes.get_item_metadata(index)].eligible):
				_routes.select(index)
				_refresh_selection()
				_apply.grab_focus()
				return
	back_button.grab_focus()

static func _image(minimum: Vector2) -> TextureRect:
	var node := TextureRect.new()
	node.custom_minimum_size = minimum
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return node

static func _label(base: int, tint: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", roundi(base * Interface.text_scale))
	label.add_theme_color_override("font_color", Interface.readable(tint))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

static func _button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 44
	button.add_theme_font_size_override("font_size", roundi(14 * Interface.text_scale))
	button.add_theme_color_override("font_color", Interface.readable(Color("fff6df")))
	button.pressed.connect(callback)
	return button
