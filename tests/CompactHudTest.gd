extends Node
var main
var checks := 0
var failures := 0

func _ready() -> void:
	main = load("res://scenes/Main.tscn").instantiate()
	add_child(main)
	main._start(0)
	var ui = main.get_meta("modern_interface")
	ui.set_text_scale(1.0)
	main._on_province_selected(str(main.game.owned()[0].id))
	await settle()
	var viewport: Vector2 = main.get_viewport_rect().size
	var map: Rect2 = main.map_view.get_global_rect()
	print("COMPACTHUD_MAP viewport=", viewport, " map=", map)
	check(map.size.x * map.size.y / (viewport.x * viewport.y) >= 0.57, "Karte belegt mindestens 57 Prozent der normalen Hauptansicht")
	check(map.position.y <= viewport.y * 0.25, "Leisten verbrauchen höchstens ein Viertel der Höhe")
	check(main.side_panel.size.x <= viewport.x * 0.24, "Hof braucht höchstens 24 Prozent der Breite")
	check(main.develop_btn.size.y < 42, "Desktop-Aktion ist kompakt")
	check(main.develop_btn.get_theme_font_size("font_size") >= 12, "Kompakte Beschriftung bleibt lesbar")
	check(main.side_panel.get_theme_stylebox("panel").bg_color.a < 1.0, "Hof besitzt eine transparente Materialfläche")
	main._toggle_side_panel()
	await settle()
	check(main.map_view.size.x > map.size.x + 100, "Hof lässt sich zugunsten der Karte einklappen")
	main._toggle_side_panel()
	if ui.has_method("set_touch_layout"):
		ui.set_touch_layout(true)
		await settle()
		for button in main.map_mode_buttons.values():
			check(button.size.y >= 44, "Touch-Kartenmodus hat 44 Einheiten Trefferhöhe")
		check(main.develop_btn.size.y >= 44, "Touch-Aktion hat 44 Einheiten Trefferhöhe")
		ui.set_touch_layout(false)
	else:
		check(false, "Touch-Layout ist gesondert prüfbar")
	ui.set_text_scale(2.0)
	await settle()
	check(main.develop_btn.get_theme_font_size("font_size") >= 24, "200 Prozent Textskalierung bleibt verfügbar")
	check(main.get_viewport_rect().encloses(main.side_panel.get_global_rect()), "Skalierter Hof bleibt innerhalb des Fensters")
	await _check_header_at_large_scale(ui)
	ui.set_text_scale(1.0)
	ui.set_appearance(3)
	await settle()
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		_save_proof("compact-hud")
	print("COMPACTHUDTEST %s: %d Prüfungen" % ["OK" if failures == 0 else "FAIL", checks])
	get_tree().quit(0 if failures == 0 else 1)

func _check_header_at_large_scale(ui) -> void:
	var window := get_window()
	var original_size := window.size
	var original_name: String = main.game.house().name
	var long_name := "Haus der Kronen von Nordstern und den sieben malerischen Tälern"
	main.game.house().name = long_name
	if DisplayServer.get_name() != "headless":
		window.size = Vector2i(1120, 650)
	main._options_ui_scale(120)
	ui.set_touch_layout(true)
	main.refresh()
	await settle()
	var viewport: Rect2 = main.get_viewport_rect()
	print("COMPACTHUD_HEADER window=", window.size, " viewport=", viewport.size)
	var panel: PanelContainer = ui._header_panel
	var options: Button
	for button in panel.find_children("*", "Button", true, false):
		if button.text == "Optionen":
			options = button
	var controls: Array[Control] = [main.top_realm_label, main.date_label, main.gold_label,
		main.prestige_label, main.renown_label, main.sound_btn]
	controls.append_array(main.speed_buttons)
	if options != null:
		controls.append(options)
	check(options != null, "Die Optionen bleiben im Kampagnenkopf erreichbar.")
	for control in controls:
		var caption: String = str(control.get("text"))
		check(control.is_visible_in_tree() and viewport.encloses(control.get_global_rect()),
			"Skalierter Kampagnenkopf zeigt %s vollständig." % caption)
		if control is Button:
			check(control.size.x >= 44 and control.size.y >= 44,
				"%s behält eine berührbare Bedienfläche." % caption)
		var ancestor := control.get_parent()
		while ancestor != panel and ancestor != null and not ancestor is ScrollContainer:
			ancestor = ancestor.get_parent()
		check(ancestor == panel, "%s ist ohne seitliches Scrollen erreichbar." % caption)
	check(viewport.encloses(panel.get_global_rect()), "Der Kampagnenkopf bleibt in der Fensterbreite.")
	check(main.side_panel.size.x <= viewport.size.x * 0.35, "Der lange Hausname verdrängt die Karte auch im Seitenpanel nicht.")
	check(main.title_label.get_visible_line_count() in [1, 2, 3] and main.title_label.tooltip_text == long_name,
		"Der vollständige Hausname bleibt abrufbar, ohne die Provinzleiste zu verdrängen.")
	check(main.top_realm_label.get_theme_font_size("font_size") >= 30 and
		main.top_realm_label.tooltip_text == long_name, "Der lange Hausname ist in voller Schriftgröße abrufbar.")
	check(panel.size.y <= viewport.size.y * 0.22, "Der Kampagnenkopf überdeckt höchstens 22 Prozent der Höhe.")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		_save_proof("header-200")
		if options != null and viewport.encloses(options.get_global_rect()):
			_click(main.speed_buttons[2].get_global_rect().get_center())
			await settle()
			check(main.game.speed == 2 and main.speed_buttons[2].button_pressed,
				"Tempo x2 schaltet die tatsächliche Kampagne um.")
			_click(main.speed_buttons[0].get_global_rect().get_center())
			await settle()
			check(main.game.speed == 0 and main.speed_buttons[0].button_pressed,
				"Pause stoppt die tatsächliche Kampagne.")
			_click(options.get_global_rect().get_center())
			await settle()
			check(main.kernel.top_modal() == "optionen" and main.options_layer.is_visible_in_tree(), "Die Optionen öffnen sich über die sichtbare Kopfleiste.")
			main._hide_options()
	await _check_navigation_at_large_scale(ui)
	main.game.house().name = original_name
	main._options_ui_scale(100)
	ui.set_touch_layout(false)
	if DisplayServer.get_name() != "headless":
		window.size = original_size
	main.refresh()
	await settle()

func _check_navigation_at_large_scale(ui) -> void:
	var nav: Control = ui.navigation
	var fixed_buttons: Array[Button] = []
	fixed_buttons.assign(main.map_mode_buttons.values())
	var chronicle: Button
	var research: Button
	for button in nav.find_children("*", "Button", true, false):
		if button.text == "Chronik":
			chronicle = button
		elif button.text == "Forschung":
			research = button
	check(chronicle != null and research != null, "Chronik und Forschung bleiben in der Kartennavigation.")
	if chronicle != null and research != null:
		fixed_buttons.append_array([chronicle, research, ui._focus_button])
	var positions: Dictionary = {}
	for button in fixed_buttons:
		check(nav.get_global_rect().encloses(button.get_global_rect()),
			"%s ist bei großer Schrift vollständig erreichbar." % button.text)
		check(button.size.x >= 44 and button.size.y >= 44, "%s behält seine Touch-Fläche." % button.text)
		positions[button] = button.position
	check(not ui.title_tier.visible, "Die Rechtsebene erscheint erst im Rechtstitelmodus.")
	var selection: String = main.map_view.selected
	var zoom: float = main.map_view.zoom
	if DisplayServer.get_name() != "headless":
		for mode in ["terrain", "economy", "war", "titles"]:
			var button: Button = main.map_mode_buttons[mode]
			_click(button.get_global_rect().get_center())
			await settle()
			check(main.map_view.map_mode == mode and button.button_pressed,
				"Der sichtbare Reiter wechselt die Karte wirklich zu %s." % mode)
	else:
		main._set_map_mode("titles")
		await settle()
	check(ui.title_tier.visible and nav.get_global_rect().encloses(ui.title_tier.get_global_rect()),
		"Auch die eingeblendete Rechtsebene bleibt vollständig erreichbar.")
	for button in fixed_buttons:
		check(button.position.is_equal_approx(positions[button]),
			"%s bleibt beim Einblenden der Rechtsebene an seinem Platz." % button.text)
	print("COMPACTHUD_NAVIGATION nav=", nav.size, " map=", main.map_view.size)
	check(nav.size.y <= 100 and main.map_view.size.y >= 210,
		"Die ausgefaltete Navigation braucht höchstens zwei kompakte Zeilen und lässt Platz für die Karte.")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		_save_proof("map-navigation-200")
		if chronicle != null and research != null and nav.get_global_rect().encloses(research.get_global_rect()):
			_click(research.get_global_rect().get_center())
			await settle()
			check(main.infrastructure_layer.is_visible_in_tree(), "Forschung öffnet sich direkt aus der Kartenreiterleiste.")
			main._hide_infrastructure()
			await settle()
			_click(chronicle.get_global_rect().get_center())
			await settle()
			check(main.kernel.top_modal() == "chronik", "Chronik öffnet sich direkt aus der Kartenreiterleiste.")
			main._hide_chronicle()
			await settle()
		var focus: Button = ui._focus_button
		if nav.get_global_rect().encloses(focus.get_global_rect()):
			_click(focus.get_global_rect().get_center())
			await settle()
			check(ui.map_focus and not main.side_panel.visible and focus.text == "Ansicht zurück",
				"Karte groß vergrößert die Karte, und die Rückkehr bleibt bedienbar.")
			_click(focus.get_global_rect().get_center())
			await settle()
			check(not ui.map_focus and main.side_panel.visible,
				"Ansicht zurück stellt die normale Spielansicht wieder her.")
	check(main.map_view.selected == selection and is_equal_approx(main.map_view.zoom, zoom),
		"Kartenmodus, Forschung, Chronik und Kartenfokus behalten Auswahl und Zoom.")
	main._set_map_mode("political")
	await settle()


func _click(position: Vector2) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = position
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		get_viewport().push_input(event, true)

func _save_proof(name: String) -> void:
	var directory := OS.get_environment("BQ_HUD_PROOF")
	if directory.is_empty():
		directory = ProjectSettings.globalize_path("res://build/verify")
	check(get_viewport().get_texture().get_image().save_png(directory.path_join("bq-" + name + ".png")) == OK,
		"Die Fensteraufnahme %s konnte nicht gespeichert werden." % name)


func settle() -> void:
	for index in 5:
		await get_tree().process_frame

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("COMPACTHUDTEST FAIL: " + message)
