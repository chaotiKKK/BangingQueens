extends Control
## Relief, Befehlsanzeige und aus der Simulation abgeleitete Bewegung und Treffer.

signal cell_pressed(cell: Vector2i)

const Battle = preload("res://scripts/HistoricalBattle.gd")
const Interface = preload("res://scripts/ModernInterface.gd")
const RELIEF = preload("res://shaders/field_relief.gdshader")
const STRUCTURES := {
	"training": preload("res://assets/ui/tokens/building_barracks.png"),
	"palisade": preload("res://assets/ui/tokens/building_walls.png"),
	"storage": preload("res://assets/ui/tokens/building_market.png"),
}
const UNITS := {
	"militia": preload("res://assets/ui/tokens/unit_levy.png"),
	"archers": preload("res://assets/ui/tokens/unit_archer.png"),
	"guards": preload("res://assets/ui/tokens/unit_knight.png"),
}
const CREST := Color("fff0bb")
const OWN := Color("99f1d8")
const ENEMY := Color("ffc0a7")
const INK := Color("171b16")
const STEP_VISUAL := 0.23
const HIT_VISUAL := 0.62

var simulation: Battle:
	set(value):
		simulation = value
		_moves.clear()
		_last_cells.clear()
		_marks.clear()
		route.clear()
		if value != null:
			for unit in value.units:
				_last_cells[unit.id] = unit.cell
		if _terrain != null:
			_load_relief()
		queue_redraw()

var show_units := false
var selected_unit := -1
var route: Array[Vector2i] = []
var inspected := Vector2i(-1, -1)
var show_heights := false:
	set(value):
		show_heights = value
		queue_redraw()
var effects_enabled := true:
	set(value):
		effects_enabled = value
		if not value:
			_moves.clear()
			_marks.clear()
		queue_redraw()

var _terrain: ColorRect
var _relief_material := ShaderMaterial.new()
var _relief_values := PackedInt32Array()
var _moves := {}
var _last_cells := {}
var _marks: Array[Dictionary] = []
var _visual_time := 0.0

func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	accessibility_name = "Schlachtfeld. Pfeile wählen eine Zone. Eingabetaste bestätigt."
	_relief_material.shader = RELIEF
	_terrain = ColorRect.new()
	_terrain.material = _relief_material
	_terrain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_terrain.show_behind_parent = true
	add_child(_terrain, false, Node.INTERNAL_MODE_BACK)
	_load_relief()
	resized.connect(_fit_relief)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)

func _load_relief() -> void:
	_terrain.visible = simulation != null
	if simulation == null:
		return
	if _relief_values != simulation.heights:
		_relief_values = simulation.heights.duplicate()
		var pixels := PackedByteArray()
		var span := maxf(1, simulation.maximum - simulation.minimum)
		for meters in _relief_values:
			pixels.append(roundi((meters - simulation.minimum) * 255 / span))
		var image := Image.create_from_data(Battle.GRID.x, Battle.GRID.y, false, Image.FORMAT_R8, pixels)
		_relief_material.set_shader_parameter("relief_map", ImageTexture.create_from_image(image))
	_relief_material.set_shader_parameter("high_contrast", Interface.appearance == 1)
	_fit_relief()

func _fit_relief() -> void:
	_terrain.position = _origin()
	_terrain.size = Vector2(Battle.GRID) * _tile_size()
	queue_redraw()

func _tile_size() -> float:
	return minf(size.x / Battle.GRID.x, size.y / Battle.GRID.y)

func _origin() -> Vector2:
	return (size - Vector2(Battle.GRID) * _tile_size()) * 0.5

func cell_rect(cell: Vector2i) -> Rect2:
	return Rect2(_origin() + Vector2(cell) * _tile_size(), Vector2.ONE * _tile_size())

func _anchor(cell: Vector2) -> Vector2:
	return _origin() + (cell + Vector2(0.5, 0.5)) * _tile_size()

func _gui_input(event: InputEvent) -> void:
	if simulation == null or _tile_size() <= 0.0:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		var cell := _pick_cell(event.position)
		if cell == cell.clamp(Vector2i.ZERO, Battle.GRID - Vector2i.ONE):
			cell_pressed.emit(cell)
		accept_event()
	elif event is InputEventKey and event.pressed:
		var direction := Vector2i(
			int(event.is_action("ui_right")) - int(event.is_action("ui_left")),
			int(event.is_action("ui_down")) - int(event.is_action("ui_up")))
		if direction != Vector2i.ZERO:
			if inspected.x < 0:
				inspected = Vector2i(4, 3)
			inspected = (inspected + direction).clamp(Vector2i.ZERO, Battle.GRID - Vector2i.ONE)
			queue_redraw()
			accept_event()
		elif event.is_action("ui_accept") and inspected.x >= 0:
			cell_pressed.emit(inspected)
			accept_event()

func _pick_cell(position_on_board: Vector2) -> Vector2i:
	var tile := _tile_size()
	var point := (position_on_board - _origin()) / tile
	var cell := Vector2i(floori(point.x), floori(point.y))
	if show_units:
		var nearest := pow(tile * 0.33, 2)
		for unit in simulation.units:
			if unit.men <= 0:
				continue
			var anchor := _anchor(_shown_cell(unit.id, unit.cell)) + Vector2(0, -tile * 0.15)
			var distance := position_on_board.distance_squared_to(anchor)
			if distance < nearest:
				nearest = distance
				cell = unit.cell
	return cell

func observe_step() -> void:
	for unit in simulation.units:
		var previous: Vector2i = _last_cells[unit.id]
		if unit.cell != previous:
			if effects_enabled:
				_moves[unit.id] = {"from": _shown_cell(unit.id, previous), "start": _visual_time}
			_last_cells[unit.id] = unit.cell
	if effects_enabled:
		for mark in simulation.impacts:
			var visible_mark := mark.duplicate()
			visible_mark.start = _visual_time
			_marks.append(visible_mark)
	refresh_route()
	queue_redraw()

func refresh_route() -> void:
	route = simulation.movement_route(selected_unit) if simulation != null else []

func _process(delta: float) -> void:
	if simulation == null or not effects_enabled or (_moves.is_empty() and _marks.is_empty()):
		return
	if simulation.paused and not simulation.finished:
		return
	_visual_time += delta
	for id in _moves.keys():
		if _visual_time - _moves[id].start >= STEP_VISUAL:
			_moves.erase(id)
	while not _marks.is_empty() and _visual_time - _marks[0].start >= HIT_VISUAL:
		_marks.pop_front()
	queue_redraw()

func _shown_cell(id: int, cell: Vector2i) -> Vector2:
	if not _moves.has(id):
		return Vector2(cell)
	var movement: Dictionary = _moves[id]
	var weight := clampf((_visual_time - movement.start) / STEP_VISUAL, 0.0, 1.0)
	return (movement.from as Vector2).lerp(Vector2(cell), smoothstep(0.0, 1.0, weight))

func _draw() -> void:
	var tile := _tile_size()
	if simulation == null or tile <= 0.0:
		return
	var font := ThemeDB.fallback_font
	var caption_size := mini(roundi(13 * Interface.text_scale), maxi(8, int(tile * 0.25)))
	var dotted := Color("ece7d133") if Interface.appearance != 1 else Color("ffffff64")
	for axis in Battle.GRID.x + 1:
		var point := _origin() + Vector2(axis * tile, 0)
		draw_line(point, point + Vector2(0, Battle.GRID.y * tile), dotted, 1)
	for axis in Battle.GRID.y + 1:
		var point := _origin() + Vector2(0, axis * tile)
		draw_line(point, point + Vector2(Battle.GRID.x * tile, 0), dotted, 1)
	_draw_border(tile)
	if show_heights and tile >= 28:
		for y in Battle.GRID.y:
			for x in Battle.GRID.x:
				var cell := Vector2i(x, y)
				_caption(font, cell_rect(cell).position + Vector2(4, caption_size + 3),
					"%d m" % simulation.height_at(cell), caption_size, Color.WHITE)
	for post in simulation.buildings:
		_draw_building(post, font, caption_size, tile)
	if inspected.x >= 0:
		draw_rect(cell_rect(inspected).grow(-2), CREST, false, 2)
	if has_focus():
		draw_rect(Rect2(_origin(), Vector2(Battle.GRID) * tile).grow(2), CREST, false, 2)
	if show_units:
		_draw_route(tile)
		for unit in simulation.units:
			if unit.men > 0:
				_draw_unit(unit, font, caption_size, tile)
		for mark in _marks:
			_draw_hit(mark, font, caption_size, tile)

func _draw_route(tile: float) -> void:
	if route.is_empty():
		return
	var unit := simulation.units[selected_unit]
	var previous := _anchor(_shown_cell(selected_unit, unit.cell))
	var line_width := maxf(2.0, tile * 0.045)
	for cell in route:
		var point := _anchor(Vector2(cell))
		draw_line(previous, point, INK, line_width + 3.0, true)
		draw_line(previous, point, CREST, line_width, true)
		draw_circle(point, line_width * 1.35, INK, true, -1, true)
		draw_circle(point, line_width * 0.8, CREST, true, -1, true)
		previous = point
	draw_arc(previous, tile * 0.15, 0, TAU, 20, INK, line_width + 2.0, true)
	draw_arc(previous, tile * 0.15, 0, TAU, 20, CREST, line_width, true)

func _draw_border(tile: float) -> void:
	var horizontal := simulation.approach_axis.x == 0
	var along := Vector2.RIGHT if horizontal else Vector2.DOWN
	var count := Battle.GRID.x if horizontal else Battle.GRID.y
	var center := cell_rect(Battle.CENTER).get_center()
	var start := center - along * (count * tile * 0.5)
	var dash := Color(CREST, 0.72 if Interface.appearance == 1 else 0.42)
	for step in count * 3:
		var point := start + along * ((step + 0.15) * tile / 3.0)
		draw_line(point, point + along * (tile * 0.18), dash, 1.5, true)

func _draw_building(post: Dictionary, font: Font, pixels: int, tile: float) -> void:
	var ink := _team_color(post.side)
	for offset in [Vector2i.ZERO, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
		var cell: Vector2i = post.cell + offset
		if simulation.building_at(cell).is_empty():
			continue
		var zone := cell_rect(cell).grow(-1.5)
		draw_rect(zone, Color(ink, 0.19 if Interface.appearance == 1 else 0.13))
		draw_rect(zone, Color(ink, 0.75 if Interface.appearance == 1 else 0.45), false, 1.25)
	var center := cell_rect(post.cell).get_center()
	var icon := Rect2(center - Vector2.ONE * tile * 0.35, Vector2.ONE * tile * 0.70)
	draw_circle(center, tile * 0.32, Color(INK, 0.88), true, -1, true)
	draw_arc(center, tile * 0.32, 0, TAU, 24, Color(ink, 0.9), 1.5, true)
	draw_texture_rect(STRUCTURES[post.kind], icon, false)
	if tile >= 43:
		_center_caption(font, center + Vector2(0, tile * 0.43), Battle.BUILDINGS[post.kind], pixels, ink)

func _draw_unit(unit: Dictionary, font: Font, pixels: int, tile: float) -> void:
	var center := _anchor(_shown_cell(unit.id, unit.cell))
	var ink := _team_color(unit.side)
	if unit.id == selected_unit and not simulation.finished and unit.focus >= 0:
		var enemy := simulation.units[unit.focus]
		if enemy.men > 0:
			var goal := _anchor(Vector2(enemy.cell))
			var from := _anchor(Vector2(route.back())) if not route.is_empty() else center
			draw_dashed_line(from, goal, ENEMY, 2, 8, true)
			draw_arc(goal, tile * 0.39, 0, TAU, 24, ENEMY, 2, true)
	var badge_center := center + Vector2(0, -tile * 0.18)
	var radius := tile * 0.22
	var border := CREST if unit.id == selected_unit else ink
	draw_circle(badge_center, radius, Color(INK, 0.96), true, -1, true)
	if unit.side == simulation.player_side:
		draw_arc(badge_center, radius, 0, TAU, 20, border, 2, true)
	else:
		var ring := PackedVector2Array([Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP])
		for i in ring.size():
			ring[i] = badge_center + ring[i] * radius * 1.12
		draw_polyline(ring, border, 2, true)
	var art := Rect2(badge_center - Vector2.ONE * radius * 0.95, Vector2.ONE * radius * 1.9)
	draw_texture_rect_region(UNITS[unit.kind], art, Rect2(25, 8, 207, 185))
	var count := str(unit.men)
	var count_width := font.get_string_size(count, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x + 8
	var base := badge_center + Vector2(0, radius * 0.77)
	draw_rect(Rect2(base - Vector2(count_width * 0.5, 0), Vector2(count_width, pixels + 3)), INK)
	_center_caption(font, base + Vector2(0, pixels), count, pixels, ink)

func _draw_hit(mark: Dictionary, font: Font, pixels: int, tile: float) -> void:
	var age := clampf((_visual_time - mark.start) / HIT_VISUAL, 0.0, 1.0)
	var from := _anchor(Vector2(mark.from))
	var to := _anchor(Vector2(mark.to))
	var shot: bool = mark.kind == "archers"
	var ink := Color("ffe5a6") if shot else Color("fff0d4")
	if shot and age < 0.55:
		var head := from.lerp(to, age / 0.55)
		draw_line(head - (to - from).normalized() * tile * 0.20, head, ink, 2, true)
	var contact := clampf((age - 0.25) * 2.0, 0.0, 1.0) if shot else age
	if not shot or age > 0.25:
		var scale := tile * lerpf(0.09, 0.37, contact)
		draw_arc(to, scale, PI * 0.15, TAU - PI * 0.15, 16, Color(ink, (1.0 - age) * 0.85), 2, true)
		var loss := _team_color(mark.side)
		_center_caption(font, to + Vector2(0, -tile * (0.32 + 0.35 * contact)), "−%d" % mark.lost,
			pixels, Color(loss, 1.0 - age))

func _team_color(side: int) -> Color:
	return OWN if simulation.player_side == side else ENEMY

func _center_caption(font: Font, point: Vector2, value: String, pixels: int, ink: Color) -> void:
	var width := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x
	_caption(font, point - Vector2(width * 0.5, 0), value, pixels, ink)

func _caption(font: Font, point: Vector2, value: String, pixels: int, ink: Color) -> void:
	draw_string_outline(font, point, value, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, 3, Color(INK, ink.a))
	draw_string(font, point, value, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, ink)
