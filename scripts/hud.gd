extends CanvasLayer
class_name HUD

signal restart_game
signal go_to_menu
signal use_item_requested

const HEART_FULL := preload("res://assets/sprites/corazon_lleno.png")
const HEART_EMPTY := preload("res://assets/sprites/corazon_vacio.png")

@onready var title_label: Label = %TitleLabel
@onready var hearts_container: HBoxContainer = %HeartsContainer
@onready var hp_bar_group: HBoxContainer = get_node_or_null("%HpBarGroup")
@onready var hp_bar: ProgressBar = get_node_or_null("%HpBar")
@onready var hp_value_label: Label = get_node_or_null("%HpValueLabel")
@onready var progress_bar: ProgressBar = %ProgressBar
@onready var runner_icon: TextureRect = %RunnerIcon
@onready var difficulty_label: Label = %DifficultyLabel
@onready var quota_label: Label = get_node_or_null("%QuotaLabel")
@onready var controls_label: Label = %ControlsLabel
@onready var intro_banner: Label = %IntroBanner
@onready var overlay: ColorRect = %Overlay
@onready var pause_panel: PanelContainer = %PausePanel
@onready var game_over_panel: PanelContainer = %GameOverPanel
@onready var boss_bar_container: PanelContainer = get_node_or_null("%BossBarContainer")
@onready var boss_name_label: Label = get_node_or_null("%BossNameLabel")
@onready var boss_hp_label: Label = get_node_or_null("%BossHpLabel")
@onready var boss_progress_bar: ProgressBar = get_node_or_null("%BossProgressBar")
@onready var game_over_stats: Label = %GameOverStats
@onready var btn_resume: Button = %BtnResume
@onready var btn_pause_menu: Button = %BtnPauseMenu
@onready var btn_pause_retry: Button = get_node_or_null("%BtnPauseRetry")
@onready var btn_pause_hud: Button = get_node_or_null("%BtnPauseHud")
@onready var btn_retry: Button = %BtnRetry
@onready var btn_menu_go: Button = %BtnGameOverMenu
@onready var sfx_game_over: AudioStreamPlayer = $SFXGameOver
@onready var sfx_ui: AudioStreamPlayer = $SFXUi
@onready var mobile_controls: MobileControls = get_node_or_null("MobileControls")

var is_game_finished: bool = false
var is_paused: bool = false
var can_pause: bool = true

var _hearts: Array[TextureRect] = []
var _shown_hp: int = -1
var _target_progress: float = 0.0
var _overlay_alpha: float = 0.6
var _panel_tweens: Dictionary = {}
var _overlay_tween: Tween
var _intro_tween: Tween
var _controls_tween: Tween
var _boss_bar_tween: Tween
var _boss_subtitle_label: Label
var _boss_subtitle_tween: Tween
var _hp_bar_tween: Tween
var _heart_scale_tweens: Dictionary = {}
var _heart_rot_tweens: Dictionary = {}
var _intro_base_y: float = 0.0
var _intro_base_y_saved: bool = false
var _adapted_touch: bool = false
var _input_hint_mode: String = "keyboard"
var _modal_safe_scale: Vector2 = Vector2.ONE
var _gameplay_ui_visible: bool = true
var btn_pause_mute: Button = null
var _inventory_panel: PanelContainer = null
var _inventory_btn: Button = null
var _inventory_badge: ColorRect = null
var _last_item_id: String = ""
var _last_item_info: Dictionary = {}
var _esperanza_container: PanelContainer = null
var _esperanza_bar: ProgressBar = null
var _esperanza_label: Label = null
var _reward_panel: PanelContainer = null
var _reward_badge: ColorRect = null
var _reward_label: Label = null
var _reward_stylebox: StyleBoxFlat = null
var _reward_active: bool = false
var _reward_base_text: String = ""
var _reward_duration: float = 0.0
var _reward_time_left: float = 0.0
var _reward_show_countdown: bool = false
var _reward_clear_on_boss: bool = false

func _ensure_nodes() -> void:
	if hearts_container == null:
		hearts_container = get_node_or_null("%HeartsContainer")
	if hp_bar_group == null:
		hp_bar_group = get_node_or_null("%HpBarGroup")
	if hp_bar == null:
		hp_bar = get_node_or_null("%HpBar")
	if hp_value_label == null:
		hp_value_label = get_node_or_null("%HpValueLabel")
	if title_label == null:
		title_label = get_node_or_null("%TitleLabel")
	if progress_bar == null:
		progress_bar = get_node_or_null("%ProgressBar")
	if runner_icon == null:
		runner_icon = get_node_or_null("%RunnerIcon")
	if difficulty_label == null:
		difficulty_label = get_node_or_null("%DifficultyLabel")
	if controls_label == null:
		controls_label = get_node_or_null("%ControlsLabel")
	if intro_banner == null:
		intro_banner = get_node_or_null("%IntroBanner")
	if quota_label == null:
		quota_label = get_node_or_null("%QuotaLabel")
	if boss_bar_container == null:
		boss_bar_container = get_node_or_null("%BossBarContainer")
	if boss_name_label == null:
		boss_name_label = get_node_or_null("%BossNameLabel")
	if boss_hp_label == null:
		boss_hp_label = get_node_or_null("%BossHpLabel")
	if boss_progress_bar == null:
		boss_progress_bar = get_node_or_null("%BossProgressBar")
	if overlay == null:
		overlay = get_node_or_null("%Overlay")
	if pause_panel == null:
		pause_panel = get_node_or_null("%PausePanel")
	if game_over_panel == null:
		game_over_panel = get_node_or_null("%GameOverPanel")
	if btn_pause_hud == null:
		btn_pause_hud = get_node_or_null("%BtnPauseHud")
	if btn_pause_retry == null:
		btn_pause_retry = get_node_or_null("%BtnPauseRetry")
	if btn_resume == null:
		btn_resume = get_node_or_null("%BtnResume")
	if btn_pause_menu == null:
		btn_pause_menu = get_node_or_null("%BtnPauseMenu")
	if btn_retry == null:
		btn_retry = get_node_or_null("%BtnRetry")
	if btn_menu_go == null:
		btn_menu_go = get_node_or_null("%BtnGameOverMenu")
	if not _adapted_touch:
		_adapt_for_touch()

func _ready() -> void:
	_ensure_nodes()
	if intro_banner and not _intro_base_y_saved:
		_intro_base_y = intro_banner.position.y
		_intro_base_y_saved = true
	_overlay_alpha = overlay.color.a
	for panel in [pause_panel, game_over_panel]:
		if panel:
			panel.visible = false
	overlay.visible = false

	btn_resume.pressed.connect(set_paused.bind(false))
	btn_pause_menu.pressed.connect(_on_menu_pressed)
	btn_retry.pressed.connect(_on_retry_pressed)
	btn_menu_go.pressed.connect(_on_menu_pressed)

	if btn_pause_hud:
		btn_pause_hud.pressed.connect(func(): set_paused(not is_paused))
		UiJuice.attach_button(btn_pause_hud, sfx_ui)
	if btn_pause_retry:
		btn_pause_retry.pressed.connect(_on_retry_pressed)
		UiJuice.attach_button(btn_pause_retry, sfx_ui)

	for btn in [btn_resume, btn_pause_menu, btn_retry, btn_menu_go]:
		UiJuice.attach_button(btn, sfx_ui)

	if pause_panel:
		var pause_vbox := pause_panel.get_node_or_null("VBoxContainer")
		if pause_vbox and pause_vbox.get_node_or_null("BtnPauseMute") == null:
			btn_pause_mute = Button.new()
			btn_pause_mute.name = "BtnPauseMute"
			btn_pause_mute.pressed.connect(_on_mute_toggle_pressed)
			pause_vbox.add_child(btn_pause_mute)
			if btn_pause_menu and btn_pause_menu.get_parent() == pause_vbox:
				pause_vbox.move_child(btn_pause_mute, btn_pause_menu.get_index())
			UiJuice.attach_button(btn_pause_mute, sfx_ui)
		for p_btn in [btn_resume, btn_pause_retry, btn_pause_mute, btn_pause_menu]:
			if p_btn:
				p_btn.size_flags_horizontal = Control.SIZE_FILL
				p_btn.custom_minimum_size = Vector2(200, 36)
	_refresh_pause_mute_label()
	_refresh_pause_gender_subtitle()

	if mobile_controls:
		mobile_controls.pause_requested.connect(func(): set_paused(not is_paused))
		if mobile_controls.has_signal("touch_mode_changed"):
			mobile_controls.touch_mode_changed.connect(_on_touch_mode_changed)

	if not Input.joy_connection_changed.is_connected(_on_joy_connection_changed):
		Input.joy_connection_changed.connect(_on_joy_connection_changed)

	_adapt_for_touch()
	_ensure_inventory_ui()
	_ensure_reward_ui()
	_update_safe_area()
	if is_inside_tree() and get_viewport():
		if not get_viewport().size_changed.is_connected(_update_safe_area):
			get_viewport().size_changed.connect(_update_safe_area)

func _exit_tree() -> void:
	if Input.joy_connection_changed.is_connected(_on_joy_connection_changed):
		Input.joy_connection_changed.disconnect(_on_joy_connection_changed)
	if get_viewport() and get_viewport().size_changed.is_connected(_update_safe_area):
		get_viewport().size_changed.disconnect(_update_safe_area)
	_kill_all_tweens()
	if is_paused:
		is_paused = false
		var gs = get_node_or_null("/root/GameSettings")
		if gs:
			if gs.has_method("release_pause"):
				gs.release_pause(&"hud")
			if gs.has_method("duck_music"):
				gs.duck_music(false)

func _kill_all_tweens() -> void:
	for tw in [_overlay_tween, _intro_tween, _controls_tween, _boss_bar_tween, _boss_subtitle_tween, _hp_bar_tween]:
		if tw and tw.is_valid():
			tw.kill()
	for tw in _heart_scale_tweens.values():
		if tw and tw.is_valid():
			tw.kill()
	for tw in _heart_rot_tweens.values():
		if tw and tw.is_valid():
			tw.kill()
	for tw in _panel_tweens.values():
		if tw and tw.is_valid():
			tw.kill()
	_heart_scale_tweens.clear()
	_heart_rot_tweens.clear()
	_panel_tweens.clear()

func _sync_runner_icon() -> void:
	if progress_bar == null or runner_icon == null:
		return
	var ratio := progress_bar.value / 100.0
	runner_icon.position.x = roundf(progress_bar.size.x * ratio - runner_icon.size.x * 0.5)
	if runner_icon.visible:
		runner_icon.position.y = -9.0

func _process(delta: float) -> void:
	if _reward_active and _reward_duration > 0.0:
		_reward_time_left -= delta
		if _reward_time_left <= 0.0:
			clear_reward_status()
		elif _reward_show_countdown and _reward_label and is_instance_valid(_reward_label):
			_reward_label.text = "★ %s (%.1fs)" % [_reward_base_text, maxf(0.0, _reward_time_left)]
			_position_reward_panel()

	if progress_bar == null or runner_icon == null:
		_ensure_nodes()
	if progress_bar == null or runner_icon == null:
		return
	if absf(progress_bar.value - _target_progress) > 0.05:
		progress_bar.value = lerpf(progress_bar.value, _target_progress, 1.0 - exp(-10.0 * delta))
		_sync_runner_icon()
	elif progress_bar.value != _target_progress:
		progress_bar.value = _target_progress
		_sync_runner_icon()

func _has_active_cutscene() -> bool:
	for child in get_children():
		if child is StoryCutscene and child.visible:
			return true
	return false

func _unhandled_input(event: InputEvent) -> void:
	if not is_inside_tree():
		return
	if _has_active_cutscene():
		return
	var st = get_node_or_null("/root/SceneTransition")
	if st and st.is_busy:
		return

	var handled := false

	if event is InputEventKey and event.pressed and not event.is_echo():
		if not _is_touch_active():
			_set_input_hint_mode("keyboard")
		var key: int = event.keycode
		handled = true
		if is_game_finished:
			if key == KEY_R or key == KEY_ENTER or key == KEY_KP_ENTER:
				_on_retry_pressed()
			elif key == KEY_ESCAPE:
				_on_menu_pressed()
			else:
				handled = false
		elif is_paused:
			if key == KEY_ESCAPE or key == KEY_P:
				set_paused(false)
			elif key == KEY_R:
				_on_retry_pressed()
			elif key == KEY_M:
				_on_menu_pressed()
			elif key == KEY_V:
				_on_mute_toggle_pressed()
			else:
				handled = false
		elif can_pause:
			if key == KEY_ESCAPE or key == KEY_P:
				set_paused(true)
			else:
				handled = false
		else:
			handled = false

	elif event is InputEventJoypadButton and event.pressed and not event.is_echo():
		_set_input_hint_mode("gamepad")
		var btn_idx: int = event.button_index
		handled = true
		if is_game_finished:
			if btn_idx == JOY_BUTTON_A or btn_idx == JOY_BUTTON_START:
				_on_retry_pressed()
			elif btn_idx == JOY_BUTTON_B or btn_idx == JOY_BUTTON_BACK:
				_on_menu_pressed()
			else:
				handled = false
		elif is_paused:
			if btn_idx == JOY_BUTTON_B or btn_idx == JOY_BUTTON_START:
				set_paused(false)
			elif btn_idx == JOY_BUTTON_Y or btn_idx == JOY_BUTTON_BACK:
				_on_menu_pressed()
			else:
				handled = false
		elif can_pause:
			if btn_idx == JOY_BUTTON_START:
				set_paused(true)
			else:
				handled = false
		else:
			handled = false

	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.45:
		_set_input_hint_mode("gamepad")

	if handled and get_viewport():
		get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	var is_transitioning := false
	if is_inside_tree():
		var st = get_node_or_null("/root/SceneTransition")
		is_transitioning = st.is_busy if st else false
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED:
			if can_pause and not is_game_finished and not is_paused and not is_transitioning:
				set_paused(true)
		NOTIFICATION_WM_GO_BACK_REQUEST:
			for child in get_children():
				if child is StoryCutscene or child.has_method("_skip_cutscene"):
					child._skip_cutscene()
					return
			if is_game_finished:
				_on_menu_pressed()
			elif is_paused:
				set_paused(false)
			elif can_pause:
				set_paused(true)

func _update_safe_area() -> void:
	if not is_inside_tree() or get_viewport() == null:
		return
	_ensure_nodes()
	var vp_size := get_viewport().get_visible_rect().size
	var insets := MobileControls.get_safe_insets_for_viewport(get_viewport(), 6.0)
	var avail_w := maxf(260.0, vp_size.x - insets.position.x - insets.size.x)
	var avail_h := maxf(200.0, vp_size.y - insets.position.y - insets.size.y)

	var btn_w := 88.0
	if btn_pause_hud:
		btn_w = btn_pause_hud.custom_minimum_size.x if btn_pause_hud.custom_minimum_size.x > 0 else 88.0
		var btn_h := btn_pause_hud.custom_minimum_size.y if btn_pause_hud.custom_minimum_size.y > 0 else 44.0
		btn_pause_hud.offset_right = -insets.size.x
		btn_pause_hud.offset_left = -insets.size.x - btn_w
		btn_pause_hud.offset_top = insets.position.y
		btn_pause_hud.offset_bottom = insets.position.y + btn_h

	var top_panel: Control = get_node_or_null("%TopPanel")
	if top_panel:
		top_panel.offset_left = insets.position.x
		top_panel.offset_top = insets.position.y
		top_panel.offset_right = -(insets.size.x + btn_w + 8.0)
		top_panel.offset_bottom = insets.position.y + 44.0

	var top_bar_w := vp_size.x - insets.position.x - (insets.size.x + btn_w + 8.0)
	if progress_bar:
		progress_bar.custom_minimum_size.x = 68.0 if top_bar_w < 660.0 else 96.0
	if title_label:
		title_label.custom_minimum_size.x = 74.0 if top_bar_w < 620.0 else (88.0 if top_bar_w < 680.0 else (138.0 if top_bar_w >= 760.0 else 112.0))
	if difficulty_label:
		difficulty_label.visible = top_bar_w >= 760.0
	if hp_bar:
		hp_bar.custom_minimum_size = Vector2(44.0, 12.0) if top_bar_w < 640.0 else Vector2(56.0, 14.0)
	var heart_sz := Vector2(16, 16) if top_bar_w < 640.0 else Vector2(20, 20)
	for h_icon in _hearts:
		if is_instance_valid(h_icon):
			h_icon.custom_minimum_size = heart_sz
			h_icon.pivot_offset = heart_sz * 0.5

	var boss_half_w := minf(170.0, avail_w * 0.46)
	if boss_bar_container:
		boss_bar_container.offset_left = -boss_half_w
		boss_bar_container.offset_right = boss_half_w
		boss_bar_container.offset_top = insets.position.y + 48.0
		boss_bar_container.offset_bottom = insets.position.y + 82.0

	var boss_left_x := vp_size.x * 0.5 - boss_half_w
	var compact_inv_row := (boss_left_x - insets.position.x) < 168.0
	if _inventory_panel:
		_inventory_panel.position = Vector2(insets.position.x, insets.position.y + (86.0 if compact_inv_row else 48.0))
	_position_reward_panel(vp_size, insets, compact_inv_row)
	if _esperanza_container:
		var esp_w := minf(260.0, avail_w * 0.56)
		var esp_y := insets.position.y + (118.0 if compact_inv_row else 86.0)
		_esperanza_container.position = Vector2(vp_size.x * 0.5 - esp_w * 0.5, esp_y)
		_esperanza_container.size = Vector2(esp_w, 26.0)

	if controls_label:
		var bottom_inset := maxf(6.0, insets.size.y)
		controls_label.offset_left = insets.position.x + 10.0
		controls_label.offset_right = -insets.size.x - 10.0
		controls_label.offset_bottom = -bottom_inset
		controls_label.offset_top = -bottom_inset - 34.0
		controls_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		controls_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		controls_label.add_theme_constant_override("outline_size", 5)
		controls_label.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.10, 0.96))
		if not controls_label.has_theme_stylebox_override("normal"):
			var ctrl_sb := StyleBoxFlat.new()
			ctrl_sb.bg_color = Color(0.05, 0.07, 0.12, 0.62)
			ctrl_sb.set_corner_radius_all(6)
			ctrl_sb.content_margin_left = 8
			ctrl_sb.content_margin_right = 8
			ctrl_sb.content_margin_top = 3
			ctrl_sb.content_margin_bottom = 3
			controls_label.add_theme_stylebox_override("normal", ctrl_sb)

	var modal_s := minf(1.0, minf((avail_w - 16.0) / 540.0, (avail_h - 16.0) / 330.0))
	_modal_safe_scale = Vector2(maxf(0.68, modal_s), maxf(0.68, modal_s))
	for panel in [pause_panel, game_over_panel]:
		if panel and panel.visible:
			panel.pivot_offset = panel.size * 0.5
			panel.scale = _modal_safe_scale

	_refresh_controls_footer(avail_w)

func _is_touch_active() -> bool:
	if mobile_controls and mobile_controls.visible:
		return true
	return MobileControls.is_touch_device()

func _on_touch_mode_changed(touch_active: bool) -> void:
	_adapted_touch = false
	_input_hint_mode = "touch" if touch_active else ("gamepad" if not Input.get_connected_joypads().is_empty() else "keyboard")
	_adapt_for_touch()

func _on_joy_connection_changed(_device: int, _connected: bool) -> void:
	if _is_touch_active():
		return
	_input_hint_mode = "gamepad" if not Input.get_connected_joypads().is_empty() else "keyboard"
	_refresh_controls_footer()

func _set_input_hint_mode(mode: String) -> void:
	if _input_hint_mode == mode:
		return
	_input_hint_mode = mode
	_refresh_controls_footer()

func _refresh_controls_footer(avail_w: float = -1.0) -> void:
	if controls_label == null:
		return
	if avail_w < 0.0:
		if is_inside_tree() and get_viewport():
			var vp_size := get_viewport().get_visible_rect().size
			var insets := MobileControls.get_safe_insets_for_viewport(get_viewport(), 6.0)
			avail_w = maxf(260.0, vp_size.x - insets.position.x - insets.size.x)
		else:
			avail_w = 800.0

	var mode := "touch" if _is_touch_active() else _input_hint_mode
	match mode:
		"touch":
			if avail_w >= 640.0:
				controls_label.add_theme_font_size_override("font_size", 11)
				controls_label.text = "Izq: mover · Der: virtud · PULSO · ÍTEM · FOCUS · Pausa ↗"
			else:
				controls_label.add_theme_font_size_override("font_size", 10)
				controls_label.text = "Izq: mover · Der: virtud · PULSO · ÍTEM"
		"gamepad":
			if avail_w >= 640.0:
				controls_label.add_theme_font_size_override("font_size", 11)
				controls_label.text = "Stick Izq: mover · Der/A: virtud · X: pulso · Y: ítem · LB: enfoque · Start: pausa"
			else:
				controls_label.add_theme_font_size_override("font_size", 10)
				controls_label.text = "Stick Izq: mover · A: virtud · Y: ítem · Start: pausa"
		_:
			if avail_w >= 680.0:
				controls_label.add_theme_font_size_override("font_size", 12)
				controls_label.text = "WASD: mover · Espacio: virtud · E: pulso · Q: ítem · Shift: enfoque · Esc: pausa"
			else:
				controls_label.add_theme_font_size_override("font_size", 10)
				controls_label.text = "WASD: mover · Espacio: virtud · E: pulso · Q: ítem · Esc: pausa"

func _adapt_for_touch() -> void:
	if _adapted_touch:
		return
	_adapted_touch = true
	var is_touch := _is_touch_active()
	if is_touch:
		_input_hint_mode = "touch"
		if btn_resume:
			btn_resume.text = "Continuar ▶"
		if btn_pause_retry:
			btn_pause_retry.text = "Reiniciar nivel ↺"
		if btn_pause_menu:
			btn_pause_menu.text = "Menú principal ⌂"
		if btn_retry:
			btn_retry.text = "Reintentar ↺"
		if btn_menu_go:
			btn_menu_go.text = "Menú principal ⌂"
	else:
		if _input_hint_mode == "touch":
			_input_hint_mode = "gamepad" if not Input.get_connected_joypads().is_empty() else "keyboard"
		elif not Input.get_connected_joypads().is_empty():
			_input_hint_mode = "gamepad"
		if btn_resume:
			btn_resume.text = "Continuar (Esc)"
		if btn_pause_retry:
			btn_pause_retry.text = "Reiniciar nivel (R)"
		if btn_pause_menu:
			btn_pause_menu.text = "Menú principal (M)"
		if btn_retry:
			btn_retry.text = "Reintentar (Enter / R)"
		if btn_menu_go:
			btn_menu_go.text = "Menú principal (Esc)"
	if _inventory_panel:
		_inventory_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE if is_touch else Control.MOUSE_FILTER_PASS
	if _inventory_btn:
		_inventory_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE if is_touch else Control.MOUSE_FILTER_STOP
	_refresh_pause_mute_label()
	update_inventory_slot(_last_item_id, _last_item_info)
	_refresh_controls_footer()

func set_paused(paused: bool) -> void:
	if paused and not can_pause:
		return
	if paused == is_paused or is_game_finished:
		return
	is_paused = paused
	var gs = get_node_or_null("/root/GameSettings") if is_inside_tree() else null
	if gs and gs.has_method("request_pause") and gs.has_method("release_pause"):
		if paused:
			gs.request_pause(&"hud")
		else:
			gs.release_pause(&"hud")
	elif is_inside_tree() and get_tree():
		get_tree().paused = paused
	if gs and gs.has_method("duck_music"):
		gs.duck_music(paused)
	if paused:
		_refresh_pause_mute_label()
		_refresh_pause_gender_subtitle()
		if mobile_controls:
			mobile_controls.deactivate()
		_show_panel(pause_panel, btn_resume)
	else:
		if pause_panel:
			pause_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hide_panel(pause_panel)
		if mobile_controls:
			mobile_controls.activate()

func _on_mute_toggle_pressed() -> void:
	var gs = get_node_or_null("/root/GameSettings") if is_inside_tree() else null
	if gs and gs.has_method("toggle_mute"):
		gs.toggle_mute()
	_refresh_pause_mute_label()

func _refresh_pause_mute_label() -> void:
	if btn_pause_mute == null:
		return
	var gs = get_node_or_null("/root/GameSettings") if is_inside_tree() else null
	var is_muted := bool(gs.get("muted")) if gs else false
	if _is_touch_active():
		btn_pause_mute.text = "Audio: Silencio" if is_muted else "Audio: Activo"
	else:
		btn_pause_mute.text = "Audio: Silencio (V)" if is_muted else "Audio: Activo (V)"

func _refresh_pause_gender_subtitle() -> void:
	if pause_panel == null:
		return
	var sub_lbl := pause_panel.get_node_or_null("VBoxContainer/Subtitle") as Label
	if sub_lbl == null:
		return
	var gs = get_node_or_null("/root/GameSettings") if is_inside_tree() else null
	var is_fem := gs != null and int(gs.get("selected_character")) == 1
	if sub_lbl:
		sub_lbl.text = "Respira hondo, campeona escolar." if is_fem else "Respira hondo, campeón escolar."
	if runner_icon:
		runner_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		runner_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		runner_icon.texture = load("res://assets/characters/Femenino/idle.png") if is_fem else load("res://assets/characters/Masculino/idle.png")

func set_difficulty_text(diff_name: String) -> void:
	_ensure_nodes()
	if difficulty_label:
		difficulty_label.text = "Dificultad: %s" % diff_name

func set_level_title(title: String) -> void:
	_ensure_nodes()
	if title_label:
		title_label.clip_text = true
		title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var compact := title
		var paren_idx := compact.find("(")
		if paren_idx > 0:
			compact = compact.substr(0, paren_idx).strip_edges()
		var dash_idx := compact.find(" — ")
		if dash_idx > 0:
			compact = compact.substr(0, dash_idx).strip_edges()
		var comma_idx := compact.find(",")
		if comma_idx > 0:
			compact = compact.substr(0, comma_idx).strip_edges()
		var slash_idx := compact.find(" / ")
		if slash_idx > 0:
			compact = compact.substr(0, slash_idx).strip_edges()
		compact = compact.replace("Escenario ", "Esc. ")
		compact = compact.replace("Cancha de Usos Múltiples", "Cancha Deportiva")
		compact = compact.replace("Laboratorio de Usos Múltiples", "Laboratorio")
		compact = compact.replace("Sala Cívica de Asambleas", "Sala Cívica")
		compact = compact.replace("Biblioteca Escolar", "Biblioteca")
		compact = compact.replace("Taller de Cómputo", "Cómputo")
		title_label.text = compact
		title_label.tooltip_text = title

func reset_state() -> void:
	_ensure_nodes()
	is_game_finished = false
	is_paused = false
	var gs = get_node_or_null("/root/GameSettings") if is_inside_tree() else null
	if gs:
		if gs.has_method("release_pause"):
			gs.release_pause(&"hud")
		if gs.has_method("duck_music"):
			gs.duck_music(false)
	_shown_hp = -1
	_target_progress = 0.0
	for tw in [_overlay_tween, _intro_tween, _controls_tween, _boss_bar_tween, _boss_subtitle_tween, _hp_bar_tween]:
		if tw and tw.is_valid():
			tw.kill()
	for panel in [pause_panel, game_over_panel]:
		if panel:
			panel.visible = false
	if overlay:
		overlay.visible = false
	if intro_banner:
		intro_banner.visible = false
	if controls_label:
		controls_label.modulate.a = 1.0
	if boss_bar_container:
		boss_bar_container.visible = false
	update_esperanza_bar(0.0)
	clear_reward_status()
	if quota_label:
		quota_label.text = ""
	if mobile_controls:
		mobile_controls.activate()

func _ensure_inventory_ui() -> void:
	if _inventory_panel == null:
		_inventory_panel = PanelContainer.new()
		_inventory_panel.name = "InventorySlotPanel"
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.08, 0.10, 0.16, 0.86)
		sb.border_color = Color(0.65, 0.72, 0.85, 0.85)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(4)
		sb.content_margin_left = 6
		sb.content_margin_right = 6
		sb.content_margin_top = 3
		sb.content_margin_bottom = 3
		_inventory_panel.add_theme_stylebox_override("panel", sb)

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 6)
		_inventory_panel.add_child(hbox)

		_inventory_badge = ColorRect.new()
		_inventory_badge.custom_minimum_size = Vector2(12, 12)
		_inventory_badge.color = Color(0.32, 0.36, 0.45)
		hbox.add_child(_inventory_badge)

		_inventory_btn = Button.new()
		_inventory_btn.name = "BtnInventoryUse"
		_inventory_btn.flat = true
		_inventory_btn.focus_mode = Control.FOCUS_NONE
		_inventory_btn.add_theme_font_size_override("font_size", 11)
		_inventory_btn.text = "ÍTEM [Q]: Vacío"
		_inventory_btn.pressed.connect(func(): use_item_requested.emit())
		hbox.add_child(_inventory_btn)
		add_child(_inventory_panel)

	if _esperanza_container == null:
		_esperanza_container = PanelContainer.new()
		_esperanza_container.name = "EsperanzaBarContainer"
		_esperanza_container.visible = false
		var esb := StyleBoxFlat.new()
		esb.bg_color = Color(0.18, 0.14, 0.04, 0.92)
		esb.border_color = Color(1.0, 0.88, 0.25, 0.96)
		esb.set_border_width_all(2)
		esb.set_corner_radius_all(4)
		esb.content_margin_left = 8
		esb.content_margin_right = 8
		esb.content_margin_top = 3
		esb.content_margin_bottom = 3
		_esperanza_container.add_theme_stylebox_override("panel", esb)

		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 2)
		_esperanza_container.add_child(vbox)

		_esperanza_label = Label.new()
		_esperanza_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_esperanza_label.add_theme_font_size_override("font_size", 10)
		_esperanza_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.55))
		vbox.add_child(_esperanza_label)

		_esperanza_bar = ProgressBar.new()
		_esperanza_bar.custom_minimum_size = Vector2(200, 7)
		_esperanza_bar.show_percentage = false
		_esperanza_bar.max_value = 15.0
		_esperanza_bar.value = 0.0
		vbox.add_child(_esperanza_bar)
		add_child(_esperanza_container)

func _ensure_reward_ui() -> void:
	if _reward_panel != null and is_instance_valid(_reward_panel):
		return
	_reward_panel = PanelContainer.new()
	_reward_panel.name = "RewardStatusPanel"
	_reward_panel.visible = false
	_reward_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reward_stylebox = StyleBoxFlat.new()
	_reward_stylebox.bg_color = Color(0.07, 0.09, 0.14, 0.90)
	_reward_stylebox.border_color = Color(1.0, 0.88, 0.30, 0.92)
	_reward_stylebox.set_border_width_all(2)
	_reward_stylebox.corner_detail = 1
	_reward_stylebox.anti_aliasing = false
	_reward_stylebox.content_margin_left = 7
	_reward_stylebox.content_margin_right = 8
	_reward_stylebox.content_margin_top = 3
	_reward_stylebox.content_margin_bottom = 3
	_reward_panel.add_theme_stylebox_override("panel", _reward_stylebox)

	var hbox := HBoxContainer.new()
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_theme_constant_override("separation", 6)
	_reward_panel.add_child(hbox)

	_reward_badge = ColorRect.new()
	_reward_badge.custom_minimum_size = Vector2(10, 10)
	_reward_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_reward_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reward_badge.color = Color(1.0, 0.88, 0.30)
	hbox.add_child(_reward_badge)

	_reward_label = Label.new()
	_reward_label.name = "RewardStatusLabel"
	_reward_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reward_label.add_theme_font_size_override("font_size", 11)
	_reward_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.78))
	_reward_label.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.08, 1.0))
	_reward_label.add_theme_constant_override("outline_size", 3)
	hbox.add_child(_reward_label)
	add_child(_reward_panel)

func _position_reward_panel(vp_size: Vector2 = Vector2.ZERO, insets: Rect2 = Rect2(), compact_row_override: int = -1) -> void:
	if _reward_panel == null or not is_instance_valid(_reward_panel):
		return
	var sz := vp_size
	var ins := insets
	if sz.x <= 1.0 or sz.y <= 1.0:
		if is_inside_tree() and get_viewport():
			sz = get_viewport().get_visible_rect().size
			ins = MobileControls.get_safe_insets_for_viewport(get_viewport(), 6.0)
		else:
			sz = Vector2(800.0, 450.0)
			ins = Rect2(6.0, 6.0, 6.0, 6.0)
	var avail_w := maxf(260.0, sz.x - ins.position.x - ins.size.x)
	var boss_half_w := minf(170.0, avail_w * 0.46)
	var compact_row := ((sz.x * 0.5 - boss_half_w) - ins.position.x) < 168.0
	if compact_row_override >= 0:
		compact_row = compact_row_override == 1
	var min_sz := _reward_panel.get_combined_minimum_size()
	var panel_w := maxf(min_sz.x, 120.0)
	var pos_x := maxf(ins.position.x, sz.x - ins.size.x - panel_w)
	var pos_y := ins.position.y + (86.0 if compact_row else 48.0)
	_reward_panel.position = Vector2(pos_x, pos_y)
	_reward_panel.size = Vector2(panel_w, maxf(min_sz.y, 24.0))

func show_reward_status(label_text: String, accent_color: Color = Color(1.0, 0.88, 0.30), duration: float = 0.0, show_countdown: bool = false, clear_on_boss: bool = false) -> void:
	_ensure_nodes()
	_ensure_reward_ui()
	var clean := label_text.strip_edges()
	if clean.is_empty():
		clear_reward_status()
		return
	_reward_active = true
	_reward_base_text = clean
	_reward_duration = maxf(0.0, duration)
	_reward_time_left = _reward_duration
	_reward_show_countdown = show_countdown and _reward_duration > 0.0
	_reward_clear_on_boss = clear_on_boss
	if _reward_stylebox:
		_reward_stylebox.border_color = accent_color
	if _reward_badge:
		_reward_badge.color = accent_color
	if _reward_label:
		if _reward_show_countdown:
			_reward_label.text = "★ %s (%.1fs)" % [_reward_base_text, _reward_time_left]
		else:
			_reward_label.text = "★ %s" % _reward_base_text
		_reward_label.add_theme_color_override("font_color", accent_color.lerp(Color.WHITE, 0.45))
	if _reward_panel:
		_reward_panel.visible = _gameplay_ui_visible
		_position_reward_panel()

func clear_reward_status() -> void:
	_reward_active = false
	_reward_base_text = ""
	_reward_duration = 0.0
	_reward_time_left = 0.0
	_reward_show_countdown = false
	_reward_clear_on_boss = false
	if _reward_panel and is_instance_valid(_reward_panel):
		_reward_panel.visible = false

func get_active_reward_text() -> String:
	if _reward_active and _reward_label and is_instance_valid(_reward_label):
		return _reward_label.text
	return ""

func set_gameplay_ui_visible(visible_flag: bool) -> void:
	_ensure_nodes()
	_gameplay_ui_visible = visible_flag
	var top_panel := get_node_or_null("%TopPanel") as Control
	if top_panel:
		top_panel.visible = visible_flag
	if btn_pause_hud:
		btn_pause_hud.visible = visible_flag
	if controls_label:
		controls_label.visible = visible_flag
	if _inventory_panel:
		_inventory_panel.visible = visible_flag
	if _reward_panel:
		_reward_panel.visible = visible_flag and _reward_active
	if _esperanza_container and not visible_flag:
		_esperanza_container.visible = false

func update_pulse_cooldown(remaining: float, max_cd: float) -> void:
	if mobile_controls and mobile_controls.has_method("set_pulse_cooldown"):
		mobile_controls.set_pulse_cooldown(remaining, max_cd)

func update_inventory_slot(item_id: String, item_info: Dictionary = {}) -> void:
	_ensure_nodes()
	_ensure_inventory_ui()
	_last_item_id = item_id
	_last_item_info = item_info.duplicate() if not item_info.is_empty() else {}
	if _inventory_btn == null or _inventory_badge == null:
		return
	var is_touch := _is_touch_active()
	var prefix := "ÍTEM" if is_touch else "ÍTEM [Q]"
	var mobile_short := ""
	var col := Color(1.0, 0.88, 0.25)
	if item_id.is_empty():
		_inventory_btn.text = "%s: Vacío" % prefix
		_inventory_btn.modulate = Color(0.75, 0.78, 0.86)
		_inventory_badge.color = Color(0.32, 0.36, 0.45)
	else:
		var item_name := str(item_info.get("short", item_id.to_upper()))
		col = item_info.get("color", Color(1.0, 0.88, 0.25))
		_inventory_btn.text = "★ %s" % item_name if is_touch else "%s: %s ★" % [prefix, item_name]
		_inventory_btn.modulate = col
		_inventory_badge.color = col
		match item_id:
			"esperanza": mobile_short = "ESP★"
			"heart": mobile_short = "VIDA"
			"shield": mobile_short = "ESC"
			_: mobile_short = item_name.substr(0, mini(5, item_name.length()))
	if _inventory_panel:
		_inventory_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE if is_touch else Control.MOUSE_FILTER_PASS
	if _inventory_btn:
		_inventory_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE if is_touch else Control.MOUSE_FILTER_STOP
	if mobile_controls:
		if mobile_controls.has_method("set_item_state"):
			mobile_controls.set_item_state(item_id, mobile_short, col)
		else:
			mobile_controls.set("has_item_available", not item_id.is_empty())
			mobile_controls.queue_redraw()

func update_esperanza_bar(remaining: float, duration: float = 15.0) -> void:
	_ensure_nodes()
	_ensure_inventory_ui()
	if _esperanza_container == null:
		return
	if remaining <= 0.01:
		_esperanza_container.visible = false
		return
	_esperanza_container.visible = true
	if _esperanza_bar:
		_esperanza_bar.max_value = maxf(1.0, duration)
		_esperanza_bar.value = remaining
	if _esperanza_label:
		_esperanza_label.text = "★ ESPERANZA: %.1fs — JEFE INDEFENSO ★" % remaining

func update_quota(defeated: int, quota: int) -> void:
	_ensure_nodes()
	if quota_label:
		if defeated >= quota:
			quota_label.text = "Jefe en el área"
			quota_label.modulate = Color(0.92, 0.48, 0.52)
		else:
			quota_label.text = "Antivalores: %d/%d" % [defeated, quota]
			quota_label.modulate = Color(0.88, 0.9, 0.94)

func set_boss_defeated(needs_classroom: bool = false) -> void:
	_ensure_nodes()
	if quota_label:
		if needs_classroom:
			quota_label.text = "Limpiar salón"
			quota_label.modulate = Color(1.0, 0.88, 0.38)
		else:
			quota_label.text = "Meta abierta"
			quota_label.modulate = Color(0.45, 0.98, 0.58)

func show_boss_bar(boss_name: String, current_hp: int, max_hp: int) -> void:
	_ensure_nodes()
	if _reward_active and _reward_clear_on_boss:
		clear_reward_status()
	if _boss_bar_tween and _boss_bar_tween.is_valid():
		_boss_bar_tween.kill()
	if boss_bar_container:
		boss_bar_container.visible = true
		boss_bar_container.modulate.a = 0.0
		_boss_bar_tween = create_tween()
		_boss_bar_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_boss_bar_tween.tween_property(boss_bar_container, "modulate:a", 1.0, 0.3)
	if boss_name_label:
		boss_name_label.text = "Armonía · %s" % boss_name
	update_boss_bar(current_hp, max_hp)

func update_boss_bar(current_hp: int, max_hp: int) -> void:
	_ensure_nodes()
	var safe_max := maxi(1, max_hp)
	var rem_ratio := clampf(float(maxi(0, current_hp)) / float(safe_max), 0.0, 1.0)
	var calm_ratio := 1.0 - rem_ratio
	var calm_pct := 100 if current_hp <= 0 else (0 if current_hp >= safe_max else clampi(int(round(calm_ratio * 100.0)), 1, 99))
	if boss_progress_bar:
		boss_progress_bar.max_value = 100.0
		boss_progress_bar.value = float(calm_pct)
		if calm_ratio >= 0.70:
			boss_progress_bar.modulate = Color(0.35, 0.96, 0.65)
		elif calm_ratio >= 0.35:
			boss_progress_bar.modulate = Color(0.42, 0.88, 1.0)
		else:
			boss_progress_bar.modulate = Color(0.72, 0.56, 0.95)
	if boss_hp_label:
		boss_hp_label.text = "%d%%" % calm_pct

func show_boss_subtitle(text: String, duration: float = 2.0) -> void:
	if text.strip_edges().is_empty():
		return
	if _boss_subtitle_label == null or not is_instance_valid(_boss_subtitle_label):
		_boss_subtitle_label = Label.new()
		_boss_subtitle_label.name = "BossSubtitleLabel"
		_boss_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_boss_subtitle_label.anchor_left = 0.5
		_boss_subtitle_label.anchor_right = 0.5
		_boss_subtitle_label.offset_left = -220.0
		_boss_subtitle_label.offset_right = 220.0
		_boss_subtitle_label.offset_top = 86.0
		_boss_subtitle_label.offset_bottom = 108.0
		_boss_subtitle_label.add_theme_font_size_override("font_size", 11)
		_boss_subtitle_label.add_theme_color_override("font_color", Color(0.95, 0.96, 0.86))
		_boss_subtitle_label.add_theme_color_override("font_outline_color", Color(0.06, 0.06, 0.12))
		_boss_subtitle_label.add_theme_constant_override("outline_size", 4)
		add_child(_boss_subtitle_label)
	var top_base := boss_bar_container.offset_bottom + 4.0 if boss_bar_container else 86.0
	_boss_subtitle_label.offset_top = top_base
	_boss_subtitle_label.offset_bottom = top_base + 22.0
	_boss_subtitle_label.text = text.left(54)
	_boss_subtitle_label.visible = true
	_boss_subtitle_label.modulate.a = 1.0
	if _boss_subtitle_tween and _boss_subtitle_tween.is_valid():
		_boss_subtitle_tween.kill()
	_boss_subtitle_tween = create_tween()
	_boss_subtitle_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_boss_subtitle_tween.tween_interval(maxf(0.5, duration - 0.35))
	_boss_subtitle_tween.tween_property(_boss_subtitle_label, "modulate:a", 0.0, 0.35)
	_boss_subtitle_tween.tween_callback(func():
		if _boss_subtitle_label and is_instance_valid(_boss_subtitle_label):
			_boss_subtitle_label.visible = false
	)

func hide_boss_bar(immediate: bool = false) -> void:
	_ensure_nodes()
	if _boss_subtitle_tween and _boss_subtitle_tween.is_valid():
		_boss_subtitle_tween.kill()
	if _boss_subtitle_label and is_instance_valid(_boss_subtitle_label):
		_boss_subtitle_label.visible = false
	if _boss_bar_tween and _boss_bar_tween.is_valid():
		_boss_bar_tween.kill()
	if boss_bar_container and boss_bar_container.visible:
		if immediate:
			boss_bar_container.modulate.a = 0.0
			boss_bar_container.visible = false
			return
		_boss_bar_tween = create_tween()
		_boss_bar_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_boss_bar_tween.tween_property(boss_bar_container, "modulate:a", 0.0, 0.3)
		_boss_bar_tween.tween_callback(func():
			if is_instance_valid(boss_bar_container):
				boss_bar_container.visible = false
		)

func update_hearts(current: int, max_hp: int) -> void:
	_ensure_nodes()
	if hearts_container == null:
		return
	if _hearts.size() != max_hp:
		for tw in _heart_scale_tweens.values():
			if tw and tw.is_valid():
				tw.kill()
		for tw in _heart_rot_tweens.values():
			if tw and tw.is_valid():
				tw.kill()
		_heart_scale_tweens.clear()
		_heart_rot_tweens.clear()
		for child in hearts_container.get_children():
			hearts_container.remove_child(child)
			child.queue_free()
		_hearts.clear()
		for i in range(max_hp):
			var h_rect := TextureRect.new()
			h_rect.custom_minimum_size = Vector2(20, 20)
			h_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			h_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			h_rect.pivot_offset = Vector2(10, 10)
			hearts_container.add_child(h_rect)
			_hearts.append(h_rect)

	for i in range(max_hp):
		_hearts[i].texture = HEART_FULL if i < current else HEART_EMPTY

	var safe_max := maxi(1, max_hp)
	var safe_cur := clampi(current, 0, safe_max)
	if hp_bar:
		hp_bar.max_value = float(safe_max)
		hp_bar.value = float(safe_cur)
	if hp_value_label:
		hp_value_label.text = "%d/%d" % [safe_cur, safe_max]
		var gs_hp = get_node_or_null("/root/GameSettings") if is_inside_tree() else null
		var base_max := int(gs_hp.get_param("max_health")) if (gs_hp and gs_hp.has_method("get_param")) else safe_max
		if safe_cur <= 1:
			hp_value_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.42))
		elif safe_max > base_max and safe_cur > base_max:
			hp_value_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.32))
		else:
			hp_value_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.70))

	if _shown_hp >= 0:
		if current < _shown_hp:
			for i in range(maxi(current, 0), mini(_shown_hp, max_hp)):
				_animate_heart_lost(_hearts[i])
			for i in range(max_hp):
				_wobble(_hearts[i])
			_animate_hp_bar_feedback(false)
		elif current > _shown_hp:
			for i in range(_shown_hp, mini(current, max_hp)):
				_pop(_hearts[i], 1.5)
			_animate_hp_bar_feedback(true)
	_shown_hp = current

func _animate_hp_bar_feedback(is_heal: bool) -> void:
	if hp_bar_group == null or not is_instance_valid(hp_bar_group):
		return
	if _hp_bar_tween and _hp_bar_tween.is_valid():
		_hp_bar_tween.kill()
	hp_bar_group.modulate = Color(1.15, 1.35, 1.0) if is_heal else Color(1.8, 0.72, 0.72)
	_hp_bar_tween = create_tween()
	_hp_bar_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_hp_bar_tween.tween_property(hp_bar_group, "modulate", Color.WHITE, 0.28)

func _animate_heart_lost(heart: TextureRect) -> void:
	var prev_tw: Tween = _heart_scale_tweens.get(heart)
	if prev_tw and prev_tw.is_valid():
		prev_tw.kill()
	heart.scale = Vector2(1.8, 1.8)
	heart.modulate = Color(3.0, 1.0, 1.0)
	var tw := heart.create_tween().set_parallel(true)
	tw.tween_property(heart, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(heart, "modulate", Color.WHITE, 0.35)
	_heart_scale_tweens[heart] = tw

func _wobble(node: Control) -> void:
	var prev_tw: Tween = _heart_rot_tweens.get(node)
	if prev_tw and prev_tw.is_valid():
		prev_tw.kill()
	var tw := node.create_tween()
	tw.tween_property(node, "rotation", 0.3, 0.05)
	tw.tween_property(node, "rotation", -0.25, 0.08)
	tw.tween_property(node, "rotation", 0.0, 0.1)
	_heart_rot_tweens[node] = tw

func _pop(node: Control, amount: float = 1.3) -> void:
	var prev_tw: Tween = _heart_scale_tweens.get(node)
	if prev_tw and prev_tw.is_valid():
		prev_tw.kill()
	node.scale = Vector2(amount, amount)
	var tw := node.create_tween()
	tw.tween_property(node, "scale", Vector2.ONE, 0.3) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_heart_scale_tweens[node] = tw

func update_progress(current_x: float, max_x: float) -> void:
	_target_progress = clampf((current_x / max_x) * 100.0, 0.0, 100.0)
	_sync_runner_icon()

func show_intro(level_title: String, diff_name: String = "") -> void:
	_ensure_nodes()
	if intro_banner == null:
		return
	if not _intro_base_y_saved:
		_intro_base_y = intro_banner.position.y
		_intro_base_y_saved = true
	if _intro_tween and _intro_tween.is_valid():
		_intro_tween.kill()
	intro_banner.position.y = _intro_base_y
	if diff_name != "":
		intro_banner.text = "%s\nDificultad: %s" % [level_title, diff_name]
	else:
		intro_banner.text = level_title
	intro_banner.visible = true
	intro_banner.modulate.a = 0.0
	intro_banner.pivot_offset = intro_banner.size * 0.5
	intro_banner.scale = Vector2(0.96, 0.96)
	_intro_tween = create_tween()
	_intro_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_intro_tween.tween_interval(0.25)
	_intro_tween.set_parallel(true)
	_intro_tween.tween_property(intro_banner, "modulate:a", 1.0, 0.22)
	_intro_tween.tween_property(intro_banner, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_intro_tween.set_parallel(false)
	_intro_tween.tween_interval(1.4)
	_intro_tween.set_parallel(true)
	_intro_tween.tween_property(intro_banner, "modulate:a", 0.0, 0.35)
	_intro_tween.tween_property(intro_banner, "position:y", _intro_base_y - 24.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_intro_tween.set_parallel(false)
	_intro_tween.tween_callback(intro_banner.hide)

	if controls_label:
		if _controls_tween and _controls_tween.is_valid():
			_controls_tween.kill()
		controls_label.modulate.a = 1.0
		_controls_tween = create_tween()
		_controls_tween.tween_interval(6.0)
		_controls_tween.tween_property(controls_label, "modulate:a", 0.0, 1.0)

func show_level_complete(level_name: String) -> void:
	_ensure_nodes()
	if intro_banner == null:
		return
	if not _intro_base_y_saved:
		_intro_base_y = intro_banner.position.y
		_intro_base_y_saved = true
	if _intro_tween and _intro_tween.is_valid():
		_intro_tween.kill()
	intro_banner.position.y = _intro_base_y
	intro_banner.text = "Zona completada\n%s" % level_name
	intro_banner.visible = true
	intro_banner.modulate.a = 0.0
	intro_banner.pivot_offset = intro_banner.size * 0.5
	intro_banner.scale = Vector2(0.96, 0.96)
	_intro_tween = create_tween()
	_intro_tween.set_parallel(true)
	_intro_tween.tween_property(intro_banner, "modulate:a", 1.0, 0.22)
	_intro_tween.tween_property(intro_banner, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_intro_tween.set_parallel(false)
	_intro_tween.tween_interval(1.2)
	_intro_tween.set_parallel(true)
	_intro_tween.tween_property(intro_banner, "modulate:a", 0.0, 0.3)
	_intro_tween.chain().tween_callback(intro_banner.hide)

func show_game_over(stats: Dictionary = {}) -> void:
	if is_game_finished:
		return
	is_game_finished = true
	if mobile_controls:
		mobile_controls.deactivate()
	if sfx_game_over:
		sfx_game_over.play()
	game_over_stats.text = "Antivalores vencidos: %d  ·  Progreso: %d %%" % [
		stats.get("defeated", 0), int(stats.get("progress", _target_progress))]
	_show_panel(game_over_panel, btn_retry)

func _show_panel(panel: Control, focus_button: Button = null) -> void:
	_fade_overlay(true)
	_kill_panel_tween(panel)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.visible = true
	panel.pivot_offset = panel.size * 0.5
	panel.scale = _modal_safe_scale
	panel.modulate.a = 1.0

	var tw := panel.create_tween().set_parallel(true)
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(panel, "scale", _modal_safe_scale, 0.2).from(_modal_safe_scale * 0.96).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "modulate:a", 1.0, 0.16).from(0.0)
	_panel_tweens[panel] = tw

	var box := panel.get_child(0)
	var i := 0
	for child in box.get_children():
		if child is Control:
			child.modulate.a = 1.0
			tw.tween_property(child, "modulate:a", 1.0, 0.18).from(0.0).set_delay(0.04 + i * 0.03)
			i += 1

	if focus_button and is_inside_tree():
		focus_button.grab_focus()

func _hide_panel(panel: Control) -> void:
	_fade_overlay(false)
	_kill_panel_tween(panel)
	if panel:
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.pivot_offset = panel.size * 0.5
	var tw := panel.create_tween().set_parallel(true)
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(panel, "scale", Vector2(0.85, 0.85), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(panel, "modulate:a", 0.0, 0.12)
	tw.chain().tween_callback(panel.hide)
	_panel_tweens[panel] = tw

func _kill_panel_tween(panel: Control) -> void:
	var old: Tween = _panel_tweens.get(panel)
	if old and old.is_valid():
		old.kill()

func _fade_overlay(should_show: bool) -> void:
	if _overlay_tween and _overlay_tween.is_valid():
		_overlay_tween.kill()
	_overlay_tween = create_tween()
	_overlay_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	if should_show:
		if not overlay.visible:
			overlay.color.a = 0.0
			overlay.visible = true
		_overlay_tween.tween_property(overlay, "color:a", _overlay_alpha, 0.2)
	else:
		_overlay_tween.tween_property(overlay, "color:a", 0.0, 0.12)
		_overlay_tween.tween_callback(overlay.hide)

func _on_retry_pressed() -> void:
	set_paused(false)
	var gs = get_node_or_null("/root/GameSettings") if is_inside_tree() else null
	if gs and gs.has_method("clear_all_pauses"):
		gs.clear_all_pauses()
	elif is_inside_tree() and get_tree():
		get_tree().paused = false
	restart_game.emit()

func _on_menu_pressed() -> void:
	set_paused(false)
	var gs = get_node_or_null("/root/GameSettings") if is_inside_tree() else null
	if gs and gs.has_method("clear_all_pauses"):
		gs.clear_all_pauses()
	elif is_inside_tree() and get_tree():
		get_tree().paused = false
	go_to_menu.emit()
