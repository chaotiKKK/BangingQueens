extends Node2D
## Grenzpfade bleiben bei kleinen Schwenks im lokalen Kartenraum erhalten.
const MAP_RECT := Rect2(Vector2.ZERO, Vector2(1200, 760))
const MIN_PATH_SCREEN_EXTENT := 0.75
const PATH_BOUNDS_PADDING := 0.001
const SURFACE_PADDING := Vector2(2.0, 2.0)
var _atlas
var _cache_rect := Rect2()
var _zoom := -1.0
var _line_scale := -1.0
var _lines: Array = []
var _opacity := 1.0
var _display_density := 1.0
var _surface: SubViewport
var _strokes: Node2D
var _picture: Sprite2D

func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_surface = SubViewport.new()
	_surface.name = "AtlasBoundarySurface"
	_surface.world_2d = World2D.new()
	_surface.transparent_bg = true
	_surface.disable_3d = true
	_surface.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_surface)

	_strokes = Node2D.new()
	_strokes.draw.connect(_paint_lines.bind(_strokes))
	_surface.add_child(_strokes)

	_picture = Sprite2D.new()
	_picture.centered = false
	_picture.texture = _surface.get_texture()
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var material := CanvasItemMaterial.new()
	# The transparent viewport already contains the composited stroke colour.
	material.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_picture.material = material
	_picture.hide()
	add_child(_picture)

func update_view(atlas, visible_rect: Rect2, zoom: float, map_scale: float, offset: Vector2, opacity: float = 1.0) -> void:
	position = offset
	scale = Vector2.ONE * map_scale
	var density := 1.0
	if _surface != null:
		var pixels := get_viewport().get_screen_transform().get_scale()
		density = maxf(1.0, maxf(pixels.x, pixels.y))
	var geometry_changed: bool = atlas != _atlas or not is_equal_approx(zoom, _zoom) or not is_equal_approx(map_scale, _line_scale) or not _cache_rect.encloses(visible_rect)
	if not geometry_changed and is_equal_approx(opacity, _opacity) and is_equal_approx(density, _display_density):
		return
	_opacity = opacity
	_display_density = density
	if geometry_changed:
		_atlas = atlas
		_zoom = zoom
		_line_scale = map_scale
		# Draw beyond the viewport so short pans only move the texture.
		var margin := maxf(visible_rect.size.x, visible_rect.size.y) * 0.20
		_cache_rect = visible_rect.grow(margin).intersection(MAP_RECT)
		_build_lines(atlas.visible_features(_cache_rect, zoom))
	if _surface != null:
		_refresh_surface()
	else:
		queue_redraw()

func _refresh_surface() -> void:
	if _line_scale <= 0.0 or not _cache_rect.has_area() or _lines.is_empty():
		_picture.hide()
		return
	var raster_scale := _line_scale * _display_density
	_surface.size = Vector2i((_cache_rect.size * raster_scale + SURFACE_PADDING * 2.0).ceil())
	_strokes.position = SURFACE_PADDING - _cache_rect.position * raster_scale
	_strokes.scale = Vector2.ONE * raster_scale
	_strokes.queue_redraw()
	_picture.position = _cache_rect.position - SURFACE_PADDING / raster_scale
	_picture.scale = Vector2.ONE / raster_scale
	_picture.show()
	_surface.render_target_update_mode = SubViewport.UPDATE_ONCE

func clip_line_to_rect(points: PackedVector2Array, rect: Rect2) -> Array:
	if points.size() < 2 or not rect.has_area():
		return []
	var polygon := PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
	return Geometry2D.intersect_polyline_with_polygon(points, polygon)

func _build_lines(features: Array) -> void:
	_lines.clear()
	for feature in features:
		var kind := str(feature.kind)
		if kind in ["municipality", "local_admin"] and float(feature.bounds.get_area()) * _line_scale * _line_scale < 256.0:
			continue
		for path_index in feature.paths.size():
			var reference: Array = feature.paths[path_index]
			var metadata_bounds: Variant = _path_metadata_bounds(feature, path_index)
			# Inseln bleiben binär erhalten; kleine/entfernte Komponenten werden
			# bei vorhandener Einzel-BBox bereits vor Float32-Decoding ausgelassen.
			if metadata_bounds is Rect2 and not _path_relevant(metadata_bounds):
				continue
			var points: PackedVector2Array = _atlas.path(reference)
			if points.size() < 2:
				continue
			var bounds: Rect2 = metadata_bounds if metadata_bounds is Rect2 else _decoded_bounds(points)
			if not _path_relevant(bounds):
				continue
			if _cache_rect.encloses(bounds.grow(PATH_BOUNDS_PADDING)):
				_lines.append({"kind": kind, "points": points})
			else:
				# Nur Linien schneiden; niemals künstliche Flächenkanten zeichnen.
				for part in clip_line_to_rect(points, _cache_rect):
					if part.size() >= 2:
						_lines.append({"kind": kind, "points": part})

func _path_metadata_bounds(feature: Dictionary, index: int) -> Variant:
	var values: Variant = feature.get("path_bounds")
	if not (values is Array) or index >= values.size():
		return null
	var raw: Variant = values[index]
	if not (raw is Array) or raw.size() != 4:
		return null
	for value in raw:
		if not (value is int or value is float) or not is_finite(float(value)):
			return null
	if float(raw[2]) < 0.0 or float(raw[3]) < 0.0:
		return null
	return Rect2(float(raw[0]), float(raw[1]), float(raw[2]), float(raw[3]))

func _decoded_bounds(points: PackedVector2Array) -> Rect2:
	var bounds := Rect2(points[0], Vector2.ZERO)
	for point in points:
		bounds = bounds.expand(point)
	return bounds

func _path_relevant(bounds: Rect2) -> bool:
	return maxf(bounds.size.x, bounds.size.y) * _line_scale >= MIN_PATH_SCREEN_EXTENT and bounds.grow(PATH_BOUNDS_PADDING).intersects(_cache_rect, true)

func _draw() -> void:
	if _surface == null:
		_paint_lines(self)

func _paint_lines(canvas: CanvasItem) -> void:
	if _atlas == null or _line_scale <= 0.0:
		return
	for line in _lines:
		var kind := str(line.kind)
		var width := 0.85
		var color := Color(0.17, 0.20, 0.15, 0.45)
		if kind == "country":
			width = 1.2
			color = Color(0.14, 0.17, 0.13, 0.55)
		elif kind == "district":
			width = 0.8
			color = Color(0.14, 0.17, 0.13, 0.50)
		elif kind in ["municipality", "local_admin"]:
			width = 0.6
			color = Color(0.20, 0.23, 0.18, 0.25)
		canvas.draw_polyline(line.points, Color(color, color.a * _opacity), width / _line_scale, true)
