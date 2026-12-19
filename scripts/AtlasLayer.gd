extends Control
## Sichtbare Referenzgrenzen und Ortsnamen im Bildschirmraum, ohne Simulation.
const UiScript = preload("res://scripts/ModernInterface.gd")
const BoundariesScript = preload("res://scripts/AtlasBoundaries.gd")
const MAP_SIZE := Vector2(1200, 760)
const KIND_NAMES := {"country": "Land", "region": "Region", "district": "Kreis", "municipality": "Gemeinde", "city": "Ort"}
const TEXT := Color("fff7df")
const OUTLINE := Color(0.035, 0.055, 0.045, 0.96)
const REFERENCE_PIN = preload("res://assets/map/reference/atlas_pin.png")
# Crop the transparent margins from the Blender render. The tip touches the
# bottom center of the crop so the mark points at the original map coordinate.
const PIN_SOURCE := Rect2(23, 8, 50, 82)
const PIN_SIZE := Vector2(20, 32.8)
var host
var audit_pin := Rect2()
var selected_id := "":
	set(value):
		if selected_id == value:
			return
		selected_id = value
		audit_pin = Rect2()
		queue_redraw()
var audit_labels: Array = []
var audit_features: Array = []
var _last_key := ""
var _boundaries

func configure(map_host) -> void:
	host = map_host
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	clip_contents = true
	show_behind_parent = true
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_boundaries = BoundariesScript.new()
	_boundaries.name = "AtlasBoundaries"
	_boundaries.show_behind_parent = true
	add_child(_boundaries)
	refresh()

func refresh() -> void:
	if host != null:
		size = host.size
	queue_redraw()

func _process(_delta: float) -> void:
	if host == null:
		return
	var fit: Array = host._fit()
	var game_key: int = host.game.get_instance_id() if host.game != null else 0
	var key := "%s|%s|%s|%s|%s|%s|%s|%s|%s" % [fit[0], fit[1], host.size, UiScript.text_scale, selected_id, game_key, hash(host.atlas_obstacles), host.map_mode, host.title_level]
	if key != _last_key:
		_last_key = key
		refresh()

func _draw() -> void:
	audit_pin = Rect2()
	audit_labels.clear()
	audit_features.clear()
	if host == null or host.game == null or host.atlas_data == null:
		return
	var atlas = host.atlas_data
	var fit: Array = host._fit()
	var scale: float = float(fit[0])
	var offset: Vector2 = fit[1]
	if scale <= 0.0:
		return
	var visible := Rect2(-offset / scale, size / scale).intersection(Rect2(Vector2.ZERO, MAP_SIZE))
	if not visible.has_area():
		return
	var features: Array = atlas.visible_features(visible, host.zoom)
	var drawable_features: Array = []
	var border_opacity: float = host.MapModesScript.ATLAS_BORDER_OPACITY[host.map_mode]
	_boundaries.update_view(atlas, visible, host.zoom, scale, offset, border_opacity)
	for feature in features:
		var kind := str(feature.kind)
		if kind in ["municipality", "local_admin"] and float(feature.bounds.get_area()) * scale * scale < 256.0:
			continue
		audit_features.append(str(feature.id))
		drawable_features.append(feature)
	_draw_places(atlas, drawable_features, visible, scale, offset)

func _draw_places(atlas, features: Array, visible: Rect2, scale: float, offset: Vector2) -> void:
	var font := ThemeDB.fallback_font
	var viewport := Rect2(Vector2(5, 5), size - Vector2(10, 10))
	var candidates: Array = []
	var selected: Dictionary = atlas.lookup(selected_id) if not selected_id.is_empty() else {}
	var occupied: Array = host.atlas_obstacles.duplicate()
	if not selected.is_empty() and visible.has_point(selected.point):
		var anchor: Vector2 = offset + selected.point * scale
		var pin := Rect2(anchor - Vector2(PIN_SIZE.x * 0.5, PIN_SIZE.y), PIN_SIZE)
		if viewport.encloses(pin):
			draw_texture_rect_region(REFERENCE_PIN, pin, PIN_SOURCE)
			audit_pin = pin
			occupied.append(pin)
		candidates.append({"record": selected, "rank": 2000000000})
	for city in atlas.visible_cities(visible, host.zoom):
		if str(city.id) != selected_id:
			candidates.append({"record": city, "rank": int(city.population) + 1000000})
	for feature in features:
		var kind: String = str(feature.kind)
		if str(feature.id) == selected_id or not visible.has_point(feature.center):
			continue
		var show: bool = (kind == "region" and host.zoom >= 2.5 and host.zoom < 12.0) or (kind == "district" and host.zoom >= 6.0 and host.zoom < 24.0) or (kind in ["municipality", "local_admin"] and host.zoom >= 24.0)
		if show:
			candidates.append({"record": feature, "rank": 500000 if kind == "region" else 0})
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a.rank) != int(b.rank):
			return int(a.rank) > int(b.rank)
		return str(a.record.name) < str(b.record.name))
	var names: Dictionary = {}
	var text_scale: float = clampf(UiScript.text_scale, 1.0, 2.0)
	var limit := clampi(int(size.x * size.y / (7000.0 * text_scale * text_scale)), 12, 100)
	for candidate in candidates:
		if audit_labels.size() >= limit:
			break
		var record: Dictionary = candidate.record
		if not bool(record.get("name_known", true)) and str(record.get("id", "")) != selected_id:
			continue
		var name: String = str(record.get("name", ""))
		if name.is_empty() or names.has(name.to_lower()):
			continue
		var kind: String = str(record.get("kind", "city"))
		var anchor: Vector2 = offset + record.point * scale
		if not viewport.has_point(anchor):
			continue
		var chosen := str(record.get("id", "")) == selected_id
		var base_font := 14 if int(record.get("population", 0)) >= 500000 or kind == "region" else 13
		var font_size := int(round(base_font * text_scale))
		var text_size: Vector2 = font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		var box_size := Vector2(text_size.x + 8.0, font.get_height(font_size) + 4.0)
		var options := [Vector2(8, -box_size.y * 0.5), Vector2(8, -box_size.y - 5), Vector2(8, 6), Vector2(-box_size.x - 8, -box_size.y * 0.5), Vector2(-box_size.x * 0.5, -box_size.y - 8), Vector2(-box_size.x * 0.5, 8)]
		var box := Rect2()
		var placed := false
		for option in options:
			box = Rect2(anchor + option, box_size)
			if not viewport.encloses(box):
				continue
			var free := true
			for other in occupied:
				if box.grow(2).intersects(other):
					free = false
					break
			if free:
				placed = true
				break
		if not placed:
			continue
		occupied.append(box)
		names[name.to_lower()] = true
		var text_position := box.position + Vector2(4, font.get_ascent(font_size) + 1)
		var ink := Color("ffe7a0") if chosen else TEXT
		if chosen:
			draw_style_box(_selected_style(), box.grow(2))
		if not chosen or not audit_pin.has_area():
			if kind == "city":
				draw_circle(anchor, 3.8 if chosen else 3.0, OUTLINE)
				draw_circle(anchor, 2.2 if chosen else 1.65, ink)
			else:
				draw_circle(anchor, 1.5, Color(ink.r, ink.g, ink.b, 0.65))
		draw_string_outline(font, text_position, name, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 3, OUTLINE)
		draw_string(font, text_position, name, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, ink)
		audit_labels.append({"rect": box, "text": name, "font_size": font_size, "kind": kind, "id": str(record.get("id", ""))})

static func _selected_style() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.035, 0.055, 0.045, 0.90)
	box.border_color = Color("d5bb7e")
	box.set_border_width_all(1)
	box.set_corner_radius_all(3)
	return box
