extends CanvasLayer

signal transition_midpoint
signal transition_finished

const SHADER := preload("res://shaders/pixel_transition.gdshader")

@export var cover_time: float = 0.42
@export var reveal_time: float = 0.42

var is_busy: bool = false

var _rect: ColorRect
var _mat: ShaderMaterial
var _logo_rect: TextureRect
var _active_tween: Tween = null
var _pending_action: Callable = Callable()
var _pending_cover: float = -1.0
var _pending_reveal: float = -1.0
var _pending_show_logo: bool = true
var _run_epoch: int = 0

func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS

	_mat = ShaderMaterial.new()
	_mat.shader = SHADER

	_rect = ColorRect.new()
	_rect.material = _mat
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rect)

	_logo_rect = TextureRect.new()
	var logo_tex = load("res://assets/logos/cobaem-logo.jpeg")
	if logo_tex:
		_logo_rect.texture = logo_tex
	_logo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo_rect.custom_minimum_size = Vector2(54, 80)
	_logo_rect.size = Vector2(54, 80)
	_logo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_logo_rect.modulate.a = 0.0
	add_child(_logo_rect)

	if get_viewport() and not get_viewport().size_changed.is_connected(_update_screen_size):
		get_viewport().size_changed.connect(_update_screen_size)
	_update_screen_size()

	_set_progress(1.0)
	_reveal(reveal_time, _run_epoch)

func _exit_tree() -> void:
	_run_epoch += 1
	if _active_tween and _active_tween.is_valid():
		_active_tween.kill()
	_active_tween = null
	_pending_action = Callable()
	is_busy = false
	if get_viewport() and get_viewport().size_changed.is_connected(_update_screen_size):
		get_viewport().size_changed.disconnect(_update_screen_size)

func change_scene(path: String) -> void:
	_run(func() -> void:
		if is_inside_tree() and get_tree():
			get_tree().change_scene_to_file(path)
	)

func reload_scene() -> void:
	_run(func() -> void:
		if is_inside_tree() and get_tree():
			get_tree().reload_current_scene()
	)

func transition_call(action: Callable, custom_cover: float = -1.0, custom_reveal: float = -1.0, show_logo: bool = true) -> void:
	_run(action, custom_cover, custom_reveal, show_logo)

func force_clear() -> void:
	_run_epoch += 1
	if _active_tween and _active_tween.is_valid():
		_active_tween.kill()
	_active_tween = null
	_pending_action = Callable()
	_pending_cover = -1.0
	_pending_reveal = -1.0
	_pending_show_logo = true
	if _rect:
		_rect.visible = false
		_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _mat:
		_mat.set_shader_parameter("progress", 0.0)
	if _logo_rect:
		_logo_rect.modulate.a = 0.0
	is_busy = false

func _run(action: Callable, custom_cover: float = -1.0, custom_reveal: float = -1.0, show_logo: bool = true) -> void:
	if not is_inside_tree() or get_tree() == null:
		if action.is_valid():
			action.call()
		return
	if is_busy:
		_pending_action = action
		_pending_cover = custom_cover
		_pending_reveal = custom_reveal
		_pending_show_logo = show_logo
		return
	is_busy = true
	var epoch := _run_epoch
	var c_time := maxf(0.05, custom_cover if custom_cover > 0.0 else cover_time)
	var r_time := maxf(0.05, custom_reveal if custom_reveal > 0.0 else reveal_time)
	_rect.visible = true
	_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	if _logo_rect and not show_logo:
		_logo_rect.modulate.a = 0.0

	if _active_tween and _active_tween.is_valid():
		_active_tween.kill()
	_mat.set_shader_parameter("reverse", false)
	var tw := create_tween()
	_active_tween = tw
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel(true)
	tw.tween_method(_set_progress, 0.0, 1.0, c_time) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	if _logo_rect and show_logo:
		tw.tween_property(_logo_rect, "modulate:a", 0.95, c_time)
	await tw.finished
	if epoch != _run_epoch or not is_inside_tree() or get_tree() == null:
		is_busy = false
		return

	Engine.time_scale = 1.0
	var fx = get_node_or_null("/root/Fx") if is_inside_tree() else null
	if fx and fx.has_method("reset_time_scale"):
		fx.reset_time_scale()
	var gs = get_node_or_null("/root/GameSettings") if is_inside_tree() else null
	if gs and gs.has_method("clear_all_pauses"):
		gs.clear_all_pauses()
	else:
		get_tree().paused = false
	transition_midpoint.emit()
	if action.is_valid():
		action.call()
	if epoch != _run_epoch or not is_inside_tree() or get_tree() == null:
		is_busy = false
		return
	await get_tree().process_frame
	if epoch != _run_epoch or not is_inside_tree() or get_tree() == null:
		is_busy = false
		return
	await get_tree().process_frame
	if epoch != _run_epoch or not is_inside_tree() or get_tree() == null:
		is_busy = false
		return
	_reveal(r_time, epoch)

func _reveal(r_time: float = -1.0, epoch: int = -1) -> void:
	if not is_inside_tree() or get_tree() == null:
		is_busy = false
		return
	var use_epoch := _run_epoch if epoch < 0 else epoch
	var dur := maxf(0.05, r_time if r_time > 0.0 else reveal_time)
	is_busy = true
	_rect.visible = true
	_mat.set_shader_parameter("reverse", true)
	if _active_tween and _active_tween.is_valid():
		_active_tween.kill()
	var tw := create_tween()
	_active_tween = tw
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel(true)
	tw.tween_method(_set_progress, 1.0, 0.0, dur) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if _logo_rect:
		tw.tween_property(_logo_rect, "modulate:a", 0.0, dur * 0.6)
	await tw.finished
	if use_epoch != _run_epoch or not is_inside_tree():
		is_busy = false
		return
	_rect.visible = false
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	is_busy = false
	transition_finished.emit()
	if _pending_action.is_valid():
		var next_act := _pending_action
		var next_c := _pending_cover
		var next_r := _pending_reveal
		var next_logo := _pending_show_logo
		_pending_action = Callable()
		_pending_cover = -1.0
		_pending_reveal = -1.0
		_pending_show_logo = true
		_run(next_act, next_c, next_r, next_logo)

func _set_progress(value: float) -> void:
	if _rect:
		_rect.visible = value > 0.0
	if _mat:
		_mat.set_shader_parameter("progress", value)

func _update_screen_size() -> void:
	if not is_inside_tree() or get_viewport() == null:
		return
	var vp_size := get_viewport().get_visible_rect().size
	if _mat:
		_mat.set_shader_parameter("screen_size", vp_size)
	if _logo_rect:
		_logo_rect.position = (vp_size - _logo_rect.size) * 0.5
