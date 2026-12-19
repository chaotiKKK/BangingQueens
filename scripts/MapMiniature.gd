extends Control
## One miniature viewport for the active map tool. Idle mode renders one frame.
const Modes = preload("res://scripts/MapModes.gd")
const SIZE := Vector2i(136, 136)
var _viewport: SubViewport
var _pivot: Node3D
var _image: TextureRect
var _model: Node3D
var _animation: AnimationPlayer
var _tween: Tween
var current_mode := ""

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(49, 46)
	_image = TextureRect.new()
	_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_image)
	if DisplayServer.get_name() != "headless":
		_setup_viewport()
	show_mode("political", false)

func _setup_viewport() -> void:
	_viewport = SubViewport.new()
	_viewport.name = "Miniaturenbuehne"
	_viewport.size = SIZE
	_viewport.transparent_bg = true
	_viewport.own_world_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("cedce8")
	environment.environment.ambient_light_energy = 0.62
	_viewport.add_child(environment)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-48, -32, 0)
	light.light_color = Color("ffe3b3")
	light.light_energy = 1.1
	_viewport.add_child(light)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.62
	_viewport.add_child(camera)
	camera.position = Vector3(3.2, 3.7, 4.8)
	camera.look_at(Vector3(0, .79, 0))
	camera.make_current()
	_pivot = Node3D.new()
	_viewport.add_child(_pivot)
	visibility_changed.connect(_sync_render)

func show_mode(mode: String, animated: bool) -> void:
	if _image == null or mode == current_mode:
		return
	current_mode = Modes.canonical(mode)
	stop_motion()
	if _viewport == null:
		_image.texture = Modes.MINIATURES[current_mode]
		return
	if _model != null:
		_pivot.remove_child(_model)
		_model.queue_free()
		_model = null
		_animation = null
	var scene := load(Modes.MODEL_ROOT + current_mode + ".glb") as PackedScene
	if scene == null:
		_image.texture = Modes.MINIATURES[current_mode]
		_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	_model = scene.instantiate() as Node3D
	_pivot.add_child(_model)
	_animation = _model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_image.texture = _viewport.get_texture()
	var animate := animated and is_visible_in_tree()
	_pivot.rotation = Vector3(.16, -.78, -.05) if animate else Vector3.ZERO
	_pivot.position.y = -.11 if animate else 0.0
	var clip: String = Modes.MODEL_ANIMATIONS.get(current_mode, "")
	var duration := .36
	if _animation != null and _animation.has_animation(clip):
		_animation.play(clip)
		_animation.advance(0.0)
		if animate:
			duration = maxf(duration, _animation.current_animation_length)
		else:
			_animation.stop(true)
	if animate:
		_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_tween.tween_property(_pivot, "rotation", Vector3.ZERO, .36)
		_tween.tween_property(_pivot, "position:y", 0.0, .31)
		_tween.tween_interval(duration)
		_tween.finished.connect(stop_motion)
	_sync_render()

func stop_motion() -> void:
	if _animation != null and _animation.is_playing():
		_animation.seek(0.0, true)
		_animation.stop(true)
	if _tween != null:
		_tween.kill()
		_tween = null
	if _pivot != null:
		_pivot.rotation = Vector3.ZERO
		_pivot.position.y = 0.0
	_sync_render()

func _sync_render() -> void:
	if _viewport == null:
		return
	if not is_visible_in_tree() or _model == null:
		_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	elif _tween != null:
		_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	else:
		_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
