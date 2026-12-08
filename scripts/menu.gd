extends Control

const GAME_SCENE := "res://scenes/main.tscn"
const LOADING_SCENE := "res://scenes/loading_screen.tscn"
const MaterialsGalleryClass := preload("res://scripts/materials_gallery.gd")
const CREDITS_SCREEN_PATH := "res://scenes/credits_screen.tscn"
const BG_TILE_WIDTH := 800.0
const BG_TILE_HEIGHT := 450.0
const STICK_NAV_DEADZONE := 0.55
const STICK_NAV_RELEASE := 0.30
const STICK_NAV_REPEAT_MS := 240

const DIFFICULTY_INFO := [
	"5 vidas · Ritmo pausado · Ideal para conocer el plantel",
	"3 vidas · Ritmo estándar · Equilibrio recomendado",
	"2 vidas · Ritmo exigente · Mayor desafío escolar",
]
const DIFFICULTY_COLORS := [
	Color(0.55, 0.82, 0.65),
	Color(0.72, 0.80, 0.88),
	Color(0.90, 0.62, 0.62),
]

const MODE_INFO := [
	"Modo Arcade: Partida directa y acción continua superando los 6 escenarios.",
	"Modo Historia: Cinemáticas, diálogos escolares y trasfondo narrativo en CEMSaD 22.",
]
const STAGE_SHORT_NAMES := [
	"1. Acceso y Edif. D",
	"2. Cafetería (Edif. A)",
	"3. Plaza Cívica",
	"4. Biblioteca (Edif. B)",
	"5. Cómputo (Edif. C)",
	"6. Cancha Múltiple",
]

@onready var bg_scroller: Node2D = %BgScroller
@onready var panel: PanelContainer = %Panel
@onready var vbox: VBoxContainer = %VBox
@onready var main_view: VBoxContainer = %MainView
@onready var char_select_view: VBoxContainer = %CharSelectView
@onready var btn_mode_arcade: Button = %BtnModeArcade
@onready var btn_mode_story: Button = %BtnModeStory
@onready var mode_info: Label = %ModeInfo
@onready var btn_char_pantalon: Button = %BtnCharPantalon
@onready var btn_char_falda: Button = %BtnCharFalda
@onready var char_icon_pantalon: TextureRect = %CharIconPantalon
@onready var char_icon_falda: TextureRect = %CharIconFalda
@onready var lbl_status_p: Label = %LblStatusP
@onready var lbl_status_f: Label = %LblStatusF
@onready var char_info_label: Label = %CharacterInfo
@onready var btn_confirm_char: Button = %BtnConfirmChar
@onready var btn_back_to_menu: Button = %BtnBackToMenu
@onready var btn_easy: Button = %BtnEasy
@onready var btn_normal: Button = %BtnNormal
@onready var btn_hard: Button = %BtnHard
@onready var info_label: Label = %DifficultyInfo
@onready var btn_play: Button = %BtnPlay
@onready var btn_quit: Button = %BtnQuit
@onready var sfx_select: AudioStreamPlayer = $SFXSelect

var _diff_buttons: Array[Button] = []
var _mode_buttons: Array[Button] = []
var _char_buttons: Array[Button] = []
var _bg_tiles: Array[Sprite2D] = []
var _time: float = 0.0
var _bg_scroll: float = 0.0
var _bg_tile_width: float = BG_TILE_WIDTH
var _adapted_touch: bool = false
var _ui_hints_initialized: bool = false
var _last_input_was_gamepad: bool = false
var _last_input_was_touch: bool = false
var _stick_dir_x: int = 0
var _stick_dir_y: int = 0
var _stick_next_ms_x: int = 0
var _stick_next_ms_y: int = 0
var _last_vp_size: Vector2 = Vector2.ZERO
var _ambient_particles: CPUParticles2D = null
var _btn_stage_prev: Button = null
var _stage_label: Label = null
var _btn_stage_next: Button = null
var _btn_mute: Button = null
var _btn_vol_down: Button = null
var _vol_label: Label = null
var _btn_vol_up: Button = null
var _record_label: Label = null
var _btn_materials_menu: Button = null
var _materials_gallery: Control = null
var _btn_credits: Button = null
var _btn_shot_style: Button = null
var _credits_screen: Control = null

var _game_settings: Node:
	get:
		if get_parent() and get_parent().has_node("GameSettings"):
			return get_parent().get_node("GameSettings")
		if is_inside_tree() and get_tree() and get_tree().root:
			var gs = get_tree().root.get_node_or_null("GameSettings")
			if gs:
				return gs
		var ml = Engine.get_main_loop()
		if ml is SceneTree:
			var st: SceneTree = ml as SceneTree
			if st.root and st.root.has_node("GameSettings"):
				return st.root.get_node("GameSettings")
		if is_inside_tree():
			return get_node_or_null("/root/GameSettings")
		return null

var _scene_transition: Node:
	get:
		if not is_inside_tree():
			return null
		return get_node_or_null("/root/SceneTransition")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _credits_screen != null and is_instance_valid(_credits_screen):
			_close_credits_screen()
		elif _materials_gallery != null and is_instance_valid(_materials_gallery):
			_close_materials_gallery()
		elif char_select_view and char_select_view.visible:
			_close_character_select()
		else:
			_quit()

func _exit_tree() -> void:
	if Input.joy_connection_changed.is_connected(_on_joy_connection_changed):
		Input.joy_connection_changed.disconnect(_on_joy_connection_changed)
	var vp: Viewport = get_viewport()
	if vp and vp.size_changed.is_connected(_on_viewport_resized):
		vp.size_changed.disconnect(_on_viewport_resized)

func _ensure_nodes() -> void:
	if bg_scroller == null:
		bg_scroller = get_node_or_null("%BgScroller")
	if _ambient_particles == null:
		_ambient_particles = get_node_or_null("AmbientParticles") as CPUParticles2D
	if panel == null:
		panel = get_node_or_null("%Panel")
	if vbox == null:
		vbox = get_node_or_null("%VBox")
	if main_view == null:
		main_view = get_node_or_null("%MainView")
	if char_select_view == null:
		char_select_view = get_node_or_null("%CharSelectView")
	if btn_mode_arcade == null:
		btn_mode_arcade = get_node_or_null("%BtnModeArcade")
	if btn_mode_story == null:
		btn_mode_story = get_node_or_null("%BtnModeStory")
	if mode_info == null:
		mode_info = get_node_or_null("%ModeInfo")
	if btn_char_pantalon == null:
		btn_char_pantalon = get_node_or_null("%BtnCharPantalon")
	if btn_char_falda == null:
		btn_char_falda = get_node_or_null("%BtnCharFalda")
	if char_icon_pantalon == null:
		char_icon_pantalon = get_node_or_null("%CharIconPantalon")
	if char_icon_falda == null:
		char_icon_falda = get_node_or_null("%CharIconFalda")
	if lbl_status_p == null:
		lbl_status_p = get_node_or_null("%LblStatusP")
	if lbl_status_f == null:
		lbl_status_f = get_node_or_null("%LblStatusF")
	if char_info_label == null:
		char_info_label = get_node_or_null("%CharacterInfo")
	if btn_confirm_char == null:
		btn_confirm_char = get_node_or_null("%BtnConfirmChar")
	if btn_back_to_menu == null:
		btn_back_to_menu = get_node_or_null("%BtnBackToMenu")
	if btn_easy == null:
		btn_easy = get_node_or_null("%BtnEasy")
	if btn_normal == null:
		btn_normal = get_node_or_null("%BtnNormal")
	if btn_hard == null:
		btn_hard = get_node_or_null("%BtnHard")
	if info_label == null:
		info_label = get_node_or_null("%DifficultyInfo")
	if btn_play == null:
		btn_play = get_node_or_null("%BtnPlay")
	if btn_quit == null:
		btn_quit = get_node_or_null("%BtnQuit")
	if sfx_select == null:
		sfx_select = get_node_or_null("SFXSelect")
	if not _ui_hints_initialized:
		_ui_hints_initialized = true
		_adapt_ui_for_touch()
		_refresh_control_hints()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var gs_init := get_node_or_null("/root/GameSettings") if is_inside_tree() else null
	if gs_init and gs_init.has_method("clear_all_pauses"):
		gs_init.clear_all_pauses()
	elif is_inside_tree() and get_tree():
		get_tree().paused = false
	_ensure_nodes()

	_mode_buttons = [btn_mode_arcade, btn_mode_story]
	for i in _mode_buttons.size():
		var b := _mode_buttons[i]
		if b and not b.pressed.is_connected(_select_mode):
			b.pressed.connect(_select_mode.bind(i))
			UiJuice.attach_button(b)

	_char_buttons = [btn_char_pantalon, btn_char_falda]
	for i in _char_buttons.size():
		var b := _char_buttons[i]
		if b:
			b.focus_mode = Control.FOCUS_ALL
			if not b.pressed.is_connected(_select_character):
				b.pressed.connect(_select_character.bind(i))
				UiJuice.attach_button(b)

	if char_icon_pantalon:
		var tex_p = _load_texture_resilient("res://assets/characters/Masculino/portada.png")
		if tex_p:
			char_icon_pantalon.texture = tex_p
	if char_icon_falda:
		var tex_f = _load_texture_resilient("res://assets/characters/Femenino/portada.png")
		if tex_f:
			char_icon_falda.texture = tex_f

	_diff_buttons = [btn_easy, btn_normal, btn_hard]
	for i in _diff_buttons.size():
		var b := _diff_buttons[i]
		if b and not b.pressed.is_connected(_select_difficulty):
			b.pressed.connect(_select_difficulty.bind(i))
			UiJuice.attach_button(b)

	if btn_play and not btn_play.pressed.is_connected(_open_character_select):
		btn_play.pressed.connect(_open_character_select)
		UiJuice.attach_button(btn_play)
	if btn_quit and not btn_quit.pressed.is_connected(_quit):
		btn_quit.pressed.connect(_quit)
		UiJuice.attach_button(btn_quit, sfx_select)
	if btn_confirm_char and not btn_confirm_char.pressed.is_connected(_start_game):
		btn_confirm_char.pressed.connect(_start_game)
		UiJuice.attach_button(btn_confirm_char)
	if btn_back_to_menu and not btn_back_to_menu.pressed.is_connected(_close_character_select):
		btn_back_to_menu.pressed.connect(_close_character_select)
		UiJuice.attach_button(btn_back_to_menu)

	_ensure_shot_style_button()

	if main_view:
		main_view.visible = true
	if char_select_view:
		char_select_view.visible = false

	btn_quit.visible = not (OS.has_feature("web") or OS.has_feature("ios"))

	if not Input.joy_connection_changed.is_connected(_on_joy_connection_changed):
		Input.joy_connection_changed.connect(_on_joy_connection_changed)
	var vp: Viewport = get_viewport()
	if vp and not vp.size_changed.is_connected(_on_viewport_resized):
		vp.size_changed.connect(_on_viewport_resized)

	_last_input_was_touch = MobileControls.is_touch_device()
	_last_input_was_gamepad = not _last_input_was_touch and not Input.get_connected_joypads().is_empty()

	_build_extra_controls()
	_refresh_mode(false)
	_refresh_character(false)
	_refresh_difficulty(false)
	_refresh_stage_and_audio_ui()
	_adapt_ui_for_touch()
	_refresh_control_hints()
	_ensure_background_tiles()
	_update_safe_layout()
	if btn_play and btn_play.is_inside_tree():
		btn_play.grab_focus()
	if _game_settings and _game_settings.has_method("play_menu_music"):
		_game_settings.play_menu_music()
	_animate_intro()

func _on_joy_connection_changed(_device: int, connected: bool) -> void:
	if connected:
		_last_input_was_gamepad = true
		_last_input_was_touch = false
	elif Input.get_connected_joypads().is_empty():
		_last_input_was_gamepad = false
	_refresh_control_hints()

func _on_viewport_resized() -> void:
	_ensure_background_tiles()
	_update_safe_layout()

func _adapt_ui_for_touch() -> void:
	if not MobileControls.is_touch_device():
		return
	_adapted_touch = true
	_last_input_was_touch = true
	if btn_play:
		btn_play.text = "Iniciar partida"
	if btn_confirm_char:
		btn_confirm_char.text = "Comenzar aventura"
	if btn_back_to_menu:
		btn_back_to_menu.text = "Volver"
	if btn_quit:
		btn_quit.text = "Salir"
	var diff_title: Label = get_node_or_null("%DifficultyTitle") as Label
	if diff_title:
		diff_title.text = "DIFICULTAD"
	var char_title: Label = get_node_or_null("%CharSelectTitle") as Label
	if char_title:
		char_title.text = "SELECCIÓN DE PERSONAJE"
	_refresh_control_hints()

func _refresh_control_hints() -> void:
	var controls: Label = get_node_or_null("%Controls") as Label
	var char_controls: Label = get_node_or_null("%CharControls") as Label
	var use_touch: bool = (_last_input_was_touch or MobileControls.is_touch_device()) and not _last_input_was_gamepad
	var use_gamepad: bool = _last_input_was_gamepad or (not use_touch and not Input.get_connected_joypads().is_empty())
	if use_touch:
		if controls:
			controls.text = "Toca una opción para continuar · CEMSaD 22 ENTHAVI"
		if char_controls:
			char_controls.text = "Toca el personaje para elegirlo · CEMSaD 22 ENTHAVI"
	elif use_gamepad:
		if controls:
			controls.text = "Stick Izq / D-Pad: navegar · A: continuar · B: salir"
		if char_controls:
			char_controls.text = "Stick Izq / D-Pad: elegir · A: comenzar · B: volver"
	else:
		if controls:
			controls.text = "Flechas / WASD: navegar · Enter: continuar · Esc: salir"
		if char_controls:
			char_controls.text = "Flechas / A-D: elegir · Enter: comenzar · Esc: volver"

func _ensure_background_tiles() -> void:
	if bg_scroller == null:
		return
	var bg_a: Sprite2D = bg_scroller.get_node_or_null("BgA") as Sprite2D
	if bg_a == null and bg_scroller.get_child_count() > 0:
		var first_child: Node = bg_scroller.get_child(0)
		if first_child is Sprite2D:
			bg_a = first_child as Sprite2D
	if bg_a == null or bg_a.texture == null:
		_bg_tile_width = BG_TILE_WIDTH
		return

	var vp: Viewport = get_viewport() if is_inside_tree() else null
	var vp_size: Vector2 = get_viewport_rect().size if vp else Vector2(BG_TILE_WIDTH, BG_TILE_HEIGHT)
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		vp_size = Vector2(BG_TILE_WIDTH, BG_TILE_HEIGHT)

	var tex_size: Vector2 = bg_a.texture.get_size()
	var base_w: float = maxf(1.0, tex_size.x)
	var base_h: float = maxf(1.0, tex_size.y)
	var tile_scale: float = maxf(1.0, vp_size.y / base_h)
	_bg_tile_width = base_w * tile_scale

	var needed: int = maxi(2, int(ceil((vp_size.x + _bg_tile_width) / _bg_tile_width)))
	_bg_tiles = [bg_a]
	for child in bg_scroller.get_children():
		if child is Sprite2D and child != bg_a:
			_bg_tiles.append(child as Sprite2D)

	while _bg_tiles.size() < needed:
		var clone := Sprite2D.new()
		clone.name = "BgTile_%d" % _bg_tiles.size()
		clone.texture = bg_a.texture
		clone.centered = bg_a.centered
		bg_scroller.add_child(clone)
		_bg_tiles.append(clone)

	for i in _bg_tiles.size():
		var tile: Sprite2D = _bg_tiles[i]
		tile.visible = i < needed
		tile.position = Vector2(float(i) * _bg_tile_width, 0.0)
		tile.scale = Vector2(tile_scale, tile_scale)

func _update_safe_layout() -> void:
	var vp: Viewport = get_viewport() if is_inside_tree() else null
	var vp_size: Vector2 = get_viewport_rect().size if vp else Vector2(BG_TILE_WIDTH, BG_TILE_HEIGHT)
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		return
	_last_vp_size = vp_size

	var insets: Rect2 = MobileControls.get_safe_insets_for_viewport(vp, 8.0) if vp else Rect2(8.0, 8.0, 8.0, 8.0)
	var top_reserve: float = 52.0 if vp_size.x < 720.0 else 16.0
	if panel:
		var avail_w: float = maxf(240.0, vp_size.x - insets.position.x - insets.size.x)
		var avail_h: float = maxf(200.0, vp_size.y - insets.position.y - insets.size.y - top_reserve)
		var min_sz: Vector2 = panel.get_combined_minimum_size()
		var base_w: float = maxf(560.0, maxf(panel.size.x, min_sz.x))
		var base_h: float = maxf(416.0, maxf(panel.size.y, min_sz.y))
		var safe_scale: float = clampf(minf(avail_w / base_w, avail_h / base_h), 0.42, 1.0)
		panel.pivot_offset = panel.size * 0.5
		panel.scale = Vector2(safe_scale, safe_scale)
		var shift_x: float = (insets.position.x - insets.size.x) * 0.5
		var shift_y: float = (insets.position.y + top_reserve * 0.5 - insets.size.y) * 0.5
		var half_w: float = base_w * 0.5
		var half_h: float = base_h * 0.5
		panel.offset_left = -half_w + shift_x
		panel.offset_right = half_w + shift_x
		panel.offset_top = -half_h + shift_y
		panel.offset_bottom = half_h + shift_y

	if _ambient_particles:
		_ambient_particles.position = Vector2(vp_size.x * 0.5, vp_size.y - 10.0)
		_ambient_particles.emission_rect_extents = Vector2(vp_size.x * 0.5, 10.0)

	if _btn_materials_menu and is_instance_valid(_btn_materials_menu):
		var btn_sz := Vector2(40, 40)
		_btn_materials_menu.position = Vector2(vp_size.x - insets.size.x - btn_sz.x - 8.0, insets.position.y + 8.0)
		_btn_materials_menu.size = btn_sz
	if _btn_credits and is_instance_valid(_btn_credits):
		var c_sz := Vector2(88, 38)
		_btn_credits.position = Vector2(vp_size.x - insets.size.x - 40.0 - c_sz.x - 14.0, insets.position.y + 8.0)
		_btn_credits.size = c_sz

func _process(delta: float) -> void:
	if is_inside_tree() and get_viewport():
		var cur_sz: Vector2 = get_viewport_rect().size
		if cur_sz != _last_vp_size and cur_sz.x > 1.0:
			_on_viewport_resized()
	_time += delta

	if bg_scroller:
		_bg_scroll = fposmod(_bg_scroll + 12.0 * delta, maxf(1.0, _bg_tile_width))
		bg_scroller.position.x = -roundf(_bg_scroll)

func _animate_intro() -> void:
	if not is_inside_tree() or get_tree() == null:
		return
	await get_tree().process_frame
	if not is_inside_tree() or not is_instance_valid(panel):
		return
	panel.modulate.a = 0.0

	var tw := create_tween().set_parallel(true)
	tw.tween_property(panel, "modulate:a", 1.0, 0.28)

	var idx := 0
	for child in vbox.get_children():
		if child is Control and child.visible:
			child.modulate.a = 0.0
			tw.tween_property(child, "modulate:a", 1.0, 0.22).set_delay(0.04 + idx * 0.03)
			idx += 1

func _set_input_mode(is_gamepad: bool, is_touch: bool) -> void:
	if _last_input_was_gamepad == is_gamepad and _last_input_was_touch == is_touch:
		return
	_last_input_was_gamepad = is_gamepad
	_last_input_was_touch = is_touch
	_refresh_control_hints()

func _update_input_mode(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		var jb := event as InputEventJoypadButton
		if jb.pressed and not jb.is_echo():
			_set_input_mode(true, false)
	elif event is InputEventJoypadMotion:
		var jm := event as InputEventJoypadMotion
		if (jm.axis == JOY_AXIS_LEFT_X or jm.axis == JOY_AXIS_LEFT_Y) and absf(jm.axis_value) >= STICK_NAV_DEADZONE:
			_set_input_mode(true, false)
	elif event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and touch.device != InputEvent.DEVICE_ID_EMULATION:
			_set_input_mode(false, true)
	elif event is InputEventKey:
		var key_ev := event as InputEventKey
		if key_ev.pressed:
			_set_input_mode(false, false)

func _get_top_row_controls() -> Array[Control]:
	var out: Array[Control] = []
	for b in [_btn_credits, _btn_materials_menu]:
		if b and is_instance_valid(b) and not b.disabled and b.visible:
			out.append(b)
	return out

func _get_focus_row_controls() -> Array[Control]:
	var out: Array[Control] = []
	for b in [_btn_stage_prev, _btn_stage_next, _btn_mute, _btn_vol_down, _btn_vol_up]:
		if b and is_instance_valid(b) and not b.disabled and b.visible:
			out.append(b)
	return out

func _is_utility_or_quit_focused() -> bool:
	var vp := get_viewport() if is_inside_tree() else null
	if vp == null:
		return false
	var foc := vp.gui_get_focus_owner()
	if foc == null:
		return false
	return foc == btn_quit or foc in [_btn_stage_prev, _btn_stage_next, _btn_mute, _btn_vol_down, _btn_vol_up, _btn_credits, _btn_materials_menu]

func _navigate_horizontal(step: int, is_in_char_view: bool) -> void:
	if is_in_char_view:
		var vp_c := get_viewport() if is_inside_tree() else null
		var foc_c := vp_c.gui_get_focus_owner() if vp_c else null
		if foc_c == btn_confirm_char and btn_back_to_menu and btn_back_to_menu.is_inside_tree():
			btn_back_to_menu.grab_focus()
		elif foc_c == btn_back_to_menu and btn_confirm_char and btn_confirm_char.is_inside_tree():
			btn_confirm_char.grab_focus()
		else:
			var next_c := 0 if step < 0 else 1
			_select_character(next_c)
			if next_c < _char_buttons.size() and _char_buttons[next_c] and _char_buttons[next_c].is_inside_tree():
				_char_buttons[next_c].grab_focus()
	elif _is_utility_or_quit_focused():
		var vp := get_viewport()
		var foc := vp.gui_get_focus_owner() if vp else null
		var top_row := _get_top_row_controls()
		if foc in top_row:
			var tidx := top_row.find(foc)
			if tidx >= 0 and not top_row.is_empty():
				top_row[posmod(tidx + step, top_row.size())].grab_focus()
			return
		var util_row := _get_focus_row_controls()
		var idx := util_row.find(foc)
		if idx >= 0 and not util_row.is_empty():
			util_row[posmod(idx + step, util_row.size())].grab_focus()
	else:
		var current_d: int = _game_settings.difficulty if _game_settings else 1
		_select_difficulty(clampi(current_d + step, 0, 2))

func _navigate_vertical(step: int, is_in_char_view: bool) -> void:
	if is_in_char_view:
		var vp_c := get_viewport() if is_inside_tree() else null
		var foc_c := vp_c.gui_get_focus_owner() if vp_c else null
		var cur_c: int = _game_settings.selected_character if _game_settings else 0
		var active_char_btn: Button = _char_buttons[clampi(cur_c, 0, maxi(0, _char_buttons.size() - 1))] if not _char_buttons.is_empty() else null
		if step < 0:
			if foc_c == btn_back_to_menu and btn_confirm_char and btn_confirm_char.is_inside_tree():
				btn_confirm_char.grab_focus()
			elif foc_c == btn_confirm_char:
				if _btn_shot_style and is_instance_valid(_btn_shot_style) and _btn_shot_style.is_inside_tree():
					_btn_shot_style.grab_focus()
				elif active_char_btn and active_char_btn.is_inside_tree():
					active_char_btn.grab_focus()
			elif foc_c == _btn_shot_style and active_char_btn and active_char_btn.is_inside_tree():
				active_char_btn.grab_focus()
			elif btn_confirm_char and btn_confirm_char.is_inside_tree():
				btn_confirm_char.grab_focus()
		elif step > 0:
			if foc_c in _char_buttons:
				if _btn_shot_style and is_instance_valid(_btn_shot_style) and _btn_shot_style.is_inside_tree():
					_btn_shot_style.grab_focus()
				elif btn_confirm_char and btn_confirm_char.is_inside_tree():
					btn_confirm_char.grab_focus()
			elif foc_c == _btn_shot_style and btn_confirm_char and btn_confirm_char.is_inside_tree():
				btn_confirm_char.grab_focus()
			elif foc_c == btn_confirm_char and btn_back_to_menu and btn_back_to_menu.is_inside_tree():
				btn_back_to_menu.grab_focus()
			elif btn_back_to_menu and btn_back_to_menu.is_inside_tree():
				btn_back_to_menu.grab_focus()
	else:
		var vp := get_viewport() if is_inside_tree() else null
		var foc := vp.gui_get_focus_owner() if vp else null
		var top_row := _get_top_row_controls()
		var util_row := _get_focus_row_controls()
		if step > 0:
			if foc in top_row:
				if not util_row.is_empty():
					util_row[0].grab_focus()
					return
				elif btn_play and btn_play.is_inside_tree():
					btn_play.grab_focus()
					return
			elif foc in util_row and btn_play and btn_play.is_inside_tree():
				btn_play.grab_focus()
				return
			elif foc == btn_play and btn_quit and btn_quit.visible and btn_quit.is_inside_tree():
				btn_quit.grab_focus()
				return
		elif step < 0:
			if foc == btn_quit and btn_play and btn_play.is_inside_tree():
				btn_play.grab_focus()
				return
			elif foc == btn_play and not util_row.is_empty():
				util_row[0].grab_focus()
				return
			elif foc in util_row and not top_row.is_empty():
				top_row[0].grab_focus()
				return
		var current_m: int = _game_settings.game_mode if _game_settings else 0
		_select_mode(1 if current_m == 0 else 0)

func _handle_directional_event(event: InputEvent, from_input_phase: bool) -> bool:
	var is_in_char_view: bool = char_select_view != null and char_select_view.visible

	if event is InputEventKey:
		var key_ev := event as InputEventKey
		if key_ev.pressed and not key_ev.echo:
			match key_ev.keycode:
				KEY_LEFT:
					_navigate_horizontal(-1, is_in_char_view)
					return true
				KEY_RIGHT:
					_navigate_horizontal(1, is_in_char_view)
					return true
				KEY_UP:
					_navigate_vertical(-1, is_in_char_view)
					return true
				KEY_DOWN:
					_navigate_vertical(1, is_in_char_view)
					return true

	elif event is InputEventJoypadButton:
		var jb := event as InputEventJoypadButton
		if jb.pressed and not jb.is_echo():
			match jb.button_index:
				JOY_BUTTON_DPAD_LEFT:
					_navigate_horizontal(-1, is_in_char_view)
					return true
				JOY_BUTTON_DPAD_RIGHT:
					_navigate_horizontal(1, is_in_char_view)
					return true
				JOY_BUTTON_DPAD_UP:
					_navigate_vertical(-1, is_in_char_view)
					return true
				JOY_BUTTON_DPAD_DOWN:
					_navigate_vertical(1, is_in_char_view)
					return true

	elif event is InputEventJoypadMotion:
		var jm := event as InputEventJoypadMotion
		if jm.axis == JOY_AXIS_LEFT_X:
			var val_x: float = jm.axis_value
			if absf(val_x) < STICK_NAV_RELEASE:
				_stick_dir_x = 0
				_stick_next_ms_x = 0
				return false
			if absf(val_x) >= STICK_NAV_DEADZONE:
				var dir_x: int = 1 if val_x > 0.0 else -1
				var now_ms_x: int = Time.get_ticks_msec()
				if dir_x != _stick_dir_x or now_ms_x >= _stick_next_ms_x:
					_stick_dir_x = dir_x
					_stick_next_ms_x = now_ms_x + STICK_NAV_REPEAT_MS
					_navigate_horizontal(dir_x, is_in_char_view)
				return true
			return from_input_phase and absf(val_x) >= 0.45
		elif jm.axis == JOY_AXIS_LEFT_Y:
			var val_y: float = jm.axis_value
			if absf(val_y) < STICK_NAV_RELEASE:
				_stick_dir_y = 0
				_stick_next_ms_y = 0
				return false
			if absf(val_y) >= STICK_NAV_DEADZONE:
				var dir_y: int = 1 if val_y > 0.0 else -1
				var now_ms_y: int = Time.get_ticks_msec()
				if dir_y != _stick_dir_y or now_ms_y >= _stick_next_ms_y:
					_stick_dir_y = dir_y
					_stick_next_ms_y = now_ms_y + STICK_NAV_REPEAT_MS
					_navigate_vertical(dir_y, is_in_char_view)
				return true
			return from_input_phase and absf(val_y) >= 0.45

	return false

func _input(event: InputEvent) -> void:
	if (_materials_gallery != null and is_instance_valid(_materials_gallery)) or (_credits_screen != null and is_instance_valid(_credits_screen)):
		return
	if _scene_transition and _scene_transition.is_busy:
		return
	_update_input_mode(event)
	if _handle_directional_event(event, true):
		var vp: Viewport = get_viewport()
		if vp:
			vp.set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if (_materials_gallery != null and is_instance_valid(_materials_gallery)) or (_credits_screen != null and is_instance_valid(_credits_screen)):
		return
	if _scene_transition and _scene_transition.is_busy:
		return
	_update_input_mode(event)

	var current_m: int = _game_settings.game_mode if _game_settings else 0
	var current_c: int = _game_settings.selected_character if _game_settings else 0
	var is_in_char_view: bool = char_select_view != null and char_select_view.visible
	var handled: bool = false

	if _handle_directional_event(event, false):
		handled = true
	elif event is InputEventKey:
		var key_ev := event as InputEventKey
		if key_ev.pressed and not key_ev.echo:
			handled = true
			if is_in_char_view:
				match key_ev.keycode:
					KEY_A, KEY_1:
						_select_character(0)
					KEY_D, KEY_2:
						_select_character(1)
					KEY_Q, KEY_E, KEY_C, KEY_TAB:
						_select_character(1 if current_c == 0 else 0)
					KEY_F:
						_toggle_shot_style()
					KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
						var foc_char := get_viewport().gui_get_focus_owner() if get_viewport() else null
						if foc_char == _btn_shot_style:
							_toggle_shot_style()
						elif foc_char == btn_back_to_menu:
							_close_character_select()
						else:
							_start_game()
					KEY_ESCAPE:
						_close_character_select()
					_:
						handled = false
			else:
				match key_ev.keycode:
					KEY_A:
						_navigate_horizontal(-1, false)
					KEY_D:
						_navigate_horizontal(1, false)
					KEY_W:
						_navigate_vertical(-1, false)
					KEY_S:
						_navigate_vertical(1, false)
					KEY_C, KEY_P, KEY_TAB:
						_select_character(1 if current_c == 0 else 0)
					KEY_V:
						_toggle_mute_audio()
					KEY_MINUS, KEY_KP_SUBTRACT:
						_step_music_volume(-4.0)
					KEY_EQUAL, KEY_PLUS, KEY_KP_ADD:
						_step_music_volume(4.0)
					KEY_BRACKETLEFT, KEY_COMMA:
						_cycle_start_stage(-1)
					KEY_BRACKETRIGHT, KEY_PERIOD:
						_cycle_start_stage(1)
					KEY_1:
						_select_difficulty(0)
					KEY_2:
						_select_difficulty(1)
					KEY_3:
						_select_difficulty(2)
					KEY_G:
						open_materials_gallery()
					KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
						var foc_btn := get_viewport().gui_get_focus_owner() if get_viewport() else null
						if foc_btn is Button and foc_btn != btn_play and foc_btn.is_inside_tree():
							foc_btn.emit_signal("pressed")
						else:
							_open_character_select()
					KEY_ESCAPE:
						_quit()
					KEY_F11:
						if not OS.has_feature("web"):
							var mode: int = DisplayServer.window_get_mode()
							var is_fs: bool = mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
							DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if is_fs else DisplayServer.WINDOW_MODE_FULLSCREEN)
						else:
							handled = false
					_:
						handled = false

	elif event is InputEventJoypadButton:
		var jb := event as InputEventJoypadButton
		if jb.pressed and not jb.is_echo():
			handled = true
			if is_in_char_view:
				match jb.button_index:
					JOY_BUTTON_X, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER:
						_select_character(1 if current_c == 0 else 0)
					JOY_BUTTON_Y:
						_toggle_shot_style()
					JOY_BUTTON_A, JOY_BUTTON_START:
						var foc_char_j := get_viewport().gui_get_focus_owner() if get_viewport() else null
						if jb.button_index == JOY_BUTTON_A and foc_char_j == _btn_shot_style:
							_toggle_shot_style()
						elif jb.button_index == JOY_BUTTON_A and foc_char_j == btn_back_to_menu:
							_close_character_select()
						else:
							_start_game()
					JOY_BUTTON_B, JOY_BUTTON_BACK:
						_close_character_select()
					_:
						handled = false
			else:
				match jb.button_index:
					JOY_BUTTON_Y:
						_select_mode(1 if current_m == 0 else 0)
					JOY_BUTTON_X, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER:
						_select_character(1 if current_c == 0 else 0)
					JOY_BUTTON_A, JOY_BUTTON_START:
						var foc_joy := get_viewport().gui_get_focus_owner() if get_viewport() else null
						if jb.button_index == JOY_BUTTON_A and foc_joy is Button and foc_joy != btn_play and foc_joy.is_inside_tree():
							foc_joy.emit_signal("pressed")
						else:
							_open_character_select()
					JOY_BUTTON_B, JOY_BUTTON_BACK:
						_quit()
					_:
						handled = false

	if handled:
		var vp: Viewport = get_viewport()
		if vp:
			vp.set_input_as_handled()

func _select_mode(index: int) -> void:
	var current_m: int = _game_settings.game_mode if _game_settings else 0
	if index == current_m:
		if _mode_buttons.size() > index and _mode_buttons[index]:
			_mode_buttons[index].button_pressed = true
		return
	if sfx_select and sfx_select.is_inside_tree():
		sfx_select.pitch_scale = 1.05 + index * 0.15
		sfx_select.play()
	if _game_settings:
		if _game_settings.has_method("set_game_mode"):
			_game_settings.set_game_mode(index)
		else:
			_game_settings.game_mode = index
			if _game_settings.has_method("save_settings"):
				_game_settings.save_settings()
	_refresh_mode(true)

func _refresh_mode(_animate: bool = false) -> void:
	var m: int = _game_settings.game_mode if _game_settings else 0
	var titles := ["Modo Arcade", "Modo Historia"]
	for i in _mode_buttons.size():
		var btn := _mode_buttons[i]
		if btn == null:
			continue
		var selected := i == m
		btn.button_pressed = selected
		btn.text = titles[i]
		btn.modulate = Color(1.0, 1.0, 1.0, 1.0) if selected else Color(0.75, 0.78, 0.82, 0.85)

	if mode_info:
		mode_info.text = MODE_INFO[m]
		mode_info.modulate = Color(0.76, 0.79, 0.84)
	_refresh_stage_and_audio_ui()

func _select_character(index: int) -> void:
	var current_c: int = _game_settings.selected_character if _game_settings else 0
	if index == current_c:
		if _char_buttons.size() > index and _char_buttons[index]:
			_char_buttons[index].button_pressed = true
		return
	if sfx_select and sfx_select.is_inside_tree():
		sfx_select.pitch_scale = 1.02 + index * 0.12
		sfx_select.play()
	if _game_settings:
		if _game_settings.has_method("set_selected_character"):
			_game_settings.set_selected_character(index)
		else:
			_game_settings.selected_character = index
	_refresh_character(true)

func _refresh_character(_animate: bool = false) -> void:
	var c: int = _game_settings.selected_character if _game_settings else 0
	for i in _char_buttons.size():
		var btn := _char_buttons[i]
		if btn == null:
			continue
		var selected := (i == c)
		btn.button_pressed = selected
		btn.modulate = Color.WHITE

	if lbl_status_p:
		lbl_status_p.text = "Seleccionado" if c == 0 else "Disponible"
		lbl_status_p.modulate = Color(0.88, 0.78, 0.50) if c == 0 else Color(0.60, 0.64, 0.70)
	if lbl_status_f:
		lbl_status_f.text = "Seleccionado" if c == 1 else "Disponible"
		lbl_status_f.modulate = Color(0.88, 0.78, 0.50) if c == 1 else Color(0.60, 0.64, 0.70)

	if char_info_label:
		if c == 0:
			char_info_label.text = "Uniforme escolar masculino · CEMSaD 22"
		else:
			char_info_label.text = "Uniforme escolar femenino · CEMSaD 22"
		char_info_label.modulate = Color(0.84, 0.78, 0.62)
	_refresh_shot_style_button()

func _ensure_shot_style_button() -> void:
	if char_select_view == null or _btn_shot_style != null:
		return
	_btn_shot_style = Button.new()
	_btn_shot_style.name = "BtnShotStyle"
	_btn_shot_style.focus_mode = Control.FOCUS_ALL
	_btn_shot_style.custom_minimum_size = Vector2(290, 32)
	_btn_shot_style.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_btn_shot_style.add_theme_font_size_override("font_size", 11)
	_btn_shot_style.pressed.connect(_toggle_shot_style)
	char_select_view.add_child(_btn_shot_style)
	var action_row := char_select_view.get_node_or_null("CharActionRow")
	if action_row:
		char_select_view.move_child(_btn_shot_style, action_row.get_index())
	UiJuice.attach_button(_btn_shot_style, sfx_select)
	_refresh_shot_style_button()

func _toggle_shot_style() -> void:
	var eff: int = int(_game_settings.get_effective_shot_style()) if (_game_settings and _game_settings.has_method("get_effective_shot_style")) else 0
	var next_style := 1 if eff == 0 else 0
	if _game_settings and _game_settings.has_method("set_selected_shot_style"):
		_game_settings.set_selected_shot_style(next_style)
	if sfx_select and sfx_select.is_inside_tree():
		sfx_select.pitch_scale = 1.12 if next_style == 1 else 0.98
		sfx_select.play()
	_refresh_shot_style_button()

func _refresh_shot_style_button() -> void:
	if _btn_shot_style == null:
		return
	var eff: int = int(_game_settings.get_effective_shot_style()) if (_game_settings and _game_settings.has_method("get_effective_shot_style")) else 0
	if eff == 1:
		_btn_shot_style.text = "Disparo: Destello Guinda (Doble haz · F / Y para cambiar)"
	else:
		_btn_shot_style.text = "Disparo: Pulso Guinda (Recto preciso · F / Y para cambiar)"

func _load_texture_resilient(path: String) -> Texture2D:
	return AssetLoader.load_texture(path)

func _select_difficulty(index: int) -> void:
	var current_d: int = _game_settings.difficulty if _game_settings else 1
	if index == current_d:
		_diff_buttons[index].button_pressed = true
		return
	if sfx_select and sfx_select.is_inside_tree():
		sfx_select.pitch_scale = 0.95 + index * 0.1
		sfx_select.play()
	if _game_settings:
		if _game_settings.has_method("set_difficulty"):
			_game_settings.set_difficulty(index)
		else:
			_game_settings.difficulty = index
	_refresh_difficulty(true)

func _refresh_difficulty(_animate: bool = false) -> void:
	var d: int = _game_settings.difficulty if _game_settings else 1
	var names := ["Fácil", "Normal", "Difícil"]
	for i in _diff_buttons.size():
		var btn := _diff_buttons[i]
		var selected := i == d
		btn.button_pressed = selected
		btn.text = names[i]
		btn.modulate = Color(1.0, 1.0, 1.0, 1.0) if selected else Color(0.75, 0.78, 0.82, 0.85)

	info_label.text = DIFFICULTY_INFO[d]
	info_label.modulate = DIFFICULTY_COLORS[d]
	_refresh_stage_and_audio_ui()

func _open_character_select() -> void:
	if _scene_transition and _scene_transition.is_busy:
		return
	if sfx_select and sfx_select.is_inside_tree():
		sfx_select.pitch_scale = 1.08
		sfx_select.play()
	if main_view:
		main_view.visible = false
	if char_select_view:
		char_select_view.visible = true
	_refresh_character(false)
	if btn_confirm_char and btn_confirm_char.is_inside_tree():
		btn_confirm_char.grab_focus()

func _close_character_select() -> void:
	if _scene_transition and _scene_transition.is_busy:
		return
	if sfx_select and sfx_select.is_inside_tree():
		sfx_select.pitch_scale = 0.95
		sfx_select.play()
	if char_select_view:
		char_select_view.visible = false
	if main_view:
		main_view.visible = true
	if btn_play and btn_play.is_inside_tree():
		btn_play.grab_focus()

func _start_game() -> void:
	if _scene_transition and _scene_transition.is_busy:
		return
	if _game_settings and _game_settings.has_method("lock_initial_difficulty"):
		_game_settings.lock_initial_difficulty()
	if sfx_select and sfx_select.is_inside_tree():
		sfx_select.pitch_scale = 1.15
		sfx_select.play()
	if _scene_transition and _scene_transition.has_method("change_scene"):
		_scene_transition.change_scene(LOADING_SCENE)
	else:
		get_tree().change_scene_to_file(LOADING_SCENE)

func _quit() -> void:
	if OS.has_feature("web") or OS.has_feature("ios"):
		return
	if _scene_transition and _scene_transition.is_busy:
		return
	get_tree().quit()

func _build_extra_controls() -> void:
	if _btn_materials_menu == null and get_node_or_null("BtnMaterialsMenu") == null:
		_btn_materials_menu = Button.new()
		_btn_materials_menu.name = "BtnMaterialsMenu"
		_btn_materials_menu.focus_mode = Control.FOCUS_ALL
		_btn_materials_menu.text = "⋮"
		_btn_materials_menu.tooltip_text = "Biblioteca de Materiales del Juego (Personajes, Música, Escenarios y Más)"
		_btn_materials_menu.custom_minimum_size = Vector2(40, 40)
		_btn_materials_menu.z_index = 40
		_btn_materials_menu.add_theme_font_size_override("font_size", 20)
		var msb := StyleBoxFlat.new()
		msb.bg_color = Color(0.11, 0.13, 0.21, 0.92)
		msb.border_color = Color(0.86, 0.72, 0.34, 0.90)
		msb.set_border_width_all(2)
		msb.set_corner_radius_all(8)
		_btn_materials_menu.add_theme_stylebox_override("normal", msb)
		var msb_hover := msb.duplicate() as StyleBoxFlat
		msb_hover.bg_color = Color(0.20, 0.23, 0.36, 0.98)
		_btn_materials_menu.add_theme_stylebox_override("hover", msb_hover)
		_btn_materials_menu.pressed.connect(open_materials_gallery)
		add_child(_btn_materials_menu)
		UiJuice.attach_button(_btn_materials_menu, sfx_select)

	if _btn_credits == null and get_node_or_null("BtnCredits") == null:
		_btn_credits = Button.new()
		_btn_credits.name = "BtnCredits"
		_btn_credits.focus_mode = Control.FOCUS_ALL
		_btn_credits.text = "Créditos"
		_btn_credits.tooltip_text = "Ver Créditos Oficiales (Video 3:4 basado en README.md)"
		_btn_credits.custom_minimum_size = Vector2(88, 38)
		_btn_credits.z_index = 40
		_btn_credits.add_theme_font_size_override("font_size", 12)
		var csb := StyleBoxFlat.new()
		csb.bg_color = Color(0.11, 0.13, 0.21, 0.92)
		csb.border_color = Color(0.86, 0.72, 0.34, 0.90)
		csb.set_border_width_all(2)
		csb.set_corner_radius_all(8)
		_btn_credits.add_theme_stylebox_override("normal", csb)
		var csb_h := csb.duplicate() as StyleBoxFlat
		csb_h.bg_color = Color(0.20, 0.23, 0.36, 0.98)
		_btn_credits.add_theme_stylebox_override("hover", csb_h)
		_btn_credits.pressed.connect(open_credits_screen)
		add_child(_btn_credits)
		UiJuice.attach_button(_btn_credits, sfx_select)

	if main_view == null or main_view.get_node_or_null("UtilityRow") != null:
		return
	var action_row := main_view.get_node_or_null("ActionRow")
	var insert_idx := action_row.get_index() if action_row else main_view.get_child_count()

	var utility_row := HBoxContainer.new()
	utility_row.name = "UtilityRow"
	utility_row.alignment = BoxContainer.ALIGNMENT_CENTER
	utility_row.add_theme_constant_override("separation", 4)
	main_view.add_child(utility_row)
	main_view.move_child(utility_row, insert_idx)

	_btn_stage_prev = Button.new()
	_btn_stage_prev.text = "<"
	_btn_stage_prev.custom_minimum_size = Vector2(36, 36)
	_btn_stage_prev.add_theme_font_size_override("font_size", 11)
	_btn_stage_prev.pressed.connect(_cycle_start_stage.bind(-1))
	utility_row.add_child(_btn_stage_prev)
	UiJuice.attach_button(_btn_stage_prev)

	_stage_label = Label.new()
	_stage_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stage_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_stage_label.add_theme_font_size_override("font_size", 11)
	utility_row.add_child(_stage_label)

	_btn_stage_next = Button.new()
	_btn_stage_next.text = ">"
	_btn_stage_next.custom_minimum_size = Vector2(36, 36)
	_btn_stage_next.add_theme_font_size_override("font_size", 11)
	_btn_stage_next.pressed.connect(_cycle_start_stage.bind(1))
	utility_row.add_child(_btn_stage_next)
	UiJuice.attach_button(_btn_stage_next)

	_btn_mute = Button.new()
	_btn_mute.name = "BtnAudioMute"
	_btn_mute.custom_minimum_size = Vector2(114, 36)
	_btn_mute.add_theme_font_size_override("font_size", 11)
	_btn_mute.pressed.connect(_toggle_mute_audio)
	utility_row.add_child(_btn_mute)
	UiJuice.attach_button(_btn_mute)

	_btn_vol_down = Button.new()
	_btn_vol_down.text = "-"
	_btn_vol_down.custom_minimum_size = Vector2(36, 36)
	_btn_vol_down.add_theme_font_size_override("font_size", 11)
	_btn_vol_down.pressed.connect(_step_music_volume.bind(-4.0))
	utility_row.add_child(_btn_vol_down)
	UiJuice.attach_button(_btn_vol_down)

	_vol_label = Label.new()
	_vol_label.name = "VolumeLevelLabel"
	_vol_label.custom_minimum_size = Vector2(34, 36)
	_vol_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vol_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_vol_label.add_theme_font_size_override("font_size", 11)
	utility_row.add_child(_vol_label)

	_btn_vol_up = Button.new()
	_btn_vol_up.text = "+"
	_btn_vol_up.custom_minimum_size = Vector2(36, 36)
	_btn_vol_up.add_theme_font_size_override("font_size", 11)
	_btn_vol_up.pressed.connect(_step_music_volume.bind(4.0))
	utility_row.add_child(_btn_vol_up)
	UiJuice.attach_button(_btn_vol_up)

	_record_label = Label.new()
	_record_label.name = "RecordLabel"
	_record_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_record_label.add_theme_font_size_override("font_size", 10)
	_record_label.add_theme_color_override("font_color", Color(0.84, 0.88, 0.68))
	main_view.add_child(_record_label)
	main_view.move_child(_record_label, utility_row.get_index() + 1)

func _cycle_start_stage(step: int) -> void:
	if _game_settings == null:
		return
	var unlocked_max := clampi(int(_game_settings.get("unlocked_stage_max")), 0, 5)
	if unlocked_max <= 0:
		return
	var cur := clampi(int(_game_settings.get("selected_start_stage")), 0, unlocked_max)
	var next := posmod(cur + step, unlocked_max + 1)
	if _game_settings.has_method("set_selected_start_stage"):
		_game_settings.set_selected_start_stage(next)
	if sfx_select and sfx_select.is_inside_tree():
		sfx_select.pitch_scale = 1.05
		sfx_select.play()
	_refresh_stage_and_audio_ui()

func _toggle_mute_audio() -> void:
	if _game_settings and _game_settings.has_method("toggle_mute"):
		_game_settings.toggle_mute()
	if sfx_select and sfx_select.is_inside_tree() and (not _game_settings or not bool(_game_settings.get("muted"))):
		sfx_select.pitch_scale = 1.0
		sfx_select.play()
	_refresh_stage_and_audio_ui()

func _step_music_volume(delta_db: float) -> void:
	if _game_settings == null:
		return
	if _game_settings.has_method("set_music_volume_db"):
		_game_settings.set_music_volume_db(float(_game_settings.get("music_volume_db")) + delta_db)
	if _game_settings.has_method("set_sfx_volume_db"):
		_game_settings.set_sfx_volume_db(float(_game_settings.get("sfx_volume_db")) + delta_db)
	if sfx_select and sfx_select.is_inside_tree():
		sfx_select.pitch_scale = 1.08 if delta_db > 0.0 else 0.92
		sfx_select.play()
	_refresh_stage_and_audio_ui()

func _refresh_stage_and_audio_ui() -> void:
	if _stage_label == null:
		return
	var is_story := _game_settings != null and int(_game_settings.get("game_mode")) == 1
	var unlocked_max := clampi(int(_game_settings.get("unlocked_stage_max")), 0, 5) if _game_settings else 0
	var start_stage := clampi(int(_game_settings.get("selected_start_stage")), 0, unlocked_max) if _game_settings else 0
	if is_story:
		_stage_label.text = "Inicio Historia: Acto I"
		_btn_stage_prev.disabled = true
		_btn_stage_next.disabled = true
	else:
		_stage_label.text = "Inicio: %s" % STAGE_SHORT_NAMES[start_stage]
		var can_cycle := unlocked_max > 0
		_btn_stage_prev.disabled = not can_cycle
		_btn_stage_next.disabled = not can_cycle

	var is_muted := bool(_game_settings.get("muted")) if _game_settings else false
	if _btn_mute:
		if _last_input_was_touch or MobileControls.is_touch_device():
			_btn_mute.text = "Audio: OFF" if is_muted else "Audio: Activo"
		else:
			_btn_mute.text = "Audio: OFF (V)" if is_muted else "Audio: Activo (V)"
	if _vol_label:
		var vol_db := float(_game_settings.get("music_volume_db")) if _game_settings else -8.0
		var vol_pct := clampi(roundi((vol_db + 60.0) / 60.0 * 100.0), 0, 100)
		_vol_label.text = "0%" if is_muted else ("%d%%" % vol_pct)

	if _record_label:
		var d: int = _game_settings.difficulty if _game_settings else 1
		var rec: Dictionary = _game_settings.get_record_for_difficulty(d) if (_game_settings and _game_settings.has_method("get_record_for_difficulty")) else {}
		if rec.is_empty():
			_record_label.text = "Récord: Completa la campaña para registrar marca"
		else:
			var t_sec := float(rec.get("best_time", 0.0))
			var mins := floori(t_sec / 60.0)
			var secs := int(t_sec) % 60
			_record_label.text = "Récord (%s): %02d:%02d · Redimidos: %d" % [
				["Fácil", "Normal", "Difícil"][clampi(d, 0, 2)],
				mins, secs, int(rec.get("best_defeated", 0))
			]

func open_materials_gallery() -> void:
	if _scene_transition and _scene_transition.is_busy:
		return
	if _materials_gallery != null and is_instance_valid(_materials_gallery):
		return
	if sfx_select and sfx_select.is_inside_tree():
		sfx_select.pitch_scale = 1.08
		sfx_select.play()
	_materials_gallery = MaterialsGalleryClass.new()
	_materials_gallery.closed.connect(_on_materials_gallery_closed)
	add_child(_materials_gallery)

func _close_materials_gallery() -> void:
	if _materials_gallery != null and is_instance_valid(_materials_gallery):
		_materials_gallery.queue_free()
	_on_materials_gallery_closed()

func _on_materials_gallery_closed() -> void:
	_materials_gallery = null
	if _game_settings and _game_settings.has_method("play_menu_music"):
		_game_settings.play_menu_music()
	if btn_play and btn_play.is_inside_tree():
		btn_play.grab_focus()

func open_credits_screen() -> void:
	if _scene_transition and _scene_transition.is_busy:
		return
	if _credits_screen != null and is_instance_valid(_credits_screen):
		return
	if sfx_select and sfx_select.is_inside_tree():
		sfx_select.pitch_scale = 1.05
		sfx_select.play()
	var cs_res := load(CREDITS_SCREEN_PATH) as PackedScene
	if cs_res == null:
		return
	_credits_screen = cs_res.instantiate()
	_credits_screen.closed.connect(_on_credits_closed)
	add_child(_credits_screen)

func _close_credits_screen() -> void:
	if _credits_screen != null and is_instance_valid(_credits_screen):
		_credits_screen.queue_free()
	_on_credits_closed()

func _on_credits_closed() -> void:
	_credits_screen = null
	if _game_settings and _game_settings.has_method("play_menu_music"):
		_game_settings.play_menu_music()
	if btn_play and btn_play.is_inside_tree():
		btn_play.grab_focus()
