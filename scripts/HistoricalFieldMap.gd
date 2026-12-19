extends Control
## Interaktive Feldkarte mit physischen Küsten und historisch belegten Ortsankern.

signal field_selected(id: String)

const TERRAIN := preload("res://assets/map/atlas_terrain.webp")
const Interface = preload("res://scripts/ModernInterface.gd")
const WORLD_SIZE := Vector2(1200, 760)
static var GRID := Color("29392d77")
static var GOLD := Color("ffe0a2")
static var TREATY := Color("75e7d3")
static var THREAT := Color("ffa476")

static func _sync_palette() -> void:
	GRID = Interface.cb_color(Color("29392d77"))
	GOLD = Interface.cb_color(Color("ffe0a2"))
	TREATY = Interface.cb_color(Color("75e7d3"))
	THREAT = Interface.cb_color(Color("ffa476"))
const STRUCTURES := {
	"palisade": preload("res://assets/ui/tokens/building_walls.png"),
	"storage": preload("res://assets/ui/tokens/building_market.png"),
	"training": preload("res://assets/ui/tokens/building_barracks.png"),
}

var rules
var colorblind_mode: int = 0:
	set(value):
		colorblind_mode = value
		Interface.set_colorblind_mode(value)
		queue_redraw()
var zoom := 1.0
var _center := WORLD_SIZE * 0.5
var _press := Vector2.ZERO
var _pressed := false
var _dragged := false
var _activity_layer: Node2D
var _activity_fields: Array[String] = []
var _activity_alpha := 0.0
var _activity_tween: Tween

func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_activity_layer = Node2D.new()
	_activity_layer.draw.connect(_draw_activity)
	add_child(_activity_layer, false, Node.INTERNAL_MODE_BACK)
	resized.connect(queue_redraw)

func flash_changes(ids: Array) -> void:
	if is_instance_valid(_activity_tween):
		_activity_tween.kill()
	_activity_fields.assign(ids)
	if _activity_fields.is_empty():
		_activity_layer.queue_redraw()
		return
	_activity_alpha = 0.9
	_activity_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_activity_tween.tween_method(_fade_activity, 0.9, 0.0, 0.72)
	_activity_tween.tween_callback(_activity_fields.clear)

func _fade_activity(alpha: float) -> void:
	_activity_alpha = alpha
	_activity_layer.queue_redraw()

func _draw_activity() -> void:
	_sync_palette()
	var scale_value := _scale()
	_activity_layer.draw_set_transform(_offset(scale_value), 0, Vector2.ONE * scale_value)
	for id in _activity_fields:
		for part in rules.fields[id].parts:
			var line: PackedVector2Array = part.outer.duplicate()
			line.append(line[0])
			_activity_layer.draw_polyline(line, Color(GOLD, _activity_alpha), 3.0 / scale_value, true)

func focus_on(point: Vector2) -> void:
	zoom = 2.8
	_center = point
	queue_redraw()

func overview() -> void:
	zoom = 1.0
	_center = WORLD_SIZE * 0.5
	queue_redraw()

func zoom_by(factor: float) -> void:
	_zoom_at(factor, size * 0.5)

func _scale() -> float:
	return maxf(0.001, minf(size.x / WORLD_SIZE.x, size.y / WORLD_SIZE.y) * zoom)

func _offset(scale_value: float) -> Vector2:
	return size * 0.5 - _bounded_center(_center, scale_value) * scale_value

func _bounded_center(point: Vector2, scale_value: float) -> Vector2:
	var half_view := (size / (2.0 * scale_value)).min(WORLD_SIZE * 0.5)
	return point.clamp(half_view, WORLD_SIZE - half_view)

func site_position(site: Dictionary) -> Variant:
	if not site.get("simulated", false) or rules.fields[site.field].owner == site.id:
		return site.point
	var closest := INF
	var marker: Variant = null
	for holding in rules.fields.values():
		if holding.owner != site.id:
			continue
		var center: Vector2 = rules._field_center(holding)
		var distance := center.distance_squared_to(site.point)
		if distance < closest:
			marker = center
			closest = distance
	return marker

func _zoom_at(factor: float, pivot: Vector2) -> void:
	var old_scale := _scale()
	var anchor := (pivot - _offset(old_scale)) / old_scale
	zoom = clampf(zoom * factor, 1.0, 10.0)
	var new_scale := _scale()
	_center = _bounded_center(anchor + (size * 0.5 - pivot) / new_scale, new_scale)
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMagnifyGesture:
		_zoom_at(event.factor, event.position)
		accept_event()
	elif event is InputEventMouseButton:
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_zoom_at(1.25 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.8, event.position)
			accept_event()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_press = event.position
				_pressed = true
				_dragged = false
			elif _pressed:
				_pressed = false
				if not _dragged and rules != null:
					var scale_value := _scale()
					var id: String = rules.field_at((event.position - _offset(scale_value)) / scale_value)
					if not id.is_empty():
						field_selected.emit(id)
			accept_event()
	elif event is InputEventMouseMotion and _pressed:
		var movement: Vector2 = event.relative
		if not _dragged:
			movement = event.position - _press
			if movement.length() <= 7.0:
				return
			_dragged = true
		var scale_value := _scale()
		_center = _bounded_center(_bounded_center(_center, scale_value) - movement / scale_value, scale_value)
		queue_redraw()
		accept_event()

func council_marks() -> Array[Dictionary]:
	var marks: Array[Dictionary] = []
	var order: Dictionary = rules.council_order()
	if not order.is_empty():
		marks.append({"kind": order.kind, "target": order.target, "pending": true})
	var active: Dictionary = rules.council_effects()
	for kind in active:
		marks.append({"kind": kind, "target": active[kind].target, "pending": false})
	return marks

func _draw_court_marks(scale_value: float, offset: Vector2, bounds: Rect2) -> void:
	var font := ThemeDB.fallback_font
	for mark in council_marks():
		var point: Vector2 = rules._field_center(rules.fields[mark.target]) * scale_value + offset - Vector2(0, 11)
		if not bounds.has_point(point):
			continue
		var ink := GOLD if mark.pending else Color("bcec9f")
		var rim := Rect2(point - Vector2(8, 8), Vector2(16, 16))
		draw_rect(rim, Color("1d291f"))
		draw_rect(rim, ink, false, 1.5)
		var symbol := {"guard": "W", "supply": "V", "envoy": "G"}
		draw_string(font, point + Vector2(-5, 4), symbol[mark.kind], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, ink)

func _draw_roads(scale_value: float, offset: Vector2, bounds: Rect2) -> void:
	for road in rules.road_links():
		var origin: Vector2 = rules._field_center(rules.fields[road.from]) * scale_value + offset
		var target: Vector2 = rules._field_center(rules.fields[road.to]) * scale_value + offset
		if not bounds.grow(origin.distance_to(target)).has_point(origin):
			continue
		if int(road.due) > 0:
			draw_dashed_line(origin, target, Color("3d2b18"), 5.0, 5.5, true)
			draw_dashed_line(origin, target, Color("ffcd74"), 2.2, 5.5, true)
		else:
			var linked: bool = rules.road_open(road.from, road.to)
			var level := int(road.get("surface", 0))
			_draw_link(origin, target, level, linked)
			if road.has("work_due"):
				var offset_side := (target - origin).normalized().orthogonal() * 5
				draw_dashed_line(origin + offset_side, target + offset_side, Color("31251e"), 3.0, 5.0, true)
				draw_dashed_line(origin + offset_side, target + offset_side, GOLD, 1.7, 5.0, true)

func _draw_link(origin: Vector2, target: Vector2, level: int, linked: bool) -> void:
	var rail_side := (target - origin).normalized().orthogonal()
	var ink := Color("f2ebd8") if linked else Color("c0c6c4")
	if level == 2:
		draw_line(origin, target, Color("253333"), 8.4, true)
		var ties := mini(40, floori(origin.distance_to(target) / 7.0))
		for index in range(1, ties):
			var step := origin.lerp(target, float(index) / ties)
			draw_line(step - 4.5 * rail_side, step + 4.5 * rail_side, Color("967c65"), 1.5, true)
		for side: float in [-1.0, 1.0]:
			var edge := rail_side * (side * 2.3)
			draw_line(origin + edge, target + edge, ink, 1.65, true)
	elif level == 1:
		draw_line(origin, target, Color("443b32"), 6.6, true)
		draw_line(origin, target, Color("8b8374"), 4.6, true)
		draw_dashed_line(origin, target, ink, 2.7, 4.2, true)
	elif linked:
		draw_line(origin, target, Color("392a22"), 5.0, true)
		draw_line(origin, target, Color("ffe0a7"), 2.2, true)
	else:
		draw_line(origin, target, Color("353936"), 4.2, true)
		draw_dashed_line(origin, target, ink, 1.5, 4.0, true)

func _draw_event_mark(scale_value: float, offset: Vector2, bounds: Rect2) -> void:
	var event: Dictionary = rules.pending_event()
	if event.is_empty():
		return
	var point: Vector2 = rules._field_center(rules.fields[event.target]) * scale_value + offset - Vector2(16, 13)
	if bounds.has_point(point):
		draw_circle(point, 9, Color("251d17"))
		draw_arc(point, 9, 0.0, TAU, 18, GOLD, 1.4, true)
		draw_string(ThemeDB.fallback_font, point + Vector2(-2, 5), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, GOLD)

func _draw() -> void:
	_sync_palette()
	draw_rect(Rect2(Vector2.ZERO, size), Interface.cb_color(Color("132521")))
	var scale_value := _scale()
	var offset := _offset(scale_value)
	draw_set_transform(offset, 0, Vector2.ONE * scale_value)
	draw_texture_rect(TERRAIN, Rect2(Vector2.ZERO, WORLD_SIZE), false, Color("dfebd9"))
	if rules == null:
		return
	if not _activity_fields.is_empty():
		_activity_layer.queue_redraw()
	var selected_bounds: Dictionary = rules.fields.get(rules.selected, {})
	var adjacent: Array = selected_bounds.get("neighbors", [])
	var claim: Dictionary = rules.demand()
	var colors := {}
	var partners := {}
	var structures: Array = []
	for site in rules.sites:
		var base_color: Color = rules.player_color() if site.id == rules.player else Color(str(site.color))
		colors[site.id] = Interface.cb_color(base_color)
		if rules.pact_until(site.id) > rules.month:
			partners[site.id] = true
	for field in rules.fields.values():
		var focused: bool = field.id == rules.selected
		var owner: Color = colors.get(field.owner, Color.TRANSPARENT)
		var pact := partners.has(field.owner)
		var threatened: bool = field.id == claim.get("target")
		if zoom >= 2.0 and STRUCTURES.has(field.building):
			structures.append(field)
		for part in field.parts:
			var loop: PackedVector2Array = part.outer.duplicate()
			loop.append(loop[0])
			if owner.a > 0:
				draw_colored_polygon(part.outer, Color(owner, 0.65))
			if focused:
				draw_colored_polygon(part.outer, Color(GOLD, 0.36))
			var edge := GRID
			if focused:
				if pact or threatened:
					draw_polyline(loop, THREAT if threatened else TREATY, 5.0 / scale_value, true)
				edge = GOLD
			elif threatened:
				edge = THREAT
			elif pact:
				edge = TREATY
			elif adjacent.has(field.id):
				edge = Interface.cb_color(Color("f1d699c0"))
			elif owner.a > 0:
				edge = owner
			draw_polyline(loop, edge, (2.7 if focused or pact or threatened else 1.15) / scale_value, true)

	draw_set_transform(Vector2.ZERO)
	_draw_roads(scale_value, offset, Rect2(Vector2.ZERO, size))
	if not claim.is_empty():
		var origin: Vector2 = rules._field_center(rules.fields[claim.origin]) * scale_value + offset
		var target: Vector2 = rules._field_center(rules.fields[claim.target]) * scale_value + offset
		var axis := (target - origin).normalized()
		var head := target - axis * 5.0
		draw_dashed_line(origin, head, THREAT, 2.6, 5.0, true)
		var base := head - axis * 8.0
		var flank := axis.orthogonal() * 4.5
		draw_colored_polygon(PackedVector2Array([head, base + flank, base - flank]), THREAT)
	var map_area := Rect2(Vector2.ZERO, size).grow(-6)
	var radius := clampf(scale_value * 5.0 + 4.0, 7.0, 13.0)
	for field in structures:
		var position: Vector2 = rules._field_center(field) * scale_value + offset + Vector2(0, radius * 1.05)
		if not map_area.has_point(position):
			continue
		draw_circle(position, radius, Color("1d291fd9"), true, -1, true)
		draw_arc(position, radius, 0.0, TAU, 16, TREATY if partners.has(field.owner) else GOLD, 1.1, true)
		var icon := Rect2(position - Vector2.ONE * radius * 0.88, Vector2.ONE * radius * 1.76)
		draw_texture_rect_region(STRUCTURES[field.building], icon, Rect2(25, 19, 207, 175))
	_draw_court_marks(scale_value, offset, map_area)
	_draw_event_mark(scale_value, offset, map_area)
	var font := ThemeDB.fallback_font
	for site in rules.sites:
		var marker = site_position(site)
		if marker == null:
			continue
		var point: Vector2 = marker * scale_value + offset
		if not Rect2(Vector2.ZERO, size).grow(-5).has_point(point):
			continue
		var ink: Color = colors[site.id]
		draw_circle(point, 5, Color("18231c"))
		draw_circle(point, 3.2, ink)
		var label := str(site.name)
		if partners.has(site.id):
			label += " · Pakt"
		draw_string_outline(font, point + Vector2(9, -7), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 3, Color("17221d"))
		draw_string(font, point + Vector2(9, -7), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, TREATY if partners.has(site.id) else GOLD)
