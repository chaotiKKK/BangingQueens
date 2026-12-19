extends RefCounted
## Präsentation des vorhandenen Spiels. Enthält keine Spielregeln.
const BG := Color("101e2b")
const PANEL := Color("1a3042")
const TEXT := Color("edf3f5")
const MUTED := Color("afbfca")
const COPPER := Color("d4a875")
const SEA := Color("78c6bd")
const DEFAULT_APPEARANCE := 3
# Bestehende IDs bleiben stabil, damit gespeicherte Einstellungen gültig bleiben.
const THEME_NAMES := ["Dunkler Atlas", "Hoher Kontrast", "Heller Atlas", "Holz · Walnuss (Standard)", "Holz · Helle Eiche", "Pergament"]
const COLORBLIND_MODES := ["Normal", "Protanopie", "Deuteranopie", "Tritanopie"]
const WoodGrainScript = preload("res://scripts/WoodGrain.gd")
static var appearance := DEFAULT_APPEARANCE
static var text_scale := 1.0
static var colorblind_mode := 0

var main
var navigation: HFlowContainer
var section_buttons: Dictionary = {}
var pages: Dictionary = {}
var layout_row: HBoxContainer
var map_wrap: Control
var sidebar_tabs: GridContainer
var current_section := "overview"
var last_width := -1.0
var dialogs: Array = []
var map_focus := false
var _header_panel: Control
var _focus_button: Button
var _focus_restore: Dictionary = {}
var touch_layout := OS.has_feature("android") or OS.has_feature("ios")
var _hud_buttons: Array[Button] = []
var province_inspector
var title_tier: OptionButton
var map_miniature: Control
var _title_menu: VBoxContainer
var _title_actions: GridContainer
var _title_buttons: Array[Button] = []
var _title_version: Label

func _font(control: Control, pixels: int) -> void:
	control.set_meta("atlas_font_size", pixels)
	control.set_meta("atlas_applied_scale", -1.0)
	control.add_theme_font_size_override("font_size", int(round(pixels * text_scale)))

func set_touch_layout(enabled: bool) -> void:
	touch_layout = enabled
	for button in _hud_buttons:
		button.custom_minimum_size.y = 44 if enabled else 28
		if button.get_parent() == navigation:
			button.custom_minimum_size.x = 44 if enabled else 0
	for button in main.speed_buttons:
		button.custom_minimum_size.x = 44 if enabled else 32
	main.get_meta("atlas_search").set_compact(not enabled)
	last_width = -1
	fit_layout()

static func surface(color: Color = PANEL, margin: int = 16) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.set_meta("atlas_bg", color)
	box.bg_color = _surface_color(color)
	box.border_color = Color("365064")
	box.set_border_width_all(1)
	box.set_corner_radius_all(4)
	box.content_margin_left = margin
	box.content_margin_right = margin
	box.content_margin_top = margin
	box.content_margin_bottom = margin
	return box

static func readable(color: Color) -> Color:
	if appearance == 1:
		return Color.WHITE
	if appearance == 4 or appearance == 5:
		return Color("302319")
	if appearance == 2:
		return Color("152b39")
	if appearance == 3:
		return Color("fff1d6") if color.get_luminance() >= 0.5 else Color("d8c4a6")
	if color.get_luminance() >= 0.5:
		return color
	if color.g > color.r * 1.5:
		return Color("85d9b0")
	if color.r > color.g * 1.65 and color.r > 0.3:
		return Color("ef9c92")
	return MUTED

static func _surface_color(color: Color) -> Color:
	if color.a == 0:
		return color
	if appearance == 1:
		return Color(0.015, 0.025, 0.035, color.a)
	if appearance == 2:
		return Color(0.92, 0.95, 0.96, color.a)
	if appearance >= 3:
		var base := Color("241a14")
		if appearance == 4:
			base = Color("e5c99b")
		elif appearance == 5:
			base = Color("f0e2c5")
		# Quellenhelligkeit bewahrt die Hierarchie zwischen Flächen und Zuständen.
		var result := base.lightened(clampf(color.get_luminance() * 0.5, 0.0, 0.18))
		result.a = color.a
		return result
	return color

static func is_light() -> bool:
	return appearance in [2, 4, 5]

static func is_high_contrast() -> bool:
	return appearance == 1

static func set_colorblind_mode(mode: int) -> void:
	colorblind_mode = clampi(mode, 0, COLORBLIND_MODES.size() - 1)

static func cb_color(color: Color) -> Color:
	# Farbenblind-freundliche Anpassung: problematische Rot-/Gruentoeene
	# werden in unterscheidbare Blau-/Orangetoeene verschoben.
	if colorblind_mode == 0:
		return color
	var hsv := color
	match colorblind_mode:
		1: # Protanopie
			if hsv.r > hsv.g and hsv.r > hsv.b:
				hsv = Color("e69f00")
			elif hsv.g > hsv.r and hsv.g > hsv.b:
				hsv = Color("56b4e9")
		2: # Deuteranopie
			if hsv.r > hsv.g and hsv.r > hsv.b:
				hsv = Color("d55e00")
			elif hsv.g > hsv.r and hsv.g > hsv.b:
				hsv = Color("0072b2")
		3: # Tritanopie
			if hsv.b > hsv.r and hsv.b > hsv.g:
				hsv = Color("cc79a7")
			elif hsv.g > hsv.r and hsv.g > hsv.b:
				hsv = Color("009e73")
	return hsv

static func colorblind_color(color: Color) -> Color:
	return cb_color(color)

static func adjust_color(color: Color) -> Color:
	return cb_color(color)

static func palette_color(color: Color) -> Color:
	return cb_color(color)

static func disabled_text() -> Color:
	return Color("756750") if is_light() else Color("9b927f")

static func focus_surface(margin: int = 12) -> StyleBoxFlat:
	var focus := surface(Color.TRANSPARENT, margin)
	focus.border_color = readable(TEXT)
	focus.set_border_width_all(2)
	return focus

static func effect_markup(source: String) -> String:
	var positive := "#85d9b0"
	var negative := "#f29d96"
	var neutral := "#e7c774"
	if appearance == 1:
		positive = "#a0f2aa"
		negative = "#ffb4ab"
		neutral = "#ffe58b"
	elif is_light():
		positive = "#21613c"
		negative = "#9e2832"
		neutral = "#78590d"
	return source.replace("#1c6b2f", positive).replace("#9c2f24", negative).replace("#d8c9a6", neutral).replace("[b]", "").replace("[/b]", "")

func install(host) -> void:
	main = host
	main.set_meta("modern_interface", self)
	for child in main.get_children():
		if child is ColorRect and child.has_meta("atlas_background"):
			child.color = BG
	_rebuild_header()
	_rebuild_map_tools()
	_rebuild_sidebar()
	_rebuild_menu()
	_prepare_dialogs(main)
	main.resized.connect(fit_layout)
	fit_layout()
	set_appearance(int(main.settings.get("ui_theme", DEFAULT_APPEARANCE)))
	set_text_scale(float(main.settings.get("text_scale", 1.0)))
	set_touch_layout(touch_layout)

func set_text_scale(value: float) -> void:
	text_scale = clampf(value, 1.0, 2.0)
	main.settings["text_scale"] = text_scale
	_scale_text(main)
	_fit_dialogs()
	last_width = -1
	fit_layout()

func _scale_text(node: Node) -> void:
	if node is SpinBox:
		# SpinBox owns its editable value as an internal child, excluded by get_children().
		_scale_text(node.get_line_edit())
	if node is Label or node is Button or node is LineEdit:
		var control := node as Control
		var base: int = int(control.get_meta("atlas_font_size", control.get_theme_font_size("font_size")))
		control.set_meta("atlas_font_size", base)
		if not is_equal_approx(float(control.get_meta("atlas_applied_scale", -1.0)), text_scale):
			control.add_theme_font_size_override("font_size", int(round(base * text_scale)))
			control.set_meta("atlas_applied_scale", text_scale)
	elif node is RichTextLabel and node.has_meta("atlas_effect_source"):
		node.add_theme_font_size_override("normal_font_size", int(round(14 * text_scale)))
		node.add_theme_font_size_override("bold_font_size", int(round(14 * text_scale)))
	for child in node.get_children():
		_scale_text(child)
	if node is Button and node.has_meta("rich_choice"):
		# Verkleinern sofort übernehmen, bevor verschachtelte Container neu sortieren.
		node.custom_minimum_size.y = 64 * text_scale
		node.size.y = node.custom_minimum_size.y

func _prepare_dialogs(node: Node) -> void:
	# ScrollContainer begrenzt die Inhaltsgröße, ohne alte Dialoglogik zu ersetzen.
	for child in node.get_children():
		_prepare_dialogs(child)
	if not (node is CenterContainer):
		return
	for card in node.get_children():
		if not (card is PanelContainer) or card.get_child_count() != 1 or not (card.get_child(0) is VBoxContainer):
			continue
		if node.get_parent() == main.court_layer:
			continue
		var content: Control = card.get_child(0)
		var width: float = maxf(400.0, card.custom_minimum_size.x)
		card.remove_child(content)
		var scroll := ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		card.add_child(scroll)
		scroll.add_child(content)
		content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		content.minimum_size_changed.connect(_fit_dialogs, Object.CONNECT_DEFERRED)
		dialogs.append({"card": card, "scroll": scroll, "content": content, "width": width})

func _fit_dialogs() -> void:
	var viewport: Vector2 = main.get_viewport_rect().size
	if main.court_body != null:
		var court_scroll: ScrollContainer = main.court_body.get_parent()
		var court_box: Control = court_scroll.get_parent()
		var court_card: Control = court_box.get_parent()
		court_box.custom_minimum_size.x = 0
		court_card.custom_minimum_size = Vector2(minf(960,viewport.x-40),0)
		court_scroll.custom_minimum_size.y = clampf(viewport.y-150*text_scale,140,550)
	for dialog in dialogs:
		var max_height := maxf(160.0, viewport.y - 100)
		dialog.card.custom_minimum_size = Vector2(minf(float(dialog.width), viewport.x - 64), 0)
		dialog.scroll.custom_minimum_size = Vector2(0, minf(dialog.content.get_combined_minimum_size().y, max_height))

func set_appearance(index: int) -> void:
	appearance = clampi(index, 0, THEME_NAMES.size() - 1)
	main.settings["ui_theme"] = appearance
	if main.opt_theme != null:
		main.opt_theme.select(appearance)
	_recolor(main)
	var outline := Color(1, 1, 1, 0.95) if is_light() else Color(0.015, 0.035, 0.05, 0.95)
	for label in [main.event_title, main.event_text]:
		if label != null:
			label.add_theme_color_override("font_outline_color", outline)
	for child in main.get_children():
		if child is ColorRect and child.has_meta("atlas_background"):
			child.color = _surface_color(BG)

func _recolor(node: Node) -> void:
	if node is Control:
		var control := node as Control
		if control is Label or control is Button or control is LineEdit:
			var original: Color = control.get_meta("atlas_color", control.get_theme_color("font_color"))
			control.set_meta("atlas_color", original)
			control.add_theme_color_override("font_color", original if control.get_meta("atlas_fixed_font_color", false) else readable(original))
			if control is LineEdit:
				control.add_theme_color_override("caret_color", readable(TEXT))
				control.add_theme_color_override("font_placeholder_color", readable(MUTED))
			if control is Button:
				control.add_theme_color_override("font_disabled_color", disabled_text())
				control.add_theme_color_override("font_pressed_color", readable(original))
				control.add_theme_color_override("font_hover_color", readable(original))
				control.add_theme_color_override("font_focus_color", readable(original))
				if control.has_meta("rich_choice"):
					for role in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
						control.add_theme_color_override(role, Color.TRANSPARENT)
		if control is RichTextLabel and control.has_meta("atlas_effect_source"):
			control.text = "[center]" + effect_markup(str(control.get_meta("atlas_effect_source"))) + "[/center]"
		for style_name in ["panel", "normal", "hover", "pressed", "disabled", "focus"]:
			if not control.has_theme_stylebox_override(style_name):
				continue
			var style = control.get_theme_stylebox(style_name)
			if style is StyleBoxFlat:
				var copy: StyleBoxFlat = style.duplicate()
				var source: Color = copy.get_meta("atlas_bg", copy.bg_color)
				if control is LineEdit and style_name in ["normal", "focus"]:
					source = BG
				copy.set_meta("atlas_bg", source)
				copy.bg_color = source if copy.get_meta("atlas_fixed_color", false) else _surface_color(source)
				var original_border: Color = copy.get_meta("atlas_border", copy.border_color)
				copy.set_meta("atlas_border", original_border)
				copy.border_color = original_border
				if appearance == 1:
					copy.border_color = Color("afbfca")
				elif appearance == 2:
					copy.border_color = Color("708897")
				elif appearance >= 3:
					copy.border_color = Color("a58050") if appearance == 3 else Color("927348")
				if appearance != 1:
					copy.border_color.a = original_border.a
				if control is Button and not copy.get_meta("atlas_fixed_color", false):
					if style_name == "focus":
						copy.bg_color = Color.TRANSPARENT
						copy.border_color = readable(TEXT)
						copy.set_border_width_all(2)
					elif style_name in ["hover", "pressed"]:
						var amount := 0.025 if style_name == "hover" else 0.045
						copy.bg_color = copy.bg_color.darkened(amount) if is_light() else copy.bg_color.lightened(amount)
				control.add_theme_stylebox_override(style_name, copy)
		if control is PanelContainer:
			_sync_grain(control)
	for child in node.get_children():
		_recolor(child)

func _sync_grain(panel: PanelContainer) -> void:
	var grain = panel.get_node_or_null("MaterialGrain")
	var wooden := appearance == 3 or appearance == 4
	if grain == null and wooden:
		grain = WoodGrainScript.new()
		grain.name = "MaterialGrain"
		# Interner Hintergrund: gehört weder zum Inhaltslayout noch zur Bedienung.
		panel.add_child(grain, false, Node.INTERNAL_MODE_FRONT)
	if grain != null:
		grain.visible = wooden
		if wooden:
			grain.configure(panel.get_theme_stylebox("panel"))

func _rebuild_header() -> void:
	var old_row: HBoxContainer = main.top_crest.get_parent().get_parent()
	var panel: PanelContainer = old_row.get_parent()
	_header_panel = panel
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 10)
	row.add_theme_constant_override("v_separation", 4)
	panel.remove_child(old_row)
	panel.add_child(row)
	panel.add_theme_stylebox_override("panel", surface(Color(0.04, 0.06, 0.06, 0.94), 6))
	panel.custom_minimum_size.y = 42

	var name_block: Control = main.top_crest.get_parent()
	name_block.reparent(row)
	main.top_crest.custom_minimum_size = Vector2(25, 30)
	_font(main.top_realm_label, 15)
	main.top_realm_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	main.top_realm_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	main.top_realm_label.mouse_filter = Control.MOUSE_FILTER_PASS

	var date: Control = main.date_label.get_parent()
	date.reparent(row)
	date.add_theme_stylebox_override("panel", surface(Color(0.08, 0.10, 0.10, 0.4), 6))
	_font(main.date_label, 13)

	var resources: HBoxContainer = main.gold_label.get_parent()
	resources.reparent(row)
	resources.add_theme_constant_override("separation", 10)
	_font(main.gold_label, 12)
	_font(main.prestige_label, 12)
	_font(main.renown_label, 12)

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_theme_constant_override("separation", 4)
	row.add_child(actions)
	for button in main.speed_buttons:
		button.reparent(actions)
		button.toggle_mode = true
		_style_tool(button)
	for node in old_row.get_children():
		if node is Button:
			node.reparent(actions)
			_style_tool(node)
	old_row.queue_free()

func _fit_realm_name() -> void:
	var label: Label = main.top_realm_label
	var font := label.get_theme_font("font")
	var pixels := label.get_theme_font_size("font_size")
	var natural := ceilf(font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x)
	label.custom_minimum_size.x = minf(natural, 238.0)
	label.tooltip_text = label.text if natural > 238.0 else ""

func _rebuild_map_tools() -> void:
	map_wrap = main.map_view.get_parent()
	var column: VBoxContainer = map_wrap.get_parent()
	layout_row = column.get_parent()
	map_wrap.custom_minimum_size = Vector2(160, 160)
	var modes: HBoxContainer = main.map_mode_buttons["political"].get_parent()
	var old_panel: Control = modes.get_parent()
	navigation = HFlowContainer.new()
	navigation.name = "Kartennavigation"
	navigation.custom_minimum_size.y = 32
	navigation.add_theme_constant_override("h_separation", 4)
	navigation.add_theme_constant_override("v_separation", 4)
	column.add_child(navigation)
	column.move_child(navigation, 0)
	for child in modes.get_children():
		if child is Button:
			child.reparent(navigation)
			_style_tool(child)
			child.custom_minimum_size.x = 0
	old_panel.queue_free()

	_focus_button = main._button("Karte groß", _toggle_map_focus)
	_focus_button.toggle_mode = true
	_focus_button.accessibility_name = "Kartenfläche vergrößern oder normale Ansicht wiederherstellen"
	navigation.add_child(_focus_button)
	_style_tool(_focus_button)

	title_tier = OptionButton.new()
	title_tier.name = "Rechtsebene"
	for label in ["Herzogtümer", "Königreiche", "Reiche"]:
		title_tier.add_item(label)
	title_tier.select(1)
	title_tier.accessibility_name = "Angestammte Rechtsebene auf der Karte"
	title_tier.tooltip_text = "Angestammte Rechtsebene auf der Karte"
	title_tier.item_selected.connect(func(index: int): main.map_view.set_title_level(["duchy", "kingdom", "empire"][index]))
	title_tier.visible = false
	navigation.add_child(title_tier)
	_style_tool(title_tier)
	# Informations-/Zoomzeile wird ebenfalls reserviert, statt die Karte zu verdecken.
	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 4)
	column.add_child(tools)
	column.move_child(tools, 1)
	var header: Control = main.map_header_title.get_parent().get_parent()
	header.reparent(tools)
	header.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.custom_minimum_size = Vector2(0, 38)
	header.add_theme_stylebox_override("panel", surface(Color(0.04, 0.07, 0.07, 0.72), 4))
	var header_labels: VBoxContainer = main.map_header_title.get_parent()
	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 7)
	header.add_child(header_row)
	header_labels.reparent(header_row)
	header_labels.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_labels.alignment = BoxContainer.ALIGNMENT_CENTER
	map_miniature = preload("res://scripts/MapMiniature.gd").new()
	header_row.add_child(map_miniature)
	header_row.move_child(map_miniature, 0)
	_font(main.map_header_title, 12)
	_font(main.map_header_meta, 10)
	main.map_header_meta.autowrap_mode = TextServer.AUTOWRAP_OFF
	main.map_header_meta.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	main.map_header_meta.clip_text = true
	main.map_header_meta.tooltip_text = ""
	var zoom: HBoxContainer = main.side_toggle_btn.get_parent()
	zoom.reparent(tools)
	zoom.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	for button in zoom.get_children():
		if button is Button:
			_style_tool(button)
			button.custom_minimum_size.x = 28
	var ticker: Control = main.log_label.get_parent()
	ticker.reparent(column)
	ticker.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	ticker.custom_minimum_size = Vector2(0, 22)
	ticker.add_theme_stylebox_override("panel", surface(Color(0.04, 0.07, 0.07, 0.75), 4))
	_font(main.log_label, 10)
	main.minimap.custom_minimum_size = Vector2.ZERO
	main.minimap.offset_left = -176
	main.minimap.offset_top = -116
	main.minimap.offset_right = -12
	main.minimap.offset_bottom = -12
	var search := preload("res://scripts/AtlasSearch.gd").new()
	column.add_child(search)
	column.move_child(search, 2)
	search.configure(main.map_view, main)
	main.set_meta("atlas_search", search)

func _toggle_map_focus() -> void:
	set_map_focus(not map_focus)

func set_map_focus(enabled: bool) -> void:
	if enabled == map_focus:
		return
	var ticker: Control = main.log_label.get_parent()
	if enabled:
		_focus_restore = {"header": _header_panel.visible, "side": main.side_panel.visible, "ticker": ticker.visible}
		_header_panel.visible = false
		main.side_panel.visible = false
		ticker.visible = false
	else:
		_header_panel.visible = bool(_focus_restore.get("header", true))
		main.side_panel.visible = bool(_focus_restore.get("side", true))
		ticker.visible = bool(_focus_restore.get("ticker", true))
	map_focus = enabled
	_focus_button.text = "Ansicht zurück" if enabled else "Karte groß"
	_focus_button.set_pressed_no_signal(enabled)
	main.map_view.call_deferred("_sync_base_transform")

func _style_tool(button: Button) -> void:
	if not _hud_buttons.has(button):
		_hud_buttons.append(button)
	button.custom_minimum_size.y = 44 if touch_layout else 28
	_font(button, 12)
	button.set_meta("atlas_color", TEXT)
	button.add_theme_color_override("font_color", TEXT)
	button.add_theme_color_override("font_disabled_color", disabled_text())
	var normal := surface(Color(0.08, 0.12, 0.13, 0.38), 6)
	normal.content_margin_top = 3
	normal.content_margin_bottom = 3
	normal.border_color = Color(0.72, 0.61, 0.38, 0.24)
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate()
	hover.set_meta("atlas_bg", Color(0.16, 0.23, 0.23, 0.85))
	button.add_theme_stylebox_override("hover", hover)
	var selected := normal.duplicate()
	selected.set_meta("atlas_bg", Color(0.15, 0.28, 0.26, 0.95))
	selected.border_color = SEA
	var mode: Variant = main.map_mode_buttons.find_key(button)
	if mode != null:
		selected.border_color = main.MapViewScript.MapModesScript.ACCENTS[mode]
		selected.border_width_bottom = 2
	button.add_theme_stylebox_override("pressed", selected)
	var disabled := normal.duplicate()
	disabled.set_meta("atlas_bg", Color(0.08, 0.12, 0.13, 0.20))
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_stylebox_override("focus", focus_surface(6))
	_recolor(button)

func _rebuild_sidebar() -> void:
	var scroll: ScrollContainer = main.side_panel.get_child(0)
	var old_box: VBoxContainer = scroll.get_child(0)
	var children := old_box.get_children()
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 8)
	main.side_panel.remove_child(scroll)
	main.side_panel.add_child(outer)
	var portrait_header: Control = main.crest_rect.get_parent()
	portrait_header.reparent(outer)
	main.portrait_rect.custom_minimum_size = Vector2(42, 54)
	main.crest_rect.custom_minimum_size = Vector2(24, 30)
	_font(main.title_label, 16)
	_font(main.info_label, 11)
	sidebar_tabs = GridContainer.new()
	sidebar_tabs.columns = 3
	sidebar_tabs.add_theme_constant_override("h_separation", 4)
	outer.add_child(sidebar_tabs)
	var group := ButtonGroup.new()
	for entry in [["overview", "Übersicht"], ["politics", "Politik"], ["family", "Familie"]]:
		var id := str(entry[0])
		var button: Button = main._button(str(entry[1]), show_section.bind(id))
		button.add_theme_font_size_override("font_size", 12)
		button.custom_minimum_size.x = 0
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.toggle_mode = true
		button.button_group = group
		_style_tool(button)
		section_buttons[id] = button
		sidebar_tabs.add_child(button)
		var page := VBoxContainer.new()
		page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		page.add_theme_constant_override("separation", 6)
		old_box.add_child(page)
		pages[id] = page
	outer.add_child(scroll)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for child in children:
		if child == portrait_header:
			continue
		var section := "overview"
		if child == main.family_label or child in [main.marry_btn, main.bed_btn, main.seduce_btn, main.murder_btn, main.kidnap_btn, main.ransom_btn, main.force_btn]:
			section = "family"
		elif child is Button:
			var text := str(child.text)
			if text.contains("Stammbaum"):
				section = "family"
			elif text.contains("Hof") or text.contains("Glaube") or text == "Herrschaft":
				section = "politics"
			elif text == "Spiel speichern":
				old_box.remove_child(child)
				child.queue_free()
				continue
			elif text.contains("speichern") or text.contains("laden") or text.contains("WLAN"):
				child.reparent(main.options_sections["spiel"])
				continue
		elif child is HSeparator or (child is Label and child != main.hint_label):
			old_box.remove_child(child)
			child.queue_free()
			continue
		child.reparent(pages[section])
		_compact_sidebar(child)
	main.hint_label.hide()
	province_inspector = preload("res://scripts/ProvinceInspector.gd").new()
	pages.overview.add_child(province_inspector)
	pages.overview.move_child(province_inspector, 0)
	province_inspector.configure(main)
	var side_style := surface(Color(0.06, 0.10, 0.11, 0.90), 10)
	side_style.shadow_color = Color(0, 0, 0, 0.18)
	side_style.shadow_size = 5
	main.side_panel.add_theme_stylebox_override("panel", side_style)
	show_section("overview")

func _compact_sidebar(node: Node) -> void:
	if node is Button:
		_style_tool(node)
	elif node is Label:
		_font(node, 12)
	for child in node.get_children():
		_compact_sidebar(child)

func show_section(id: String) -> void:
	if not pages.has(id):
		return
	current_section = id
	for key in pages:
		pages[key].visible = key == id
		section_buttons[key].set_pressed_no_signal(key == id)

func _rebuild_menu() -> void:
	for child in main.start_layer.get_children():
		main.start_layer.remove_child(child)
		child.queue_free()
	var background := ColorRect.new()
	background.color = Color.BLACK
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.start_layer.add_child(background)
	var art := TextureRect.new()
	art.texture = main.TEX_TITLE
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.start_layer.add_child(art)
	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.08, 0.12, 0.08)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.start_layer.add_child(shade)
	_title_menu = VBoxContainer.new()
	_title_menu.name = "TitleMenu"
	_title_menu.anchor_left = 0.5
	_title_menu.anchor_right = 0.5
	_title_menu.anchor_top = 1.0
	_title_menu.anchor_bottom = 1.0
	_title_menu.add_theme_constant_override("separation", 8)
	main.start_layer.add_child(_title_menu)
	main.title_status = main._label("", 12, COPPER)
	main.title_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main.title_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title_menu.add_child(main.title_status)
	main.title_status.minimum_size_changed.connect(_fit_title_menu, CONNECT_DEFERRED)
	_title_actions = GridContainer.new()
	_title_actions.add_theme_constant_override("h_separation", 8)
	_title_actions.add_theme_constant_override("v_separation", 8)
	_title_menu.add_child(_title_actions)
	for entry in [["Neues Spiel", main._show_newgame], ["Gemeinsam im WLAN", main._show_lan_menu], ["Spiel laden", main._load_from_title], ["Optionen", main._show_options], ["Beenden", main._quit_game]]:
		var button: Button = main._button(str(entry[0]), entry[1])
		if str(entry[0]) == "Gemeinsam im WLAN":
			button.name = "LanEntryButton"
		_style_tool(button)
		_font(button, 14)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if str(entry[0]) == "Neues Spiel":
			var primary := surface(Color("3c6e6d"), 6)
			primary.border_color = SEA
			button.add_theme_stylebox_override("normal", primary)
		_title_actions.add_child(button)
		_title_buttons.append(button)
	_title_version = main._label("VERSION %s" % ProjectSettings.get_setting("application/config/version"), 11, Color.WHITE)
	_title_version.name = "TitleVersion"
	_title_version.set_meta("atlas_fixed_font_color", true)
	_title_version.add_theme_color_override("font_color", Color.WHITE)
	_title_version.add_theme_color_override("font_shadow_color", Color(0,0,0,0.9))
	_title_version.add_theme_constant_override("shadow_offset_x", 1)
	_title_version.add_theme_constant_override("shadow_offset_y", 1)
	_title_version.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_title_version.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	main.start_layer.add_child(_title_version)
	_fit_title_menu()

func set_title_actions_visible(visible: bool) -> void:
	if is_instance_valid(_title_menu):
		_title_menu.visible = visible

func _fit_title_menu() -> void:
	if _title_menu == null or _title_version == null: return
	var available := minf(1040,main.get_viewport_rect().size.x-48)
	var button_width := 140.0
	var button_height := 44.0 if touch_layout else 36.0
	for button in _title_buttons:
		button_width = maxf(button_width,button.get_minimum_size().x)
		button_height = maxf(button_height,button.get_minimum_size().y)
	var columns := clampi(int((available+8)/(button_width+8)),1,5)
	_title_actions.columns = columns
	for button in _title_buttons:
		button.custom_minimum_size = Vector2(button_width,button_height)
	var width := columns*button_width+(columns-1)*8
	var rows := ceili(5.0/columns)
	main.title_status.visible = not main.title_status.text.is_empty()
	var status_height: float = main.title_status.get_combined_minimum_size().y+8 if main.title_status.visible else 0.0
	var height: float = rows*button_height+(rows-1)*8+status_height
	var footer_height := _title_version.get_combined_minimum_size().y
	_title_menu.offset_left = -width/2
	_title_menu.offset_right = width/2
	_title_menu.offset_bottom = -footer_height-28
	_title_menu.offset_top = _title_menu.offset_bottom-height
	_title_version.offset_left = -maxf(200,_title_version.get_combined_minimum_size().x)-16
	_title_version.offset_right = -16
	_title_version.offset_top = -footer_height-12
	_title_version.offset_bottom = -12

func refresh_summary() -> void:
	if main.game == null:
		return
	var h: Dictionary = main.game.house()
	main.title_label.text = str(h.name)
	main.info_label.text = "%s · %d Jahre\n%d Grafschaften · Legitimität %d" % [h.ruler.name, h.ruler.age, main.game.owned().size(), h.legitimacy]
	main.family_label.text = "Familie & Nachfolge\nGemahl/in: %s\nErbe: %s · Kinder: %d" % [h.spouse.get("name", "unvermählt"), str(h.heir) if str(h.heir) != "" else "keiner", h.children.size()]
	if province_inspector != null:
		province_inspector.refresh(main.game,main.selected)
		section_buttons.overview.text = "Provinz" if main.selected != "" else "Übersicht"
	_scale_text(main)
	_fit_dialogs()
	fit_layout()

func fit_layout() -> void:
	if main == null or navigation == null:
		return
	var width: float = main.get_viewport_rect().size.x
	_fit_realm_name()
	_fit_title_menu()
	_fit_dialogs()
	if province_inspector != null:
		province_inspector.fit_tabs()
	if is_equal_approx(width, last_width):
		return
	last_width = width
	main.side_panel.custom_minimum_size.x = clampf(width * 0.22, 248.0, 310.0)
	sidebar_tabs.columns = 3 if text_scale <= 1.3 else 2
