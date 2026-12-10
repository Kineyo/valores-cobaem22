extends Node2D

const MENU_SCENE := "res://scenes/menu.tscn"
const LEVEL_SCENE := preload("res://scenes/level.tscn")
const CUTSCENE_SCENE := preload("res://scenes/story_cutscene.tscn")
const FINAL_CEREMONY_SCENE := preload("res://scenes/final_ceremony.tscn")
const LOADING_SCREEN_SCENE := preload("res://scenes/loading_screen.tscn")
const UNDERTALE_CLIMAX_SCENE := preload("res://scenes/undertale_climax.tscn")
const UNDERTALE_BATTLE_SCENE := preload("res://scenes/undertale_battle.tscn")
const CLASSROOM_MINIGAME_SCENE := preload("res://scenes/classroom_minigame.tscn")
const INTERLUDE_MINIGAME_SCENE := preload("res://scenes/interlude_minigame.tscn")

@onready var level_container: Node2D = $LevelContainer
@onready var hud: HUD = $HUD

var current_level_index: int = 0
var levels: Array[Dictionary] = []
var active_level: Level = null
var active_ceremony: Node2D = null
var active_cutscene: Control = null
var active_undertale_battle: CanvasLayer = null
var active_undertale_climax: CanvasLayer = null
var active_classroom_minigame: CanvasLayer = null
var active_interlude_minigame: CanvasLayer = null
var _final_loading_layer: CanvasLayer = null
var _transition_curtain_layer: CanvasLayer = null
var _transition_curtain_rect: ColorRect = null
var _transition_curtain_tween: Tween = null
var _pending_interlude_reward: Dictionary = {}
var last_applied_interlude_reward: Dictionary = {}
var last_interlude_won: bool = false
var _played_interludes: Array[int] = []

var game_finished: bool = false
var _campaign_completed: bool = false
var _is_stage_transitioning: bool = false
var _transition_epoch: int = 0
var enemies_defeated: int = 0
var elapsed_time: float = 0.0

var _cached_goal_pos: Vector2 = Vector2.ZERO
var _cached_total_dist: float = 1.0
var _max_reached_dist: float = 0.0

var _cleared_classrooms: Dictionary = {}
var _saved_exterior_boss_defeated: Dictionary = {}
var _saved_exterior_defeated_count: Dictionary = {}
var _saved_player_health: int = -1
var _in_classroom_from_door: bool = false
var _return_exterior_index: int = 0
var _returning_from_classroom: bool = false
var _saved_held_item: String = ""
var _stage_start_enemies_defeated: int = 0
var _in_retry_reload: bool = false

func _gs():
	return get_node_or_null("/root/GameSettings") if is_inside_tree() else null

func _st():
	return get_node_or_null("/root/SceneTransition") if is_inside_tree() else null

func _is_test_runtime() -> bool:
	var gs = _gs()
	return bool(gs.get("is_test_mode")) if gs else false

func _ready() -> void:
	setup_inputs()
	var gs = _gs()
	if gs:
		if gs.has_method("lock_initial_difficulty"):
			gs.lock_initial_difficulty()
		if gs.has_method("play_game_music"):
			gs.play_game_music()

	levels = LevelManager.get_all_campaign_stages()

	hud.restart_game.connect(_on_restart_game)
	hud.go_to_menu.connect(_on_go_to_menu)
	if hud.has_signal("use_item_requested"):
		hud.use_item_requested.connect(_on_use_item_requested)
	if hud.mobile_controls and hud.mobile_controls.has_signal("aim_vector_changed"):
		if not hud.mobile_controls.aim_vector_changed.is_connected(_on_mobile_aim_changed):
			hud.mobile_controls.aim_vector_changed.connect(_on_mobile_aim_changed)
	if hud.mobile_controls and hud.mobile_controls.has_signal("move_vector_changed"):
		if not hud.mobile_controls.move_vector_changed.is_connected(_on_mobile_move_changed):
			hud.mobile_controls.move_vector_changed.connect(_on_mobile_move_changed)
	var diff_text: String = str(gs.difficulty_name()) if (gs and gs.has_method("difficulty_name")) else "Normal"
	hud.set_difficulty_text(diff_text)

	if _is_story_mode():
		_start_story_mode()
	else:
		var sel_stage: int = int(gs.get("selected_start_stage")) if gs else 0
		var start_stage := clampi(sel_stage, 0, 5)
		var start_idx := clampi(start_stage * 2, 0, maxi(0, levels.size() - 1))
		load_level(start_idx)

func _exit_tree() -> void:
	_transition_epoch += 1
	_cleanup_active_overlays()
	var gs = _gs()
	if gs and gs.has_method("release_pause"):
		gs.release_pause(&"undertale_climax")
		gs.release_pause(&"classroom_minigame")
		gs.release_pause(&"interlude_minigame")

func _is_story_mode() -> bool:
	var gs = _gs()
	return gs != null and int(gs.get("game_mode")) == 1

func _start_story_mode() -> void:
	var epoch := _transition_epoch
	_show_story_cutscene(StoryData.get_prologue(), func():
		if not is_inside_tree() or epoch != _transition_epoch:
			return
		_show_story_act(1, func():
			if is_inside_tree() and epoch == _transition_epoch:
				load_level(0)
		)
	)

func _show_story_cutscene(cutscene_data: Dictionary, on_complete: Callable) -> void:
	if cutscene_data.is_empty():
		if on_complete.is_valid():
			on_complete.call()
		return
	_ensure_nodes()
	_clear_transition_curtain()
	var epoch := _transition_epoch
	if active_cutscene and is_instance_valid(active_cutscene):
		if active_cutscene.get_parent():
			active_cutscene.get_parent().remove_child(active_cutscene)
		active_cutscene.queue_free()
		active_cutscene = null
	var prev_can_pause := hud.can_pause if hud else true
	if hud:
		hud.can_pause = false
		_set_hud_gameplay_visible(false)
	var cutscene = CUTSCENE_SCENE.instantiate()
	active_cutscene = cutscene
	hud.add_child(cutscene)
	cutscene.setup_cutscene(cutscene_data)
	var finished_once := [false]
	cutscene.cutscene_finished.connect(func():
		if finished_once[0]:
			return
		finished_once[0] = true
		if active_cutscene == cutscene:
			active_cutscene = null
		if epoch != _transition_epoch or not is_inside_tree():
			return
		if hud and not game_finished:
			hud.can_pause = prev_can_pause
		if on_complete.is_valid():
			on_complete.call()
	, CONNECT_ONE_SHOT)
	cutscene.tree_exiting.connect(func():
		if active_cutscene == cutscene:
			active_cutscene = null
	, CONNECT_ONE_SHOT)

func _ensure_nodes() -> void:
	if level_container == null:
		level_container = get_node_or_null("LevelContainer")
	if hud == null:
		hud = get_node_or_null("HUD")

func _has_active_modal_overlay() -> bool:
	return (active_ceremony != null and is_instance_valid(active_ceremony)) \
		or (active_cutscene != null and is_instance_valid(active_cutscene)) \
		or (active_undertale_battle != null and is_instance_valid(active_undertale_battle)) \
		or (active_undertale_climax != null and is_instance_valid(active_undertale_climax)) \
		or (active_classroom_minigame != null and is_instance_valid(active_classroom_minigame)) \
		or (active_interlude_minigame != null and is_instance_valid(active_interlude_minigame)) \
		or (_final_loading_layer != null and is_instance_valid(_final_loading_layer))

func _restore_hud_after_overlay() -> void:
	if hud == null or not is_instance_valid(hud) or game_finished:
		return
	if _has_active_modal_overlay():
		return
	hud.can_pause = true
	_set_hud_gameplay_visible(true)
	_sync_boss_bar_from_active_level()

func _sync_boss_bar_from_active_level() -> void:
	if hud == null or active_level == null or not is_instance_valid(active_level):
		return
	if active_level.boss != null and is_instance_valid(active_level.boss) and not active_level.boss_defeated:
		var b_inst := active_level.boss
		var b_name: String = "Antivalor Mayor"
		var b_type: int = -1
		var hp: int = 10
		var max_hp: int = 10
		if b_inst is Boss:
			var typed_boss := b_inst as Boss
			b_type = typed_boss.boss_type
			if Boss.BOSS_DATA.has(b_type):
				b_name = Boss.BOSS_DATA[b_type].get("name", b_name)
			hp = typed_boss.current_hp
			max_hp = typed_boss.max_hp
		elif "boss_type" in b_inst:
			b_type = int(b_inst.get("boss_type"))
			var raw_data = b_inst.get("BOSS_DATA")
			if raw_data is Dictionary and raw_data.has(b_type):
				b_name = str(raw_data[b_type].get("name", b_name))
			hp = int(b_inst.get("current_hp") if "current_hp" in b_inst else 10)
			max_hp = int(b_inst.get("max_hp") if "max_hp" in b_inst else 10)
		hud.show_boss_bar(b_name, hp, max_hp)

func _ensure_transition_curtain(layer_idx: int = 95) -> void:
	if _transition_curtain_tween and _transition_curtain_tween.is_valid():
		_transition_curtain_tween.kill()
	_transition_curtain_tween = null
	if _transition_curtain_layer == null or not is_instance_valid(_transition_curtain_layer):
		_transition_curtain_layer = CanvasLayer.new()
		_transition_curtain_layer.name = "TransitionCurtainLayer"
		_transition_curtain_layer.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(_transition_curtain_layer)
		_transition_curtain_rect = ColorRect.new()
		_transition_curtain_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_transition_curtain_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_transition_curtain_rect.color = Color(0.03, 0.03, 0.06, 1.0)
		_transition_curtain_layer.add_child(_transition_curtain_rect)
	_transition_curtain_layer.layer = layer_idx
	if _transition_curtain_rect and is_instance_valid(_transition_curtain_rect):
		_transition_curtain_rect.visible = true
		_transition_curtain_rect.modulate.a = 1.0

func _show_transition_curtain() -> void:
	if not is_inside_tree():
		return
	_ensure_transition_curtain(95)

func _play_fade_in_curtain(duration: float = 0.22) -> void:
	if not is_inside_tree() or _is_test_runtime():
		return
	_ensure_transition_curtain(99)
	var epoch := _transition_epoch
	_transition_curtain_tween = create_tween()
	_transition_curtain_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_transition_curtain_tween.tween_property(_transition_curtain_rect, "modulate:a", 0.0, maxf(0.08, duration)) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_transition_curtain_tween.tween_callback(func():
		if epoch == _transition_epoch:
			_clear_transition_curtain()
	)

func _clear_transition_curtain() -> void:
	if _transition_curtain_tween and _transition_curtain_tween.is_valid():
		_transition_curtain_tween.kill()
	_transition_curtain_tween = null
	if _transition_curtain_layer and is_instance_valid(_transition_curtain_layer):
		if _transition_curtain_layer.get_parent():
			_transition_curtain_layer.get_parent().remove_child(_transition_curtain_layer)
		_transition_curtain_layer.queue_free()
	_transition_curtain_layer = null
	_transition_curtain_rect = null

# --- Carga de Niveles ---
func load_level(index: int) -> void:
	_ensure_nodes()
	_clear_transition_curtain()
	if levels.is_empty():
		levels = LevelManager.get_all_campaign_stages()
	if index < 0 or index >= levels.size():
		return

	current_level_index = index
	_is_stage_transitioning = false
	if not _in_classroom_from_door and not _returning_from_classroom and not _in_retry_reload:
		_stage_start_enemies_defeated = enemies_defeated
	_in_retry_reload = false

	active_level = null
	active_ceremony = null
	_set_hud_gameplay_visible(true)
	for child in level_container.get_children():
		level_container.remove_child(child)
		child.queue_free()

	active_level = LEVEL_SCENE.instantiate()
	level_container.add_child(active_level)

	var lvl_data: Dictionary = levels[current_level_index].duplicate(true)
	var c_idx: int = int(lvl_data.get("classroom_index", -1))
	if not lvl_data.get("is_classroom", false) and c_idx >= 0 and _cleared_classrooms.get(c_idx, false):
		lvl_data["is_classroom_cleared"] = true
	var returning_flag := _returning_from_classroom
	if returning_flag:
		if lvl_data.has("classroom_exit_spawn"):
			lvl_data["player_spawn"] = lvl_data["classroom_exit_spawn"]
		elif lvl_data.has("classroom_entrance_pos"):
			lvl_data["player_spawn"] = lvl_data["classroom_entrance_pos"] + Vector2(0, 48)
		lvl_data["returning_from_classroom"] = true
		if c_idx >= 0:
			lvl_data["exterior_boss_defeated"] = _saved_exterior_boss_defeated.get(c_idx, false)
			lvl_data["saved_defeated_in_level"] = _saved_exterior_defeated_count.get(c_idx, 0)

	active_level.player_health_changed.connect(_on_player_health_changed)
	active_level.player_died.connect(_on_player_died)
	active_level.enemy_defeated.connect(_on_enemy_defeated)
	active_level.level_completed.connect(_on_level_completed)
	active_level.quota_updated.connect(_on_quota_updated)
	active_level.boss_spawned.connect(_on_boss_spawned)
	active_level.boss_health_changed.connect(_on_boss_health_changed)
	active_level.boss_redeemed.connect(_on_boss_redeemed)
	if active_level.has_signal("boss_undertale_climax_requested"):
		active_level.boss_undertale_climax_requested.connect(_on_boss_undertale_climax_requested)
	active_level.enter_classroom_requested.connect(_on_enter_classroom_requested)
	if active_level.has_signal("player_inventory_changed"):
		active_level.player_inventory_changed.connect(_on_player_inventory_changed)
	if active_level.has_signal("esperanza_timer_updated"):
		active_level.esperanza_timer_updated.connect(_on_esperanza_timer_updated)

	active_level.setup_level(lvl_data)

	var gs = _gs()
	var base_max_hp: int = int(gs.get_param("max_health")) if (gs and gs.has_method("get_param")) else (active_level.player.max_health if active_level.player else 3)
	var cap_max_hp: int = base_max_hp + 2

	if _saved_player_health > 0 and active_level.player and is_instance_valid(active_level.player):
		if _saved_player_health > active_level.player.max_health:
			active_level.player.max_health = mini(cap_max_hp, _saved_player_health)
		active_level.player.health = clampi(_saved_player_health, 1, active_level.player.max_health)
		_saved_player_health = -1
	_returning_from_classroom = false
	if active_level.player and is_instance_valid(active_level.player) and active_level.player.has_method("set_held_item_silently"):
		active_level.player.set_held_item_silently(_saved_held_item)

	var reward_badge_text: String = ""
	var reward_badge_color: Color = Color(1.0, 0.88, 0.30)
	var reward_badge_duration: float = 0.0
	var reward_badge_countdown: bool = false
	var reward_clear_on_boss: bool = false
	var reward_intro_sub: String = ""

	if not _pending_interlude_reward.is_empty() and not bool(lvl_data.get("is_classroom", false)):
		var reward_data: Dictionary = _pending_interlude_reward.duplicate(true)
		_pending_interlude_reward = {}
		last_applied_interlude_reward = reward_data
		var r_kind := str(reward_data.get("kind", ""))
		var r_label := str(reward_data.get("label", ""))
		if active_level.player and is_instance_valid(active_level.player):
			match r_kind:
				"heart":
					if active_level.player.health < active_level.player.max_health:
						active_level.player.health = mini(active_level.player.max_health, active_level.player.health + 1)
						reward_badge_text = "+1 Corazón restaurado"
					elif active_level.player.max_health < cap_max_hp:
						active_level.player.max_health += 1
						active_level.player.health = active_level.player.max_health
						reward_badge_text = "+1 Corazón extra"
					else:
						active_level.player.empathy_cooldown_left = 0.0
						reward_badge_text = "Pulso de Empatía listo"
					active_level.player.health_changed.emit(active_level.player.health, active_level.player.max_health)
					reward_badge_color = Color(1.0, 0.36, 0.48)
					reward_badge_duration = 6.0
					reward_intro_sub = "Bono: %s" % reward_badge_text
				"shield":
					var shield_dur := maxf(2.0, float(reward_data.get("duration", 4.0)))
					if active_level.player.has_method("grant_spawn_protection"):
						active_level.player.grant_spawn_protection(shield_dur)
					reward_badge_text = "Escudo de Respeto"
					reward_badge_color = Color(0.32, 0.90, 1.0)
					reward_badge_duration = shield_dur
					reward_badge_countdown = true
					reward_intro_sub = "Bono: Escudo de Respeto (%.0fs)" % shield_dur
				"quota_bonus":
					var reduction := maxi(1, int(reward_data.get("amount", 1)))
					active_level.quota_to_boss = maxi(1, active_level.quota_to_boss - reduction)
					reward_badge_text = "Apoyo del Grupo (-%d cuota)" % reduction
					reward_badge_color = Color(1.0, 0.88, 0.25)
					reward_badge_duration = 0.0
					reward_clear_on_boss = true
					reward_intro_sub = "Bono: %s" % reward_badge_text
				"pulse_ready":
					active_level.player.empathy_cooldown_left = 0.0
					reward_badge_text = r_label if not r_label.is_empty() else "Pulso de Empatía listo"
					reward_badge_color = Color(0.45, 0.92, 1.0)
					reward_badge_duration = 5.0
					reward_intro_sub = "Bono: %s" % reward_badge_text

	var p_spawn: Vector2 = lvl_data.get("player_spawn", Vector2(100, 400))
	var g_pos: Vector2 = lvl_data.get("goal_position", Vector2(1000, 400))
	_cached_goal_pos = g_pos
	_cached_total_dist = maxf(1.0, p_spawn.distance_to(g_pos))
	_max_reached_dist = 0.0

	var title: String = lvl_data.get("title", "Nivel %d" % (current_level_index + 1))
	hud.can_pause = true
	hud.set_level_title(title)
	hud.reset_state()
	if hud.has_method("update_inventory_slot"):
		var held_info: Dictionary = Player.ITEM_DATA.get(_saved_held_item, {}) if not _saved_held_item.is_empty() else {}
		hud.update_inventory_slot(_saved_held_item, held_info)
	if not reward_badge_text.is_empty() and hud.has_method("show_reward_status"):
		hud.show_reward_status(reward_badge_text, reward_badge_color, reward_badge_duration, reward_badge_countdown, reward_clear_on_boss)

	var b_idx: int = clampi(int(lvl_data.get("building_id", floori(current_level_index * 0.5) + 1)) - 1, 0, 5)
	var is_cls: bool = bool(lvl_data.get("is_classroom", false))
	if gs and gs.has_method("play_stage_music"):
		gs.play_stage_music(b_idx, is_cls, false, false)
	if active_level.boss and is_instance_valid(active_level.boss):
		_on_boss_spawned(active_level.boss)
	if active_level.player and is_instance_valid(active_level.player):
		hud.update_hearts(active_level.player.health, active_level.player.max_health)
	hud.update_progress(0.0, _cached_total_dist)
	var quota_val: int = active_level.quota_to_boss
	hud.update_quota(active_level.defeated_in_level, quota_val)
	if active_level.boss_defeated:
		hud.set_boss_defeated(active_level.has_classroom and not active_level.is_classroom_cleared)
	if returning_flag:
		hud.show_intro("Patio exterior — ¡Salida lista!", "")
	elif not reward_intro_sub.is_empty():
		hud.show_intro(title, reward_intro_sub)
	else:
		var diff_intro: String = str(gs.difficulty_name()) if (current_level_index == 0 and gs and gs.has_method("difficulty_name")) else ""
		hud.show_intro(title, diff_intro)

func _process(delta: float) -> void:
	if not game_finished:
		elapsed_time += delta

	if active_level and active_level.player and is_instance_valid(active_level.player):
		var remaining_dist := active_level.player.position.distance_to(_cached_goal_pos)
		var current_dist := clampf(_cached_total_dist - remaining_dist, 0.0, _cached_total_dist)
		_max_reached_dist = maxf(_max_reached_dist, current_dist)
		hud.update_progress(_max_reached_dist, _cached_total_dist)
		if hud and hud.has_method("update_pulse_cooldown"):
			hud.update_pulse_cooldown(active_level.player.empathy_cooldown_left, Player.EMPATHY_PULSE_COOLDOWN)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F11 or (event.keycode == KEY_ENTER and event.alt_pressed):
			_toggle_fullscreen()
			get_viewport().set_input_as_handled()

func _toggle_fullscreen() -> void:
	var mode := DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

func _on_enemy_defeated(_enemy: Enemy) -> void:
	enemies_defeated += 1

func _on_quota_updated(defeated: int, quota: int) -> void:
	hud.update_quota(defeated, quota)

# --- Eventos de Jefe y Climax ---
func _on_boss_spawned(boss_inst: CharacterBody2D) -> void:
	var b_name: String = "Antivalor Mayor"
	var b_type: int = -1
	var hp: int = 10
	var max_hp: int = 10
	if boss_inst is Boss:
		var typed_boss := boss_inst as Boss
		b_type = typed_boss.boss_type
		if Boss.BOSS_DATA.has(b_type):
			b_name = Boss.BOSS_DATA[b_type].get("name", b_name)
		hp = typed_boss.current_hp
		max_hp = typed_boss.max_hp
	elif boss_inst != null and "boss_type" in boss_inst:
		b_type = int(boss_inst.get("boss_type"))
		var raw_data = boss_inst.get("BOSS_DATA")
		if raw_data is Dictionary and raw_data.has(b_type):
			b_name = str(raw_data[b_type].get("name", b_name))
		hp = int(boss_inst.get("current_hp") if "current_hp" in boss_inst else 10)
		max_hp = int(boss_inst.get("max_hp") if "max_hp" in boss_inst else 10)
	hud.show_boss_bar(b_name, hp, max_hp)
	if boss_inst != null and boss_inst.has_signal("special_phase_message"):
		var cb := Callable(self, "_on_boss_subtitle_message")
		if not boss_inst.special_phase_message.is_connected(cb):
			boss_inst.special_phase_message.connect(cb)
	var gs = _gs()
	if active_level and gs and gs.has_method("play_stage_music"):
		var lvl_data: Dictionary = active_level.level_data
		var b_idx: int = clampi(int(lvl_data.get("building_id", floori(current_level_index * 0.5) + 1)) - 1, 0, 5)
		var is_cls: bool = bool(lvl_data.get("is_classroom", false))
		var is_final: bool = (b_type == Boss.BossType.BULLYING)
		gs.play_stage_music(b_idx, is_cls, true, is_final)

func _on_boss_health_changed(hp: int, max_hp: int) -> void:
	hud.update_boss_bar(hp, max_hp)

func _on_boss_subtitle_message(msg: String) -> void:
	if hud and hud.has_method("show_boss_subtitle"):
		hud.show_boss_subtitle(msg, 2.2)

func _on_boss_redeemed(boss_inst: CharacterBody2D) -> void:
	hud.hide_boss_bar()
	if hud and hud.has_method("set_boss_defeated"):
		hud.set_boss_defeated(active_level != null and active_level.has_classroom and not active_level.is_classroom_cleared)
	var is_titanor: bool = (boss_inst is Boss and (boss_inst as Boss).boss_type == Boss.BossType.BULLYING) or (boss_inst != null and int(boss_inst.get("boss_type")) == 5)
	var gs = _gs()
	if active_level and not is_titanor and gs and gs.has_method("play_stage_music"):
		var lvl_data: Dictionary = active_level.level_data
		var b_idx: int = clampi(int(lvl_data.get("building_id", floori(current_level_index * 0.5) + 1)) - 1, 0, 5)
		var is_cls: bool = bool(lvl_data.get("is_classroom", false))
		gs.play_stage_music(b_idx, is_cls, false, false)
	if is_titanor:
		if active_level:
			if active_level.has_method("set_boss_desperation_fog"):
				active_level.set_boss_desperation_fog(false)
			active_level.stop_enemies()
			active_level.set_classroom_cleared(true)
		_cleared_classrooms[5] = true

func _on_boss_undertale_climax_requested(boss_inst: CharacterBody2D) -> void:
	if game_finished or active_undertale_climax != null or active_undertale_battle != null:
		return
	var epoch := _transition_epoch
	if hud:
		hud.can_pause = false
		_set_hud_gameplay_visible(false)
	var gs = _gs()
	if gs and gs.has_method("request_pause"):
		gs.request_pause(&"undertale_climax")
	if UndertaleBattle.should_trigger():
		var ub = UNDERTALE_BATTLE_SCENE.instantiate()
		active_undertale_battle = ub
		add_child(ub)
		var ub_done := [false]
		ub.battle_finished.connect(func():
			if ub_done[0]:
				return
			ub_done[0] = true
			if active_undertale_battle == ub:
				active_undertale_battle = null
			if epoch != _transition_epoch or not is_inside_tree():
				var gs_exit = _gs()
				if gs_exit and gs_exit.has_method("release_pause"):
					gs_exit.release_pause(&"undertale_climax")
				return
			_launch_undertale_hearts_climax(boss_inst, epoch)
		, CONNECT_ONE_SHOT)
		ub.tree_exiting.connect(func():
			if not ub_done[0] and active_undertale_battle == ub:
				active_undertale_battle = null
				var gs_safe = _gs()
				if gs_safe and gs_safe.has_method("release_pause"):
					gs_safe.release_pause(&"undertale_climax")
		, CONNECT_ONE_SHOT)
		return
	_launch_undertale_hearts_climax(boss_inst, epoch)

func _launch_undertale_hearts_climax(boss_inst: CharacterBody2D, epoch: int) -> void:
	var uc = UNDERTALE_CLIMAX_SCENE.instantiate()
	active_undertale_climax = uc
	add_child(uc)
	var uc_done := [false]
	uc.climax_finished.connect(func():
		if uc_done[0]:
			return
		uc_done[0] = true
		if active_undertale_climax == uc:
			active_undertale_climax = null
		var gs_rel = _gs()
		if gs_rel and gs_rel.has_method("release_pause"):
			gs_rel.release_pause(&"undertale_climax")
		if epoch != _transition_epoch or not is_inside_tree():
			return
		if boss_inst != null and is_instance_valid(boss_inst) and boss_inst.has_method("finish_undertale_climax"):
			boss_inst.finish_undertale_climax()
		_restore_hud_after_overlay()
		if active_level == null or not active_level.is_final_boss_celebrating:
			_complete_final_campaign_after_climax()
	, CONNECT_ONE_SHOT)
	uc.tree_exiting.connect(func():
		if not uc_done[0] and active_undertale_climax == uc:
			active_undertale_climax = null
			var gs_safe = _gs()
			if gs_safe and gs_safe.has_method("release_pause"):
				gs_safe.release_pause(&"undertale_climax")
	, CONNECT_ONE_SHOT)

func _complete_final_campaign_after_climax() -> void:
	if game_finished:
		return
	_is_stage_transitioning = true
	game_finished = true
	_campaign_completed = true
	var epoch := _transition_epoch
	var gs = _gs()
	if gs:
		if gs.has_method("unlock_stage"):
			gs.unlock_stage(5)
		var d_idx: int = int(gs.get("initial_difficulty"))
		if gs.has_method("record_campaign_completion"):
			gs.record_campaign_completion(d_idx, elapsed_time, enemies_defeated)
	await get_tree().create_timer(0.8).timeout
	if is_inside_tree() and epoch == _transition_epoch:
		if _is_story_mode():
			_show_epilogue_and_victory()
		else:
			_show_final_loading_screen_then_ceremony()

func _on_player_health_changed(current: int, max_hp: int) -> void:
	hud.update_hearts(current, max_hp)

func _on_player_inventory_changed(item_id: String, item_info: Dictionary) -> void:
	_saved_held_item = item_id
	if hud and hud.has_method("update_inventory_slot"):
		hud.update_inventory_slot(item_id, item_info)

func _on_esperanza_timer_updated(remaining: float, duration: float) -> void:
	if hud and hud.has_method("update_esperanza_bar"):
		hud.update_esperanza_bar(remaining, duration)

func _on_use_item_requested() -> void:
	if active_level and active_level.player and is_instance_valid(active_level.player) and active_level.player.has_method("use_held_item"):
		active_level.player.use_held_item()

func _on_mobile_aim_changed(aim_vec: Vector2) -> void:
	if active_level and active_level.player and is_instance_valid(active_level.player):
		active_level.player.mobile_aim_vector = aim_vec

func _on_mobile_move_changed(move_vec: Vector2) -> void:
	if active_level and active_level.player and is_instance_valid(active_level.player):
		active_level.player.mobile_move_vector = move_vec

func _get_unlocked_ally_names(stage_count: int) -> Array[String]:
	var all_names: Array[String] = ["Mateo", "María", "Valeria", "Fernanda", "Diego", "Sofía", "Alejandro"]
	var res: Array[String] = []
	for i in range(mini(all_names.size(), maxi(1, stage_count + 1))):
		res.append(all_names[i])
	return res

# --- Minijuegos y Transiciones ---
func _on_enter_classroom_requested(classroom_idx: int) -> void:
	launch_classroom_minigame(classroom_idx, true)

func launch_classroom_minigame(classroom_idx: int, from_exterior_door: bool = true) -> void:
	if game_finished or _is_stage_transitioning or active_classroom_minigame != null or active_interlude_minigame != null:
		return
	var epoch := _transition_epoch
	if hud:
		hud.can_pause = false
		_set_hud_gameplay_visible(false)
	var gs = _gs()
	if gs and gs.has_method("request_pause"):
		gs.request_pause(&"classroom_minigame")

	var mg := CLASSROOM_MINIGAME_SCENE.instantiate() as ClassroomMinigame
	active_classroom_minigame = mg
	add_child(mg)
	mg.setup_classroom(classroom_idx)
	_play_fade_in_curtain(0.20)
	var finished_once := [false]
	mg.minigame_finished.connect(func(cleared: bool, c_idx: int):
		if finished_once[0]:
			return
		finished_once[0] = true
		if active_classroom_minigame == mg:
			active_classroom_minigame = null
		var gs_rel = _gs()
		if gs_rel and gs_rel.has_method("release_pause"):
			gs_rel.release_pause(&"classroom_minigame")
		if epoch != _transition_epoch or not is_inside_tree():
			return
		_restore_hud_after_overlay()
		_play_fade_in_curtain(0.22)
		if from_exterior_door and active_level != null and is_instance_valid(active_level):
			if active_level.player != null and is_instance_valid(active_level.player):
				active_level.player.position = active_level.level_data.get("classroom_exit_spawn", active_level.player.position)
				active_level.player.velocity = Vector2.ZERO
				if active_level.player.has_method("grant_spawn_protection"):
					active_level.player.grant_spawn_protection(2.0)
		if cleared:
			_cleared_classrooms[c_idx] = true
			if from_exterior_door and active_level != null and is_instance_valid(active_level):
				active_level.set_classroom_cleared(true)
				if active_level.player and is_instance_valid(active_level.player) and active_level.player.health < active_level.player.max_health:
					active_level.player.health = mini(active_level.player.max_health, active_level.player.health + 1)
					active_level.player.health_changed.emit(active_level.player.health, active_level.player.max_health)
				if hud:
					hud.set_boss_defeated(false)
					hud.show_intro("¡Salón en Armonía!", "Meta del patio desbloqueada")
	, CONNECT_ONE_SHOT)
	mg.tree_exiting.connect(func():
		if not finished_once[0] and active_classroom_minigame == mg:
			active_classroom_minigame = null
			var gs_safe = _gs()
			if gs_safe and gs_safe.has_method("release_pause"):
				gs_safe.release_pause(&"classroom_minigame")
			if is_inside_tree() and epoch == _transition_epoch and not game_finished:
				_restore_hud_after_overlay()
	, CONNECT_ONE_SHOT)

func launch_interlude_minigame(kind_override: int = -1, on_done: Callable = Callable()) -> void:
	if game_finished or active_interlude_minigame != null or active_classroom_minigame != null:
		if on_done.is_valid():
			on_done.call()
		return
	var epoch := _transition_epoch
	var chosen_kind := kind_override
	if chosen_kind < 0:
		var pool: Array[int] = []
		for k in [0, 1, 2]:
			if not _played_interludes.has(k):
				pool.append(k)
		if pool.is_empty():
			_played_interludes.clear()
			pool = [0, 1, 2]
		chosen_kind = pool[randi() % pool.size()]
	if not _played_interludes.has(chosen_kind):
		_played_interludes.append(chosen_kind)
	if _saved_player_health <= 0 and active_level and active_level.player and is_instance_valid(active_level.player):
		_saved_player_health = maxi(1, active_level.player.health)
		if "held_item" in active_level.player:
			_saved_held_item = str(active_level.player.held_item)

	if hud:
		hud.can_pause = false
		_set_hud_gameplay_visible(false)
	var gs = _gs()
	if gs and gs.has_method("request_pause"):
		gs.request_pause(&"interlude_minigame")

	var im := INTERLUDE_MINIGAME_SCENE.instantiate() as InterludeMinigame
	active_interlude_minigame = im
	add_child(im)
	im.setup_interlude(chosen_kind as InterludeMinigame.Kind, _get_unlocked_ally_names(floori(current_level_index * 0.5)))
	_play_fade_in_curtain(0.20)

	var outcome_recorded := [false]
	var finished_once := [false]
	if im.has_signal("minigame_won"):
		im.minigame_won.connect(func(_reward: Dictionary):
			outcome_recorded[0] = true
			last_interlude_won = true
		, CONNECT_ONE_SHOT)
	if im.has_signal("minigame_lost"):
		im.minigame_lost.connect(func(_reward: Dictionary):
			outcome_recorded[0] = true
			last_interlude_won = false
		, CONNECT_ONE_SHOT)

	im.interlude_finished.connect(func(reward: Dictionary):
		if finished_once[0]:
			return
		finished_once[0] = true
		if active_interlude_minigame == im:
			active_interlude_minigame = null
		var rew_copy: Dictionary = reward.duplicate(true)
		if not outcome_recorded[0]:
			last_interlude_won = bool(rew_copy.get("won", true))
		_pending_interlude_reward = rew_copy
		var gs_rel = _gs()
		if gs_rel and gs_rel.has_method("release_pause"):
			gs_rel.release_pause(&"interlude_minigame")
		if epoch != _transition_epoch or not is_inside_tree():
			return
		if on_done.is_valid():
			_show_transition_curtain()
			on_done.call()
		else:
			_restore_hud_after_overlay()
			_play_fade_in_curtain(0.22)
	, CONNECT_ONE_SHOT)

	im.tree_exiting.connect(func():
		if not finished_once[0] and active_interlude_minigame == im:
			active_interlude_minigame = null
			var gs_safe = _gs()
			if gs_safe and gs_safe.has_method("release_pause"):
				gs_safe.release_pause(&"interlude_minigame")
			if is_inside_tree() and epoch == _transition_epoch and not game_finished:
				if on_done.is_valid():
					_show_transition_curtain()
					on_done.call()
				else:
					_restore_hud_after_overlay()
	, CONNECT_ONE_SHOT)

func _on_level_completed() -> void:
	if game_finished or _is_stage_transitioning:
		return
	_is_stage_transitioning = true
	var epoch := _transition_epoch

	var cur_data: Dictionary = levels[current_level_index]
	var is_cur_classroom: bool = cur_data.get("is_classroom", false)
	var cur_c_idx: int = int(cur_data.get("classroom_index", -1))

	if active_level and active_level.player and is_instance_valid(active_level.player):
		_saved_player_health = maxi(1, active_level.player.health)
		if "held_item" in active_level.player:
			_saved_held_item = str(active_level.player.held_item)

	if is_cur_classroom and cur_c_idx >= 0:
		_cleared_classrooms[cur_c_idx] = true

	if is_cur_classroom and _in_classroom_from_door:
		_in_classroom_from_door = false
		hud.show_level_complete("¡Salón Limpiado! Regresando al patio...")
		await get_tree().create_timer(1.1).timeout
		if is_inside_tree() and not game_finished and epoch == _transition_epoch:
			_returning_from_classroom = true
			_transition_to_level(_return_exterior_index)
		return

	var next_idx := current_level_index + 1
	if int(cur_data.get("boss_type", -1)) == 5:
		next_idx = levels.size()
	elif next_idx < levels.size() and levels[next_idx].get("is_classroom", false):
		var next_c_idx: int = int(levels[next_idx].get("classroom_index", -1))
		if _cleared_classrooms.get(next_c_idx, false):
			next_idx += 1

	var gs = _gs()
	if next_idx < levels.size():
		if gs and gs.has_method("unlock_stage"):
			gs.unlock_stage(floori(next_idx * 0.5))
		hud.show_level_complete(cur_data.get("title", ""))
		await get_tree().create_timer(1.2).timeout
		if is_inside_tree() and not game_finished and epoch == _transition_epoch:
			var proceed_next := func():
				if not is_inside_tree() or game_finished or epoch != _transition_epoch:
					return
				if _is_story_mode():
					if next_idx % 2 == 0:
						var act_id := floori(next_idx * 0.5) + 1
						_show_story_act(act_id, func():
							if is_inside_tree() and not game_finished and epoch == _transition_epoch:
								_transition_to_level(next_idx)
						)
					else:
						_transition_to_level(next_idx)
				else:
					_transition_to_level(next_idx)
			var is_test := _is_test_runtime()
			if next_idx % 2 == 0 and not is_test and InterludeMinigame.should_trigger():
				var st = _st()
				if st and st.has_method("transition_call"):
					st.transition_call(func():
						if is_inside_tree() and not game_finished and epoch == _transition_epoch:
							launch_interlude_minigame(-1, proceed_next)
					, 0.25, 0.25, false)
				else:
					launch_interlude_minigame(-1, proceed_next)
			else:
				proceed_next.call()
	else:
		game_finished = true
		_campaign_completed = true
		if gs:
			if gs.has_method("unlock_stage"):
				gs.unlock_stage(5)
			var d_idx: int = int(gs.get("initial_difficulty"))
			if gs.has_method("record_campaign_completion"):
				gs.record_campaign_completion(d_idx, elapsed_time, enemies_defeated)
			if gs.has_method("stop_music"):
				gs.stop_music(0.5)
		await get_tree().create_timer(0.7).timeout
		if is_inside_tree() and epoch == _transition_epoch:
			if _is_story_mode():
				_show_epilogue_and_victory()
			else:
				_show_final_loading_screen_then_ceremony()

func _transition_to_level(next_index: int) -> void:
	var epoch := _transition_epoch
	var st = _st()
	if st and st.has_method("transition_call"):
		st.transition_call(func():
			if is_inside_tree() and epoch == _transition_epoch:
				load_level(next_index)
		)
	else:
		if is_inside_tree() and epoch == _transition_epoch:
			load_level(next_index)

func _show_story_act(act_id: int, on_complete: Callable) -> void:
	_show_story_cutscene(StoryData.get_scenario_cutscene(act_id), on_complete)

func _show_epilogue_and_victory() -> void:
	_show_story_cutscene(StoryData.get_epilogue(), _show_final_loading_screen_then_ceremony)

func _show_final_loading_screen_then_ceremony() -> void:
	_ensure_nodes()
	_clear_transition_curtain()
	if hud:
		hud.can_pause = false
		_set_hud_gameplay_visible(false)
	if _final_loading_layer and is_instance_valid(_final_loading_layer):
		if _final_loading_layer.get_parent():
			_final_loading_layer.get_parent().remove_child(_final_loading_layer)
		_final_loading_layer.queue_free()
	_final_loading_layer = CanvasLayer.new()
	_final_loading_layer.name = "FinalLoadingLayer"
	_final_loading_layer.layer = 90
	add_child(_final_loading_layer)

	var ls := LOADING_SCREEN_SCENE.instantiate() as LoadingScreen
	ls.min_display_time = 2.0
	ls.custom_status_messages = [
		"La niebla se ha disipado por completo en CEMSaD 22...",
		"Reuniendo a los 7 alumnos rescatados y al Coordinador...",
		"Preparando el podio del Coordinador en la cancha de básquetbol...",
		"¡Escuela en paz y armonía! Iniciando Ceremonia de Agradecimiento..."
	]
	ls.on_complete_callback = _finish_final_loading_to_ceremony
	_final_loading_layer.add_child(ls)

func _finish_final_loading_to_ceremony() -> void:
	if _final_loading_layer and is_instance_valid(_final_loading_layer):
		if _final_loading_layer.get_parent():
			_final_loading_layer.get_parent().remove_child(_final_loading_layer)
		_final_loading_layer.queue_free()
	_final_loading_layer = null
	_show_final_ceremony()

func _show_final_ceremony() -> void:
	_ensure_nodes()
	_clear_transition_curtain()
	if hud:
		hud.can_pause = false
	active_level = null
	for child in level_container.get_children():
		level_container.remove_child(child)
		child.queue_free()

	_set_hud_gameplay_visible(false)

	active_ceremony = FINAL_CEREMONY_SCENE.instantiate()
	level_container.add_child(active_ceremony)
	if active_ceremony.has_method("setup_stats"):
		active_ceremony.setup_stats({
			"time": elapsed_time,
			"defeated": enemies_defeated,
		})
	if active_ceremony.has_signal("restart_requested"):
		active_ceremony.restart_requested.connect(_on_restart_game)
	if active_ceremony.has_signal("menu_requested"):
		active_ceremony.menu_requested.connect(_on_go_to_menu)

func _set_hud_gameplay_visible(visible_flag: bool) -> void:
	if hud == null or not is_instance_valid(hud):
		return
	var top_panel := hud.get_node_or_null("%TopPanel") as Control
	if top_panel:
		top_panel.visible = visible_flag
	var btn_pause := hud.get_node_or_null("%BtnPauseHud") as Control
	if btn_pause:
		btn_pause.visible = visible_flag
	var ctrl_label := hud.get_node_or_null("%ControlsLabel") as Control
	if ctrl_label:
		ctrl_label.visible = visible_flag
	if hud.has_method("set_gameplay_ui_visible"):
		hud.set_gameplay_ui_visible(visible_flag)
	if not visible_flag:
		hud.hide_boss_bar(true)
		if hud.mobile_controls and hud.mobile_controls.has_method("deactivate"):
			hud.mobile_controls.deactivate()
	elif not hud.is_paused and not game_finished and not _has_active_modal_overlay():
		if hud.mobile_controls and hud.mobile_controls.has_method("activate"):
			hud.mobile_controls.activate()

func _on_player_died() -> void:
	if game_finished:
		return
	game_finished = true
	var epoch := _transition_epoch
	if hud:
		hud.can_pause = false
		if hud.mobile_controls and hud.mobile_controls.has_method("deactivate"):
			hud.mobile_controls.deactivate()
	if active_level:
		active_level.stop_enemies()
	var gs = _gs()
	if gs and gs.has_method("stop_music"):
		gs.stop_music()

	var stage_frac := clampf(_max_reached_dist / maxf(1.0, _cached_total_dist), 0.0, 1.0)
	var progress_pct := ((float(current_level_index) + stage_frac) / float(maxi(1, levels.size()))) * 100.0
	await get_tree().create_timer(0.5).timeout
	if is_inside_tree() and epoch == _transition_epoch and game_finished:
		hud.show_game_over({
			"defeated": enemies_defeated,
			"progress": progress_pct,
		})

func _detach_and_free(node: Node) -> void:
	if node and is_instance_valid(node):
		if node.get_parent():
			node.get_parent().remove_child(node)
		node.queue_free()

func _cleanup_active_overlays() -> void:
	_clear_transition_curtain()
	_detach_and_free(active_cutscene)
	active_cutscene = null
	_detach_and_free(_final_loading_layer)
	_final_loading_layer = null
	_detach_and_free(active_undertale_battle)
	active_undertale_battle = null
	_detach_and_free(active_undertale_climax)
	active_undertale_climax = null
	_detach_and_free(active_classroom_minigame)
	active_classroom_minigame = null
	_detach_and_free(active_interlude_minigame)
	active_interlude_minigame = null

func _on_restart_game() -> void:
	_transition_epoch += 1
	var finished_campaign := (active_ceremony != null) or _campaign_completed
	game_finished = false
	_campaign_completed = false
	_is_stage_transitioning = false
	active_ceremony = null
	_saved_player_health = -1
	_cleanup_active_overlays()
	var gs = _gs()
	if gs and gs.has_method("clear_all_pauses"):
		gs.clear_all_pauses()
	elif is_inside_tree() and get_tree():
		get_tree().paused = false
	_set_hud_gameplay_visible(true)
	if finished_campaign:
		levels = LevelManager.get_all_campaign_stages()
		var sel_stage: int = int(gs.get("selected_start_stage")) if gs else 0
		var restart_stage := 0 if _is_story_mode() else clampi(sel_stage, 0, 5)
		current_level_index = clampi(restart_stage * 2, 0, maxi(0, levels.size() - 1))
		elapsed_time = 0.0
		enemies_defeated = 0
		_stage_start_enemies_defeated = 0
		_cleared_classrooms.clear()
		_saved_exterior_boss_defeated.clear()
		_saved_exterior_defeated_count.clear()
		_saved_held_item = ""
		_pending_interlude_reward = {}
		last_applied_interlude_reward = {}
		_played_interludes.clear()
		_in_classroom_from_door = false
		_returning_from_classroom = false
	else:
		_in_retry_reload = true
		enemies_defeated = _stage_start_enemies_defeated
	load_level(current_level_index)

func _on_go_to_menu() -> void:
	_transition_epoch += 1
	if hud:
		hud.can_pause = false
	_cleanup_active_overlays()
	var gs = _gs()
	if gs and gs.has_method("clear_all_pauses"):
		gs.clear_all_pauses()
	elif is_inside_tree() and get_tree():
		get_tree().paused = false
	var st = _st()
	if st and st.has_method("change_scene"):
		st.change_scene(MENU_SCENE)
	elif is_inside_tree() and get_tree():
		get_tree().change_scene_to_file(MENU_SCENE)

# --- Controles ---
func setup_inputs() -> void:
	_ensure_joy_motion("move_left", JOY_AXIS_LEFT_X, -1.0)
	_ensure_joy_motion("move_right", JOY_AXIS_LEFT_X, 1.0)
	_ensure_joy_motion("move_up", JOY_AXIS_LEFT_Y, -1.0)
	_ensure_joy_motion("move_down", JOY_AXIS_LEFT_Y, 1.0)

	_ensure_joy_motion("aim_left", JOY_AXIS_RIGHT_X, -1.0)
	_ensure_joy_motion("aim_right", JOY_AXIS_RIGHT_X, 1.0)
	_ensure_joy_motion("aim_up", JOY_AXIS_RIGHT_Y, -1.0)
	_ensure_joy_motion("aim_down", JOY_AXIS_RIGHT_Y, 1.0)

	_ensure_joy_button("attack", JOY_BUTTON_A)
	_ensure_joy_button("attack", JOY_BUTTON_RIGHT_SHOULDER)
	_ensure_joy_button("empathy_pulse", JOY_BUTTON_X)
	_ensure_joy_button("use_item", JOY_BUTTON_Y)

	_ensure_joy_button("pause", JOY_BUTTON_START)
	_ensure_joy_button("ui_cancel", JOY_BUTTON_B)
	_ensure_joy_button("ui_accept", JOY_BUTTON_A)

func _ensure_joy_motion(action: String, axis: JoyAxis, axis_value: float) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for ev in InputMap.action_get_events(action):
		if ev is InputEventJoypadMotion and ev.axis == axis and signf(ev.axis_value) == signf(axis_value):
			return
	var motion := InputEventJoypadMotion.new()
	motion.axis = axis
	motion.axis_value = axis_value
	InputMap.action_add_event(action, motion)

func _ensure_joy_button(action: String, button: JoyButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for ev in InputMap.action_get_events(action):
		if ev is InputEventJoypadButton and ev.button_index == button:
			return
	var btn := InputEventJoypadButton.new()
	btn.button_index = button
	InputMap.action_add_event(action, btn)
