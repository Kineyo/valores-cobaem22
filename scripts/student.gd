extends CharacterBody2D
class_name Student

signal cheered_up(student: Student)

enum State {
	SAD,
	RELIEVED,
	HAPPY
}

enum Gender {
	STUDENT_M,
	STUDENT_F
}

const BossDataClass := preload("res://scripts/boss_data.gd")
const AllyBrainClass := preload("res://scripts/ally_brain.gd")

const INTERACT_RANGE_SQ := 5625.0

const PHRASES_SAD := [
	"Me da pena abrir la mochila y que se burlen.",
	"Nadie dice nada cuando empujan en el pasillo.",
	"Siento un nudo en la garganta antes de entrar al salón.",
	"Ojalá alguien se sentara conmigo en el receso.",
	"El ambiente se siente frío y distante."
]

const PHRASES_HAPPY := [
	"¡Ya no estamos solos! Seguimos contigo paso a paso.",
	"El respeto y la empatía rompen cualquier sombra.",
	"¡Cuidado con los proyectiles, compañero! Aquí vamos juntos.",
	"¡Vamos hacia la meta, orgullo CEMSaD 22!",
	"Entre todos nos cuidamos en el plantel."
]

const PHRASES_HAPPY_PLAYER_F_MIXED := [
	"¡Ya no estamos solos! Seguimos contigo paso a paso, compañera.",
	"El respeto y la empatía rompen cualquier sombra.",
	"¡Cuidado con los proyectiles, compañera! Aquí vamos juntos.",
	"¡Vamos hacia la meta, orgullo CEMSaD 22!",
	"Entre todos nos cuidamos en el plantel."
]

const PHRASES_HAPPY_PLAYER_F_BOTH := [
	"¡Ya no estamos solas! Seguimos contigo paso a paso, amiga.",
	"El respeto y la empatía rompen cualquier sombra.",
	"¡Cuidado con los proyectiles, compañera! Aquí vamos juntas.",
	"¡Vamos juntas hacia la meta, orgullo CEMSaD 22!",
	"Entre todas nos cuidamos en el plantel."
]

const INTERACT_EXCHANGES_SAD := [
	"¿Todo bien? Aquí estoy si necesitas apoyo.",
	"No te quedes callado, ¿vamos juntos hacia la salida?",
	"Respira hondo, ahorita resolvemos esto entre todos."
]

const INTERACT_EXCHANGES_HAPPY := [
	"¡Ánimo! Yo te cubro el flanco.",
	"¿Seguimos? Ya casi despejamos esta zona.",
	"Gracias por acercarte, ¡vamos con todo!"
]

@export var student_name: String = "Estudiante"
@export var gender: Gender = Gender.STUDENT_M
@export var initial_state: State = State.SAD
@export var influence_radius: float = 240.0
@export var can_heal_player: bool = true
@export var can_assist_in_combat: bool = true
@export var level_ref: Node2D = null

var current_state: State = State.SAD
var player: CharacterBody2D = null
var brain: AllyBrain = null
var is_combat_ally: bool = false

var _anim_time: float = 0.0
var _has_healed: bool = false
var _dialog_cooldown: float = 0.0
var _interact_cooldown: float = 0.0
var _player_in_interact_range: bool = false
var _tear_timer: float = 0.0
var _heart_timer: float = 0.0
var _resist_timer: float = 0.0
var _pose_hold_timer: float = 0.0
var _squash_stretch: Vector2 = Vector2.ONE
var _base_sprite_scale: Vector2 = Vector2.ONE
var _scaled_texture: Texture2D = null
var _tex_idle: Texture2D = null
var _tex_walk_right: Texture2D = null
var _tex_walk_left: Texture2D = null
var _tex_back: Texture2D = null
var _tex_attack: Texture2D = null
var _resolved_folder: String = ""
var collision_shape: CollisionShape2D = null
var sprite: Sprite2D = null
var _interact_prompt: Label = null

static func normalize_name(raw: String) -> String:
	var s := raw.to_lower().strip_edges()
	s = s.replace("á", "a").replace("é", "e").replace("í", "i").replace("ó", "o").replace("ú", "u").replace("ü", "u").replace("ñ", "n")
	return s

func _ready() -> void:
	y_sort_enabled = true
	add_to_group("students")
	current_state = initial_state
	_anim_time = randf() * TAU

	_setup_collision()
	_setup_sprite()
	_setup_prompt()
	if current_state == State.HAPPY and can_assist_in_combat:
		activate_combat_ally()
	queue_redraw()

func _setup_prompt() -> void:
	_interact_prompt = Label.new()
	_interact_prompt.text = "[E] Hablar"
	_interact_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_interact_prompt.add_theme_font_size_override("font_size", 9)
	_interact_prompt.add_theme_color_override("font_color", Color(1.0, 0.95, 0.65))
	_interact_prompt.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.10))
	_interact_prompt.add_theme_constant_override("outline_size", 3)
	_interact_prompt.position = Vector2(-48, -62)
	_interact_prompt.size = Vector2(96, 18)
	_interact_prompt.z_index = 22
	_interact_prompt.visible = false
	add_child(_interact_prompt)

func _load_tex_safe(path: String) -> Texture2D:
	return AssetLoader.load_texture(path)

func _setup_sprite() -> void:
	var s_canon := normalize_name(student_name)
	var folder_candidates: Array[String] = [
		"res://assets/characters/%s/" % s_canon,
	]
	if "mateo" in s_canon:
		folder_candidates.append("res://assets/characters/mateo_laboratorio/")
	elif "maria" in s_canon:
		folder_candidates.append("res://assets/characters/maria_cafeteria/")
	elif "valeria" in s_canon:
		folder_candidates.append("res://assets/characters/valeria_plaza/")
	elif "fernanda" in s_canon:
		folder_candidates.append("res://assets/characters/fernanda_biblioteca/")
	elif "diego" in s_canon:
		folder_candidates.append("res://assets/characters/diego_computo/")
	elif "sofia" in s_canon:
		folder_candidates.append("res://assets/characters/sofia_direccion/")
	elif "alejandro" in s_canon or "emiliano" in s_canon:
		folder_candidates.append("res://assets/characters/alejandro_cancha/")

	var extra_files: Array[String] = []
	if "maestro" in s_canon or "desinteres" in s_canon:
		extra_files.append("res://assets/characters/maestro_desinteres_redeemed/idle.png")
	elif "coordinador" in s_canon:
		extra_files.append("res://assets/characters/coordinador/normal_frente.png")
		extra_files.append("res://assets/characters/coordinador/hablando_frente.png")

	var name_hash := absi(s_canon.hash())
	if gender == Gender.STUDENT_F:
		var female_folders := [
			"res://assets/characters/valeria_plaza/",
			"res://assets/characters/maria_cafeteria/",
			"res://assets/characters/fernanda_biblioteca/",
			"res://assets/characters/sofia_direccion/"
		]
		folder_candidates.append(female_folders[name_hash % female_folders.size()])
	else:
		var male_folders := [
			"res://assets/characters/mateo_laboratorio/",
			"res://assets/characters/alejandro_cancha/",
			"res://assets/characters/diego_computo/"
		]
		folder_candidates.append(male_folders[name_hash % male_folders.size()])

	var tex: Texture2D = null
	for folder in folder_candidates:
		var candidate := _load_tex_safe(folder + "idle.png")
		if candidate != null:
			_resolved_folder = folder
			tex = candidate
			break
	if tex == null:
		for path in extra_files:
			tex = _load_tex_safe(path)
			if tex != null:
				break

	_tex_idle = tex
	if not _resolved_folder.is_empty():
		_tex_walk_right = _load_tex_safe(_resolved_folder + "walk_right.png")
		_tex_walk_left = _load_tex_safe(_resolved_folder + "walk_left.png")
		_tex_back = _load_tex_safe(_resolved_folder + "back.png")
		_tex_attack = _load_tex_safe(_resolved_folder + "attack.png")
	if _tex_walk_right == null: _tex_walk_right = _tex_idle
	if _tex_walk_left == null: _tex_walk_left = _tex_idle
	if _tex_back == null: _tex_back = _tex_idle
	if _tex_attack == null: _tex_attack = _tex_idle

	if tex:
		sprite = Sprite2D.new()
		sprite.texture = tex
		var max_dim := float(maxi(1, maxi(tex.get_width(), tex.get_height())))
		var s := 51.2 / max_dim
		_base_sprite_scale = Vector2(s, s)
		_scaled_texture = tex
		sprite.scale = _base_sprite_scale
		sprite.position = Vector2(0, -22)
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(sprite)

func activate_combat_ally() -> void:
	if not can_assist_in_combat:
		return
	if brain == null:
		brain = AllyBrainClass.new()
		brain.name = "AllyBrain"
		add_child(brain)
	brain.configure(self, level_ref, student_name)
	is_combat_ally = true

func take_ally_bump(hit_dir: Vector2) -> void:
	if _resist_timer > 0.0 or current_state != State.HAPPY:
		return
	_resist_timer = 0.8
	_squash_stretch = Vector2(1.25, 0.8)
	if hit_dir.length_squared() > 0.01:
		velocity = hit_dir.normalized() * 80.0
	var fx := _get_fx()
	var p = get_parent() if get_parent() else self
	if fx:
		fx.floating_text(p, global_position + Vector2(0, -44), "Resisto", Color(0.55, 0.92, 1.0), 11)

func _setup_collision() -> void:
	if get_node_or_null("CollisionShape2D") == null:
		collision_shape = CollisionShape2D.new()
		var capsule := CapsuleShape2D.new()
		capsule.radius = 10.0
		capsule.height = 24.0
		collision_shape.shape = capsule
		collision_shape.position = Vector2(0, -12)
		add_child(collision_shape)
	collision_layer = 32
	collision_mask = 1

func _physics_process(delta: float) -> void:
	_anim_time += delta
	if _dialog_cooldown > 0.0:
		_dialog_cooldown -= delta
	if _interact_cooldown > 0.0:
		_interact_cooldown -= delta
	if _resist_timer > 0.0:
		_resist_timer = maxf(0.0, _resist_timer - delta)

	match current_state:
		State.SAD:
			_process_sad_state(delta)
		State.RELIEVED:
			pass
		State.HAPPY:
			_process_happy_state(delta)

	_check_player_proximity()

	if current_state != State.RELIEVED:
		_squash_stretch = _squash_stretch.lerp(Vector2.ONE, minf(1.0, 10.0 * delta))

	if sprite:
		if sprite.texture != null and sprite.texture != _scaled_texture:
			var max_d := float(maxi(1, maxi(sprite.texture.get_width(), sprite.texture.get_height())))
			var ns := 51.2 / max_d
			_base_sprite_scale = Vector2(ns, ns)
			_scaled_texture = sprite.texture
		sprite.scale = _base_sprite_scale * _squash_stretch
		if current_state == State.SAD:
			sprite.modulate = Color(0.78, 0.78, 0.85)
			sprite.position.y = -18.0 + sin(_anim_time * 2.5) * 1.5
		elif current_state == State.HAPPY:
			sprite.modulate = Color(0.65, 0.92, 1.0) if _resist_timer > 0.0 else Color.WHITE
			var bob := absf(sin(_anim_time * 7.5)) * 3.5 if velocity.length_squared() > 225.0 else sin(_anim_time * 2.4) * 1.2
			sprite.position.y = -20.0 - bob
		else:
			sprite.position.y = -20.0

func _process_sad_state(delta: float) -> void:
	_tear_timer -= delta
	if _tear_timer <= 0.0:
		_tear_timer = randf_range(2.0, 4.0)
		_spawn_tear_particle()

func _get_fx() -> Node:
	if is_inside_tree():
		return get_node_or_null("/root/Fx")
	return null

func _process_relieved_state(_delta: float) -> void:
	pass

func _process_happy_state(delta: float) -> void:
	_heart_timer -= delta
	if _heart_timer <= 0.0:
		_heart_timer = randf_range(3.0, 5.5)
		_spawn_happy_particle()

	if not can_assist_in_combat:
		return
	if brain == null:
		activate_combat_ally()
	if brain != null and _resist_timer <= 0.0:
		if _pose_hold_timer > 0.0:
			_pose_hold_timer = maxf(0.0, _pose_hold_timer - delta)
		brain.level_ref = level_ref
		var act := brain.tick(delta)
		var target_vel: Vector2 = act.get("velocity", Vector2.ZERO)
		var accel := 720.0 if target_vel.length_squared() > velocity.length_squared() else 860.0
		velocity = velocity.move_toward(target_vel, accel * delta)
		if is_inside_tree() and PhysicsServer2D.body_get_space(get_rid()).is_valid():
			move_and_slide()
		else:
			position += velocity * delta
		_update_ally_pose_texture(act)

func _update_ally_pose_texture(act: Dictionary) -> void:
	if sprite == null:
		return
	var facing: Vector2 = act.get("facing", Vector2.DOWN)
	var is_attacking: bool = bool(act.get("attacking", false))
	if is_attacking and _tex_attack != null:
		sprite.texture = _tex_attack
		sprite.flip_h = (facing.x < -0.15)
		_pose_hold_timer = 0.08
		return

	if _pose_hold_timer > 0.0:
		return

	var next_tex: Texture2D = sprite.texture
	if velocity.length_squared() > 225.0:
		if absf(velocity.x) >= absf(velocity.y) * 1.25:
			next_tex = _tex_walk_right if velocity.x >= 0.0 else _tex_walk_left
		elif absf(velocity.y) >= absf(velocity.x) * 1.25:
			next_tex = _tex_back if velocity.y < 0.0 else _tex_idle
	elif facing.y < -0.55 and absf(facing.x) < 0.4:
		next_tex = _tex_back
	else:
		next_tex = _tex_idle

	if next_tex != null and next_tex != sprite.texture:
		sprite.flip_h = false
		sprite.texture = next_tex
		_pose_hold_timer = 0.12
	else:
		sprite.flip_h = false

func is_sad() -> bool:
	return current_state == State.SAD

func cheer_up() -> void:
	if current_state == State.SAD:
		_start_relieved_transition()
	elif current_state == State.HAPPY and can_assist_in_combat and not is_combat_ally:
		activate_combat_ally()

func _start_relieved_transition() -> void:
	current_state = State.RELIEVED
	_squash_stretch = Vector2(1.3, 0.7)
	var fx = _get_fx()
	var parent = get_parent() if get_parent() else self
	if fx:
		fx.floating_text(parent, global_position + Vector2(0, -42), "¡Qué alivio!", Color(0.9, 1.0, 0.6), 13)
		fx.burst(parent, global_position + Vector2(0, -20), Color(1.0, 0.9, 0.4), 10, 100.0)

	var tw := create_tween()
	tw.tween_property(self, "_squash_stretch", Vector2(0.8, 1.25), 0.15)
	tw.tween_property(self, "_squash_stretch", Vector2.ONE, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		if not is_instance_valid(self):
			return
		current_state = State.HAPPY
		activate_combat_ally()
		cheered_up.emit(self)
	)

func cheer_up_area(epicenter: Vector2, radius: float = 240.0) -> void:
	if current_state != State.HAPPY:
		if global_position.distance_squared_to(epicenter) <= radius * radius:
			cheer_up()

func _check_player_proximity() -> void:
	if not player or not is_instance_valid(player):
		if not is_inside_tree():
			return
		var p_nodes := get_tree().get_nodes_in_group("player")
		if not p_nodes.is_empty():
			player = p_nodes[0]
		else:
			_player_in_interact_range = false
			if _interact_prompt:
				_interact_prompt.visible = false
			return

	var dist_sq := global_position.distance_squared_to(player.global_position)
	_player_in_interact_range = (dist_sq <= INTERACT_RANGE_SQ)
	if _interact_prompt:
		_interact_prompt.visible = _player_in_interact_range and ("can_control" in player and player.can_control)

	if dist_sq <= 4900.0:
		if _dialog_cooldown <= 0.0:
			_speak_proximity_dialog()
			_dialog_cooldown = 4.5

		if current_state == State.HAPPY and can_heal_player and not _has_healed:
			if player.health < player.max_health:
				_heal_player()

func _unhandled_input(event: InputEvent) -> void:
	if not is_inside_tree() or get_viewport() == null:
		return
	if not _player_in_interact_range or _interact_cooldown > 0.0:
		return
	if not player or not is_instance_valid(player) or not ("can_control" in player and player.can_control):
		return

	var triggered := false
	if event.is_action_pressed("empathy_pulse") or event.is_action_pressed("use_item"):
		triggered = true
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		triggered = true
	elif event is InputEventScreenTouch and event.pressed:
		var world_pos: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * event.position
		if world_pos.distance_squared_to(global_position + Vector2(0, -20)) <= 1600.0:
			triggered = true
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var world_pos: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * event.position
		if world_pos.distance_squared_to(global_position + Vector2(0, -20)) <= 1600.0:
			triggered = true

	if triggered:
		_trigger_active_interaction()
		get_viewport().set_input_as_handled()

func _trigger_active_interaction() -> void:
	_interact_cooldown = 1.8
	_dialog_cooldown = 4.5
	_squash_stretch = Vector2(1.14, 0.88)

	var col := _get_student_theme_color()
	var line := _pick_student_quote()
	if line.is_empty():
		var pool := INTERACT_EXCHANGES_SAD if current_state == State.SAD else INTERACT_EXCHANGES_HAPPY
		line = pool[randi() % pool.size()]

	var fx = _get_fx()
	var parent = get_parent() if get_parent() else self
	if fx:
		fx.floating_text(parent, global_position + Vector2(0, -52), "%s: %s" % [student_name, line], col, 12)

	if current_state == State.HAPPY and can_heal_player and not _has_healed and player != null and is_instance_valid(player) and player.health < player.max_health:
		_heal_player()

func _get_student_theme_color() -> Color:
	var s_name_clean := normalize_name(student_name)
	for entry in BossDataClass.RESCUE_STUDENTS_DATA:
		var entry_name := normalize_name(str(entry.get("name", "")))
		if not entry_name.is_empty() and (entry_name == s_name_clean or entry_name in s_name_clean):
			return entry.get("color", Color.WHITE)
	return Color(0.7, 0.75, 0.95) if current_state == State.SAD else Color(1.0, 0.95, 0.5)

func _pick_student_quote() -> String:
	var s_name_clean := normalize_name(student_name)
	var is_fem := _is_female_player()
	var char_data: Dictionary = StoryData.get_secondary_character(s_name_clean, 1 if is_fem else 0)
	if not char_data.is_empty():
		var state_key: String = "state_afflicted" if current_state == State.SAD else "state_redeemed"
		var state_info: Dictionary = char_data.get(state_key, {})
		var quotes: Array = state_info.get("quotes", [])
		if not quotes.is_empty():
			return str(quotes[randi() % quotes.size()])
	return ""

func _is_female_player() -> bool:
	if is_inside_tree():
		var gs := get_node_or_null("/root/GameSettings")
		if gs and "selected_character" in gs:
			return int(gs.get("selected_character")) == 1
	return false

func _speak_proximity_dialog() -> void:
	var phrase := _pick_student_quote()
	var col := _get_student_theme_color()
	var is_fem := _is_female_player()

	if phrase.is_empty():
		if current_state == State.SAD:
			phrase = PHRASES_SAD[randi() % PHRASES_SAD.size()]
		else:
			var pool: Array = PHRASES_HAPPY
			if is_fem:
				pool = PHRASES_HAPPY_PLAYER_F_BOTH if gender == Gender.STUDENT_F else PHRASES_HAPPY_PLAYER_F_MIXED
			phrase = pool[randi() % pool.size()]

	var fx = _get_fx()
	var parent = get_parent() if get_parent() else self
	if fx:
		fx.floating_text(parent, global_position + Vector2(0, -45), phrase, col, 11)

func _heal_player() -> void:
	if player == null or not is_instance_valid(player):
		return
	_has_healed = true
	player.health = mini(player.max_health, player.health + 1)
	player.health_changed.emit(player.health, player.max_health)

	var fx = _get_fx()
	var parent = get_parent() if get_parent() else self
	if fx:
		fx.floating_text(parent, global_position + Vector2(0, -50), "+1 Esperanza", Color(0.4, 1.0, 0.5), 14)
		fx.burst(parent, player.global_position, Color(1.0, 0.3, 0.5), 12, 140.0)

func _spawn_tear_particle() -> void:
	var fx = _get_fx()
	var parent = get_parent() if get_parent() else self
	if fx:
		fx.burst(parent, global_position + Vector2(randf_range(-4, 4), -22), Color(0.4, 0.7, 1.0, 0.6), 3, 40.0)

func _spawn_happy_particle() -> void:
	var fx = _get_fx()
	var parent = get_parent() if get_parent() else self
	if fx:
		fx.burst(parent, global_position + Vector2(0, -32), Color(1.0, 0.45, 0.65), 5, 80.0)

func _draw() -> void:
	var shadow_col := Color(0.06, 0.08, 0.12, 0.35)
	draw_rect(Rect2(-11, -4, 22, 6), shadow_col)
	draw_rect(Rect2(-9, -6, 18, 10), shadow_col)
