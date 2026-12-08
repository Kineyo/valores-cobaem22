extends CanvasLayer
class_name InterludeMinigame

signal minigame_won(reward: Dictionary)
signal minigame_lost(reward: Dictionary)
signal interlude_finished(reward: Dictionary)

enum Kind { TERMO_RECESO, APUNTES_VIENTO, CHAT_GRUPO }
enum Phase { INTRO, DIALOG, ACT_CHOICE, WAVE, SUMMARY, DEFEAT }
enum BulletColor { WHITE, CYAN, ORANGE, GREEN }

static var trigger_probability: float = 0.50

const MAX_SOUL_HP: int = 20
const SOUL_VISUAL_SIZE: float = 16.0
const SOUL_HITBOX_RADIUS: float = 4.5
const SOUL_GRAZE_RADIUS: float = 14.0
const SOUL_SPEED_NORMAL: float = 196.0
const SOUL_SPEED_FOCUS: float = 106.0
const STATIONARY_SPEED_THRESHOLD: float = 22.0
const MOVING_SPEED_THRESHOLD: float = 18.0
const IFRAME_DURATION: float = 1.0
const TYPEWRITER_CPS: float = 48.0
const SYNTH_MIX_RATE: int = 22050

const HEART_ROWS: Array[String] = [
	".XX...XX.",
	"XXXX.XXXX",
	"XXXXXXXXX",
	"XXXXXXXXX",
	".XXXXXXX.",
	"..XXXXX..",
	"...XXX...",
	"....X....",
]

const KIND_INFO := {
	Kind.TERMO_RECESO: {
		"id": "interlude_termo",
		"title": "El Termo del Receso",
		"subtitle": "Esquiva vapor y salpicaduras calientes mientras atrapas gotas verdes de atole",
		"hint": "WASD/Flechas/Mando/Arrastre · Shift: Enfoque · Azul: Quieto · Naranja: Muévete",
		"reward_desc": "+1 Corazón extra (o Pulso listo) al superar las 3 oleadas",
	},
	Kind.APUNTES_VIENTO: {
		"id": "interlude_apuntes",
		"title": "Apuntes en el Viento de Enthavi",
		"subtitle": "Cruza corredores de viento y atrapa hojas sueltas del cuaderno dentro del cuadro",
		"hint": "WASD/Flechas/Mando/Arrastre · Shift: Enfoque · Azul: Quieto · Naranja: Muévete",
		"reward_desc": "Escudo de Respeto (4s) al superar el vendaval y salvar apuntes",
	},
	Kind.CHAT_GRUPO: {
		"id": "interlude_chat",
		"title": "El Chat del Grupo",
		"subtitle": "Responde con respeto en ACT y esquiva ráfagas de rumores y notificaciones",
		"hint": "ACT: Flechas+Espacio / 1-2-3 / Tocar · Esquive: WASD/Flechas/Mando/Arrastre",
		"reward_desc": "Apoyo del grupo (-1 en cuota) al calmar el chat con respeto",
	},
}

const CHAT_ROUNDS: Array[Dictionary] = [
	{
		"sender": "Grupo 3°B",
		"msg": "Subieron una foto de Mateo dormido en la banca para hacer memes.",
		"wave_title": "Notificaciones en Cadena",
		"options": [
			{"label": "Escribir en el grupo: Ya bórrenla, viene desde lejos y ni le pidieron permiso", "good": true, "react": "Diego: Con eso varios dejaron de reírse y pidieron borrarla. La tensión baja."},
			{"label": "Decir claro que no está bien subir fotos de alguien sin su permiso", "good": true, "react": "Valeria: Directo y sin rodeos. Así se frena a tiempo."},
			{"label": "Dejar el mensaje en visto para no meterte en problemas", "good": false, "react": "María: Si nadie dice nada, la siguen reenviando en otros grupos. Prepárate."},
		],
	},
	{
		"sender": "Aviso sin fuente",
		"msg": "Dicen que van a reprobar a medio salón en Mate esta semana.",
		"wave_title": "Cadena de Rumores",
		"options": [
			{"label": "Preguntar quién lo confirmó antes de alarmar a todo el grupo", "good": true, "react": "Fernanda: Buena esa, siempre hay que checar quién lo dijo. El chat se calma."},
			{"label": "Pasar la guía de apuntes para repasar juntos en el receso", "good": true, "react": "Sofía: Va, nos juntamos en las mesas para repasar con calma."},
			{"label": "Reenviar el mensaje a otro grupo por si acaso es verdad", "good": false, "react": "Diego: Pasar rumores sin confirmar solo pone nervioso a todo el salón."},
		],
	},
	{
		"sender": "Primer semestre",
		"msg": "Alguien sabe si hoy sí se puede jugar reta o nada más entran los de sexto?",
		"wave_title": "Cierre en Respeto",
		"options": [
			{"label": "Decirle que baje a la cancha porque hay lugar para todos", "good": true, "react": "Alejandro: Así se habla. Aquí jugamos parejo y sin excluir."},
			{"label": "Explicar que se arman retas por turnos y no por semestre", "good": true, "react": "Mateo: Yo también me meto si jugamos sin empujones."},
			{"label": "Responder que si quiere entrar aguante los empujones", "good": false, "react": "Alejandro: Si empezamos así, nadie de primero se anima a acercarse."},
		],
	},
]

const TERMO_WAVES: Array[Dictionary] = [
	{"name": "Vapor del Termo", "duration": 6.5, "box_size": Vector2(268.0, 166.0), "intro": "* El termo de atole silba con vapor caliente. Evita los chorros y atrapa gotas verdes."},
	{"name": "Gotas Calientes", "duration": 7.0, "box_size": Vector2(296.0, 158.0), "intro": "* Salpicaduras rápidas al servir. Mantente en movimiento ante el flujo naranja."},
	{"name": "Taza Compartida", "duration": 7.5, "box_size": Vector2(276.0, 170.0), "intro": "* Última ronda del receso. Alterna quietud en vapor azul y paso ágil en naranja."},
]

const APUNTES_WAVES: Array[Dictionary] = [
	{"name": "Corredor de Brisa", "duration": 6.5, "box_size": Vector2(316.0, 160.0), "intro": "* Una ráfaga cruza el patio del CEMSaD 22. Atrapa las hojas verdes sin chocar con el polvo."},
	{"name": "Ráfagas Cruzadas", "duration": 7.0, "box_size": Vector2(286.0, 168.0), "intro": "* El viento cambia de dirección. Sigue el flujo naranja y detente en la brisa azul."},
	{"name": "Remolino del Patio", "duration": 7.5, "box_size": Vector2(324.0, 164.0), "intro": "* Último remolino antes del timbre. Rescata los últimos apuntes con serenidad."},
]

static var _synth_cache: Dictionary = {}

static func should_trigger(rng_roll: float = -1.0) -> bool:
	var roll := rng_roll if rng_roll >= 0.0 else randf()
	return roll < clampf(trigger_probability, 0.0, 1.0)

static func get_kind_info(target_kind: Kind) -> Dictionary:
	return KIND_INFO.get(target_kind, KIND_INFO[Kind.TERMO_RECESO]).duplicate(true)

var kind: Kind = Kind.TERMO_RECESO
var unlocked_allies: Array[String] = []
var allow_standalone_exit: bool = false

var phase: Phase = Phase.INTRO
var hp: int = MAX_SOUL_HP
var max_hp: int = MAX_SOUL_HP

var _time: float = 0.0
var _phase_timer: float = 0.0
var _score: int = 0
var _grazes: int = 0
var _round_idx: int = 0
var _wave_elapsed: float = 0.0
var _wave_duration: float = 6.5
var _wave_title: String = ""
var _wave_calm_mult: float = 1.0
var _color_banner: String = ""
var _color_banner_timer: float = 0.0
var _emitted_finished: bool = false
var _won_result: bool = false

var _dialog_full: String = ""
var _dialog_speaker: String = ""
var _dialog_reveal: float = 0.0
var _dialog_blip_accum: int = 0
var _dialog_next_action: String = ""

var _current_box_rect: Rect2 = Rect2(140, 110, 520, 176)
var _target_box_rect: Rect2 = Rect2(140, 110, 520, 176)

var _player_pos: Vector2 = Vector2(400, 210)
var _soul_prev_pos: Vector2 = Vector2(400, 210)
var _soul_speed: float = 0.0
var _is_focusing: bool = false
var _invuln_timer: float = 0.0
var _damage_flash: float = 0.0
var _shake_trauma: float = 0.0
var _shake_offset: Vector2 = Vector2.ZERO

var _bullets: Array[Dictionary] = []
var _telegraphs: Array[Dictionary] = []
var _popups: Array[Dictionary] = []
var _spawn_accum_a: float = 0.0
var _spawn_accum_b: float = 0.0
var _spawn_accum_c: float = 0.0
var _spawn_step: int = 0

var _chat_selected: int = 0
var _chat_wave_pending: bool = false
var _joy_nav_cooldown: float = 0.0

var _drag_touch_id: int = -1
var _last_touch_pos: Vector2 = Vector2.ZERO
var _mouse_dragging: bool = false
var _last_mouse_pos: Vector2 = Vector2.ZERO
var _pointer_cooldown_ms: int = 0

var _bg_canvas: Control
var _arena_clip: Control
var _sfx_voice: AudioStreamPlayer
var _sfx_fx: AudioStreamPlayer
var _sfx_ui: AudioStreamPlayer

func setup_interlude(target_kind: Kind, allies: Array[String] = []) -> void:
	kind = target_kind
	unlocked_allies = allies.duplicate()
	hp = MAX_SOUL_HP
	max_hp = MAX_SOUL_HP
	_score = 0
	_grazes = 0
	_round_idx = 0
	_wave_elapsed = 0.0
	_wave_duration = 6.5
	_wave_title = ""
	_wave_calm_mult = 1.0
	_color_banner = ""
	_color_banner_timer = 0.0
	_emitted_finished = false
	_won_result = false
	_invuln_timer = 0.0
	_damage_flash = 0.0
	_shake_trauma = 0.0
	_shake_offset = Vector2.ZERO
	_is_focusing = false
	_soul_speed = 0.0
	_chat_selected = 0
	_chat_wave_pending = false
	_joy_nav_cooldown = 0.0
	_drag_touch_id = -1
	_mouse_dragging = false
	_bullets.clear()
	_telegraphs.clear()
	_popups.clear()
	_spawn_accum_a = 0.0
	_spawn_accum_b = 0.0
	_spawn_accum_c = 0.0
	_spawn_step = 0

	phase = Phase.INTRO
	_phase_timer = 0.0
	_sync_box_targets(true)
	_player_pos = _current_box_rect.get_center()
	_soul_prev_pos = _player_pos

	match kind:
		Kind.TERMO_RECESO:
			_start_typewriter("RECESO · TERMO", "* Hora del atole en el patio del CEMSaD 22. Esquiva el vapor y salpicaduras, y atrapa gotas verdes para sumar calor y HP.", "start_first")
		Kind.APUNTES_VIENTO:
			_start_typewriter("PATIO · ENTHAVI", "* Se levantó un vendaval en los pasillos. Cruza las ráfagas azules y naranjas para salvar las hojas verdes de apuntes.", "start_first")
		Kind.CHAT_GRUPO:
			_start_typewriter("CHAT DEL GRUPO", "* Llegan mensajes tensos al grupo escolar. Elige una respuesta en ACT y resiste las ráfagas de notificaciones.", "start_first")

	_sync_clip()
	_queue_redraw_all()

func force_finish_for_test(won_override: Variant = null) -> void:
	if won_override is bool:
		_won_result = bool(won_override)
	else:
		_won_result = (hp > 0)
	_emit_reward_and_close()

func get_soul_pos() -> Vector2:
	return _player_pos

func get_arena_rect() -> Rect2:
	return _current_box_rect

func get_soul_hitbox_radius() -> float:
	return SOUL_HITBOX_RADIUS

func get_soul_visual_size() -> float:
	return SOUL_VISUAL_SIZE

func is_invulnerable() -> bool:
	return _invuln_timer > 0.0

func get_shake_offset() -> Vector2:
	return _shake_offset

func get_visible_dialogue_text() -> String:
	return _dialog_full.substr(0, mini(_dialog_full.length(), int(_dialog_reveal)))

func is_dialogue_complete() -> bool:
	return int(_dialog_reveal) >= _dialog_full.length()

func get_active_bullets() -> Array[Dictionary]:
	return _bullets

func get_active_telegraphs() -> Array[Dictionary]:
	return _telegraphs

func can_bullet_hurt_soul(b_color: int, speed_px_s: float) -> bool:
	match b_color:
		BulletColor.GREEN:
			return false
		BulletColor.CYAN:
			return speed_px_s > STATIONARY_SPEED_THRESHOLD
		BulletColor.ORANGE:
			return speed_px_s < MOVING_SPEED_THRESHOLD
		_:
			return true

func apply_soul_damage(amount: int) -> bool:
	if _invuln_timer > 0.0 or hp <= 0 or _emitted_finished:
		return false
	var touch_relief := 1 if (MobileControls.is_touch_device() and amount > 2) else 0
	var dmg := maxi(1, amount - touch_relief)
	hp = maxi(0, hp - dmg)
	_invuln_timer = IFRAME_DURATION
	_damage_flash = 0.50
	_shake_trauma = 1.0
	_shake_offset = Vector2(6.0, -4.0)
	_add_popup(_player_pos + Vector2(0.0, -14.0), "-%d" % dmg, Color(1.0, 0.30, 0.30))
	_play_synth("hurt", 1.0)
	if hp <= 0:
		_enter_defeat()
	_queue_redraw_all()
	return true

func advance_dialogue() -> void:
	if _emitted_finished:
		return
	if phase == Phase.SUMMARY or phase == Phase.DEFEAT:
		if not is_dialogue_complete():
			_dialog_reveal = float(_dialog_full.length())
			_queue_redraw_all()
		else:
			_emit_reward_and_close()
		return
	if phase == Phase.INTRO or phase == Phase.DIALOG:
		if not is_dialogue_complete():
			_dialog_reveal = float(_dialog_full.length())
			_queue_redraw_all()
			return
		_execute_dialog_next()

func _trigger_termo_tap() -> void:
	if _emitted_finished:
		return
	if phase == Phase.SUMMARY or phase == Phase.DEFEAT:
		_emit_reward_and_close()
		return
	if phase == Phase.INTRO or phase == Phase.DIALOG:
		advance_dialogue()
		return
	if phase == Phase.WAVE:
		_score += 1
		_play_synth("collect", 1.2)
		_queue_redraw_all()

func _choose_chat_option(opt_idx: int) -> void:
	if _emitted_finished:
		return
	if phase == Phase.SUMMARY or phase == Phase.DEFEAT:
		_emit_reward_and_close()
		return
	if phase == Phase.INTRO:
		phase = Phase.ACT_CHOICE
		_sync_box_targets(false)
	if phase == Phase.DIALOG:
		advance_dialogue()
		return
	if phase != Phase.ACT_CHOICE:
		return
	var r_data: Dictionary = CHAT_ROUNDS[clampi(_round_idx, 0, CHAT_ROUNDS.size() - 1)]
	var opts: Array = r_data.get("options", [])
	if opt_idx < 0 or opt_idx >= opts.size():
		return
	var chosen: Dictionary = opts[opt_idx]
	var is_good := bool(chosen.get("good", false))
	if is_good:
		_score += 1
		_wave_calm_mult = 0.78
		_play_synth("collect", 1.15)
	else:
		_wave_calm_mult = 1.10
		_play_synth("warn", 0.90)
	var react := "* " + str(chosen.get("react", ""))
	if not unlocked_allies.is_empty():
		var ally_name: String = unlocked_allies[mini(_round_idx, unlocked_allies.size() - 1)]
		react += " [%s respalda]" % ally_name
	if is_good:
		react += "\n* Tu respuesta serena calma la siguiente oleada y atrae orbes verdes."
	else:
		react += "\n* La tensión sube en el chat. Mantén la calma al esquivar."
	_chat_wave_pending = true
	phase = Phase.DIALOG
	_sync_box_targets(false)
	_start_typewriter("REACCIÓN DEL GRUPO", react, "start_chat_wave")
	_queue_redraw_all()

func _ready() -> void:
	layer = 96
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_synth_cache()
	_build_audio()

	_bg_canvas = Control.new()
	_bg_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_bg_canvas.draw.connect(_on_bg_draw)
	add_child(_bg_canvas)

	_arena_clip = Control.new()
	_arena_clip.clip_contents = true
	_arena_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arena_clip.draw.connect(_on_arena_draw)
	_bg_canvas.add_child(_arena_clip)

	if get_viewport() and not get_viewport().size_changed.is_connected(_on_viewport_resized):
		get_viewport().size_changed.connect(_on_viewport_resized)
	setup_interlude(kind, unlocked_allies)

func _on_viewport_resized() -> void:
	_sync_box_targets(false)
	_sync_clip()
	_queue_redraw_all()

func _exit_tree() -> void:
	if is_inside_tree() and get_viewport() and get_viewport().size_changed.is_connected(_on_viewport_resized):
		get_viewport().size_changed.disconnect(_on_viewport_resized)
	for s in [_sfx_voice, _sfx_fx, _sfx_ui]:
		if s and is_instance_valid(s):
			s.stop()
			s.stream = null

func _get_game_settings() -> Node:
	if is_inside_tree() and get_tree() and get_tree().root:
		return get_tree().root.get_node_or_null("GameSettings")
	return null

func _is_female_hero() -> bool:
	var gs := _get_game_settings()
	if gs and "selected_character" in gs:
		return int(gs.get("selected_character")) == 1
	return false

func _build_audio() -> void:
	var bus_name := "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
	_sfx_voice = AudioStreamPlayer.new()
	_sfx_voice.bus = bus_name
	_sfx_voice.volume_db = -10.0
	_sfx_voice.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_sfx_voice)

	_sfx_fx = AudioStreamPlayer.new()
	_sfx_fx.bus = bus_name
	_sfx_fx.volume_db = -5.0
	_sfx_fx.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_sfx_fx)

	_sfx_ui = AudioStreamPlayer.new()
	_sfx_ui.bus = bus_name
	_sfx_ui.volume_db = -7.0
	_sfx_ui.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_sfx_ui)

static func _ensure_synth_cache() -> void:
	if not _synth_cache.is_empty():
		return
	_synth_cache["blip"] = _synth_tone(0.036, 520.0, 500.0, "square", 0.28, false)
	_synth_cache["cursor"] = _synth_tone(0.028, 720.0, 880.0, "triangle", 0.30, false)
	_synth_cache["select"] = _synth_arpeggio([587.3, 880.0], 0.042, "square", 0.28)
	_synth_cache["warn"] = _synth_tone(0.080, 940.0, 1180.0, "square", 0.24, false)
	_synth_cache["hurt"] = _synth_tone(0.165, 270.0, 88.0, "square", 0.45, true)
	_synth_cache["collect"] = _synth_arpeggio([659.3, 987.8, 1318.5], 0.042, "triangle", 0.36)
	_synth_cache["graze"] = _synth_tone(0.022, 1380.0, 1520.0, "sine", 0.20, false)
	_synth_cache["victory"] = _synth_arpeggio([523.3, 659.3, 784.0, 1046.5], 0.095, "square", 0.30)
	_synth_cache["defeat"] = _synth_arpeggio([392.0, 349.2, 293.7], 0.110, "triangle", 0.32)

static func _synth_tone(duration: float, freq_start: float, freq_end: float, wave: String, amp: float, add_noise: bool) -> AudioStreamWAV:
	var n := maxi(64, int(float(SYNTH_MIX_RATE) * duration))
	var pcm := PackedByteArray()
	pcm.resize(n * 2)
	var phase_acc := 0.0
	var lfsr: int = 123456789
	for i in range(n):
		var t := float(i) / float(n)
		var freq := lerpf(freq_start, freq_end, t)
		phase_acc += TAU * freq / float(SYNTH_MIX_RATE)
		var env := clampf(1.0 - t, 0.0, 1.0)
		if i < 24:
			env *= float(i) / 24.0
		var sample := 0.0
		match wave:
			"square":
				sample = 1.0 if sin(phase_acc) >= 0.0 else -1.0
			"triangle":
				var fcyc := fposmod(phase_acc / TAU, 1.0)
				sample = 4.0 * absf(fcyc - 0.5) - 1.0
			_:
				sample = sin(phase_acc)
		if add_noise:
			lfsr = int((lfsr * 1103515245 + 12345) & 0x7fffffff)
			var nz := (float(lfsr % 2000) / 1000.0) - 1.0
			sample = sample * 0.62 + nz * 0.38
		var s16 := clampi(int(sample * env * amp * 32767.0), -32767, 32767)
		pcm[i * 2] = s16 & 0xFF
		pcm[i * 2 + 1] = (s16 >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SYNTH_MIX_RATE
	wav.stereo = false
	wav.data = pcm
	return wav

static func _synth_arpeggio(freqs: Array, note_dur: float, wave: String, amp: float) -> AudioStreamWAV:
	var samples_per_note := maxi(64, int(float(SYNTH_MIX_RATE) * note_dur))
	var total := samples_per_note * freqs.size()
	var pcm := PackedByteArray()
	pcm.resize(total * 2)
	var phase_acc := 0.0
	var idx := 0
	for fi in range(freqs.size()):
		var freq := float(freqs[fi])
		for i in range(samples_per_note):
			var t := float(i) / float(samples_per_note)
			phase_acc += TAU * freq / float(SYNTH_MIX_RATE)
			var env := clampf(1.0 - t * 0.85, 0.0, 1.0)
			if i < 20:
				env *= float(i) / 20.0
			var sample := 0.0
			if wave == "square":
				sample = 1.0 if sin(phase_acc) >= 0.0 else -1.0
			else:
				var fcyc := fposmod(phase_acc / TAU, 1.0)
				sample = 4.0 * absf(fcyc - 0.5) - 1.0
			var s16 := clampi(int(sample * env * amp * 32767.0), -32767, 32767)
			pcm[idx * 2] = s16 & 0xFF
			pcm[idx * 2 + 1] = (s16 >> 8) & 0xFF
			idx += 1
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SYNTH_MIX_RATE
	wav.stereo = false
	wav.data = pcm
	return wav

func _play_synth(sfx_id: String, pitch: float = 1.0) -> void:
	var gs := _get_game_settings()
	if gs != null:
		if bool(gs.get("muted")):
			return
		if gs.has_method("is_silent_headless") and bool(gs.is_silent_headless()):
			return
	elif DisplayServer.get_name() == "headless":
		return
	_ensure_synth_cache()
	var stream := _synth_cache.get(sfx_id) as AudioStream
	if stream == null:
		return
	var player: AudioStreamPlayer = _sfx_fx
	if sfx_id == "blip":
		player = _sfx_voice
	elif sfx_id in ["cursor", "select", "graze"]:
		player = _sfx_ui
	if player != null and is_instance_valid(player):
		player.stream = stream
		player.pitch_scale = pitch
		player.play()

func _get_vp_size() -> Vector2:
	if is_inside_tree() and get_viewport():
		var sz := get_viewport().get_visible_rect().size
		if sz.x > 10.0 and sz.y > 10.0:
			return sz
	return Vector2(800.0, 450.0)

func _get_safe_rect() -> Rect2:
	var vp := _get_vp_size()
	if not is_inside_tree() or get_viewport() == null:
		return Rect2(Vector2(16, 10), vp - Vector2(32, 20))
	var ins := MobileControls.get_safe_insets_for_viewport(get_viewport(), 12.0)
	return Rect2(ins.position.x, ins.position.y, maxf(300.0, vp.x - ins.position.x - ins.size.x), maxf(240.0, vp.y - ins.position.y - ins.size.y))

func _get_arena_rect() -> Rect2:
	return _current_box_rect

func _sync_box_targets(snap: bool = false) -> void:
	var sr := _get_safe_rect()
	var cx := sr.get_center().x
	var top_anchor := sr.position.y + 88.0
	var max_h := maxf(148.0, sr.size.y - 178.0)
	var bsize := Vector2(minf(548.0, sr.size.x - 32.0), minf(192.0, max_h))
	if phase == Phase.WAVE:
		var target_sz := Vector2(280.0, 166.0)
		if kind == Kind.TERMO_RECESO:
			var tw: Dictionary = TERMO_WAVES[clampi(_round_idx, 0, TERMO_WAVES.size() - 1)]
			target_sz = tw["box_size"] as Vector2
		elif kind == Kind.APUNTES_VIENTO:
			var aw: Dictionary = APUNTES_WAVES[clampi(_round_idx, 0, APUNTES_WAVES.size() - 1)]
			target_sz = aw["box_size"] as Vector2
		else:
			target_sz = Vector2(284.0, 166.0)
		bsize = Vector2(minf(target_sz.x, sr.size.x - 36.0), minf(target_sz.y, max_h))
	elif phase == Phase.ACT_CHOICE:
		bsize = Vector2(minf(564.0, sr.size.x - 28.0), minf(226.0, sr.size.y - 166.0))
	var box_y := top_anchor + maxf(0.0, (max_h - bsize.y) * 0.45)
	_target_box_rect = Rect2(cx - bsize.x * 0.5, box_y, bsize.x, bsize.y)
	if snap:
		_current_box_rect = _target_box_rect
	_sync_clip()

func _sync_clip() -> void:
	if _arena_clip == null:
		return
	var inner := _current_box_rect.grow(-4.0)
	_arena_clip.position = inner.position
	_arena_clip.size = Vector2(maxf(8.0, inner.size.x), maxf(8.0, inner.size.y))

func _queue_redraw_all() -> void:
	if _bg_canvas:
		_bg_canvas.queue_redraw()
	if _arena_clip:
		_arena_clip.queue_redraw()

func _get_chat_option_rects() -> Array[Rect2]:
	var ar := _current_box_rect
	var rects: Array[Rect2] = []
	var y0 := ar.position.y + 72.0
	var row_h := clampf((ar.size.y - 80.0) / 3.0, 40.0, 48.0)
	for i in range(3):
		rects.append(Rect2(ar.position.x + 14.0, y0 + float(i) * row_h, ar.size.x - 28.0, row_h - 4.0))
	return rects

func _get_exit_rect() -> Rect2:
	var sr := _get_safe_rect()
	return Rect2(sr.end.x - 84.0, sr.position.y + 4.0, 78.0, 26.0)

func _start_typewriter(speaker: String, text: String, next_action: String) -> void:
	_dialog_speaker = speaker
	_dialog_full = text
	_dialog_reveal = 0.0
	_dialog_blip_accum = 0
	_dialog_next_action = next_action
	_phase_timer = 0.0

func _execute_dialog_next() -> void:
	_play_synth("select", 1.05)
	match _dialog_next_action:
		"start_first":
			if kind == Kind.CHAT_GRUPO:
				_begin_chat_act_round(0)
			else:
				_begin_wave(0)
		"start_chat_wave":
			_begin_wave(_round_idx)
		"next_wave":
			_begin_wave(_round_idx)
		"next_chat_act":
			_begin_chat_act_round(_round_idx)
		_:
			if phase == Phase.SUMMARY or phase == Phase.DEFEAT:
				_emit_reward_and_close()

func _begin_chat_act_round(r_idx: int) -> void:
	_round_idx = clampi(r_idx, 0, CHAT_ROUNDS.size() - 1)
	_chat_selected = 0
	_chat_wave_pending = false
	_joy_nav_cooldown = 0.0
	_bullets.clear()
	_telegraphs.clear()
	phase = Phase.ACT_CHOICE
	_phase_timer = 0.0
	_sync_box_targets(false)
	var r_data: Dictionary = CHAT_ROUNDS[_round_idx]
	_start_typewriter(str(r_data.get("sender", "Grupo")), "* «%s»" % str(r_data.get("msg", "")), "")
	_queue_redraw_all()

func _begin_wave(w_idx: int) -> void:
	_round_idx = w_idx
	phase = Phase.WAVE
	_phase_timer = 0.0
	_wave_elapsed = 0.0
	_spawn_accum_a = 0.0
	_spawn_accum_b = 0.0
	_spawn_accum_c = 0.0
	_spawn_step = 0
	_bullets.clear()
	_telegraphs.clear()
	_drag_touch_id = -1
	_mouse_dragging = false
	_sync_box_targets(true)
	_player_pos = _current_box_rect.get_center()
	_soul_prev_pos = _player_pos
	_soul_speed = 0.0

	if kind == Kind.TERMO_RECESO:
		var tw: Dictionary = TERMO_WAVES[clampi(w_idx, 0, TERMO_WAVES.size() - 1)]
		_wave_title = str(tw["name"])
		_wave_duration = float(tw["duration"])
		_wave_calm_mult = 1.0
		_spawn_green_collectible(_current_box_rect, false)
	elif kind == Kind.APUNTES_VIENTO:
		var aw: Dictionary = APUNTES_WAVES[clampi(w_idx, 0, APUNTES_WAVES.size() - 1)]
		_wave_title = str(aw["name"])
		_wave_duration = float(aw["duration"])
		_wave_calm_mult = 1.0
		_spawn_green_collectible(_current_box_rect, false)
		_spawn_green_collectible(_current_box_rect, true)
	else:
		var cw: Dictionary = CHAT_ROUNDS[clampi(w_idx, 0, CHAT_ROUNDS.size() - 1)]
		_wave_title = str(cw.get("wave_title", "Notificaciones"))
		_wave_duration = 5.5
		if _wave_calm_mult < 0.9:
			_spawn_green_collectible(_current_box_rect, false)
	_queue_redraw_all()

func _on_wave_finished() -> void:
	_bullets.clear()
	_telegraphs.clear()
	_drag_touch_id = -1
	_mouse_dragging = false
	_color_banner = ""
	_color_banner_timer = 0.0
	_round_idx += 1

	var total_waves := 3
	if _round_idx >= total_waves:
		_enter_summary()
		return

	if kind == Kind.CHAT_GRUPO:
		_begin_chat_act_round(_round_idx)
	elif kind == Kind.TERMO_RECESO:
		var tw: Dictionary = TERMO_WAVES[_round_idx]
		phase = Phase.DIALOG
		_sync_box_targets(false)
		_start_typewriter("OLEADA %d / 3 · %s" % [_round_idx + 1, str(tw["name"])], str(tw["intro"]), "next_wave")
	else:
		var aw: Dictionary = APUNTES_WAVES[_round_idx]
		phase = Phase.DIALOG
		_sync_box_targets(false)
		_start_typewriter("OLEADA %d / 3 · %s" % [_round_idx + 1, str(aw["name"])], str(aw["intro"]), "next_wave")
	_queue_redraw_all()

func _enter_summary() -> void:
	_won_result = true
	phase = Phase.SUMMARY
	_phase_timer = 0.0
	_bullets.clear()
	_telegraphs.clear()
	_sync_box_targets(false)
	var rew := _build_reward_dict()
	var msg := "* Receso superado con templanza. Puntos: %d / %d · Rozaduras: %d · HP: %d / %d.\n* Bono obtenido: %s." % [
		int(rew["score"]), int(rew["max_score"]), _grazes, hp, max_hp, str(rew["label"])
	]
	_start_typewriter("RECESO COMPLETADO", msg, "finish")
	_play_synth("victory", 1.0)
	_queue_redraw_all()

func _enter_defeat() -> void:
	if phase == Phase.DEFEAT or _emitted_finished:
		return
	_won_result = false
	phase = Phase.DEFEAT
	_phase_timer = 0.0
	_bullets.clear()
	_telegraphs.clear()
	_drag_touch_id = -1
	_mouse_dragging = false
	_sync_box_targets(false)
	var msg := "* Respiras hondo y tomas un descanso en la banca. En el CEMSaD 22 siempre seguimos adelante juntos.\n* Recuperas tu Pulso listo para el siguiente escenario."
	_start_typewriter("PAUSA DEL RECESO", msg, "finish")
	_play_synth("defeat", 1.0)
	_queue_redraw_all()

func _build_reward_dict() -> Dictionary:
	var info := get_kind_info(kind)
	var interlude_id := str(info.get("id", "interlude"))
	var max_sc := 6
	var r_kind := "pulse_ready"
	var r_label := "Respiro del receso (Pulso listo)"

	match kind:
		Kind.TERMO_RECESO:
			max_sc = 6
			if _won_result:
				r_kind = "heart"
				r_label = "+1 Corazón extra (o Pulso listo)"
		Kind.APUNTES_VIENTO:
			max_sc = 6
			if _won_result:
				r_kind = "shield"
				r_label = "Escudo de Respeto (4s)"
		Kind.CHAT_GRUPO:
			max_sc = 3
			if _won_result and _score >= 2:
				r_kind = "quota_bonus"
				r_label = "Apoyo del grupo (-1 en cuota)"
			elif _won_result:
				r_kind = "pulse_ready"
				r_label = "Buen ánimo en el grupo (Pulso listo)"

	return {
		"won": _won_result,
		"interlude_id": interlude_id,
		"kind": r_kind,
		"label": r_label,
		"score": _score,
		"max_score": max_sc,
		"hp_left": hp,
		"max_hp": max_hp,
		"grazes": _grazes,
	}

func _emit_reward_and_close() -> void:
	if _emitted_finished:
		return
	_emitted_finished = true
	var rew := _build_reward_dict()
	if _won_result:
		minigame_won.emit(rew)
	else:
		minigame_lost.emit(rew)
	interlude_finished.emit(rew)
	queue_free()

func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	_time += dt
	_phase_timer += dt

	if _invuln_timer > 0.0:
		_invuln_timer = maxf(0.0, _invuln_timer - dt)
	if _joy_nav_cooldown > 0.0:
		_joy_nav_cooldown = maxf(0.0, _joy_nav_cooldown - dt)
	if _damage_flash > 0.0:
		_damage_flash = maxf(0.0, _damage_flash - dt * 2.2)
	if _color_banner_timer > 0.0:
		_color_banner_timer = maxf(0.0, _color_banner_timer - dt)
		if _color_banner_timer <= 0.0:
			_color_banner = ""

	if _shake_trauma > 0.0:
		_shake_trauma = maxf(0.0, _shake_trauma - dt * 3.2)
		var mag := _shake_trauma * _shake_trauma * 8.0
		_shake_offset = Vector2(sin(_time * 68.0) * mag, cos(_time * 57.0) * mag * 0.75)
	else:
		_shake_offset = Vector2.ZERO
	if _bg_canvas != null:
		_bg_canvas.position = _shake_offset

	_sync_box_targets(false)
	var box_moving := not _current_box_rect.is_equal_approx(_target_box_rect)
	if box_moving:
		var lerp_t := clampf(dt * 14.0, 0.0, 1.0)
		_current_box_rect.position = _current_box_rect.position.lerp(_target_box_rect.position, lerp_t)
		_current_box_rect.size = _current_box_rect.size.lerp(_target_box_rect.size, lerp_t)
		_sync_clip()

	_update_popups(dt)

	if phase in [Phase.INTRO, Phase.DIALOG, Phase.ACT_CHOICE, Phase.SUMMARY, Phase.DEFEAT]:
		if not is_dialogue_complete():
			var prev_c := int(_dialog_reveal)
			_dialog_reveal = minf(float(_dialog_full.length()), _dialog_reveal + TYPEWRITER_CPS * dt)
			var cur_c := int(_dialog_reveal)
			if cur_c > prev_c and cur_c <= _dialog_full.length():
				var ch := _dialog_full[cur_c - 1]
				if ch != " " and ch != "\n":
					_dialog_blip_accum += 1
					if _dialog_blip_accum % 2 == 1:
						var base_pitch := 1.04 if kind == Kind.TERMO_RECESO else (1.16 if kind == Kind.APUNTES_VIENTO else 0.94)
						_play_synth("blip", base_pitch + randf_range(-0.05, 0.05))
		if phase == Phase.SUMMARY and _phase_timer >= 3.2:
			_emit_reward_and_close()
			return
		if phase == Phase.DEFEAT and _phase_timer >= 3.8:
			_emit_reward_and_close()
			return
		_queue_redraw_all()
		return

	if phase == Phase.WAVE:
		_update_wave(dt)
		_queue_redraw_all()

func _read_dir_input() -> Vector2:
	var inp := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var joy_axis := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if joy_axis.length() >= 0.22 and joy_axis.length_squared() > inp.length_squared():
		inp = joy_axis
	if inp.length_squared() > 0.01:
		return inp.normalized() if inp.length_squared() > 1.0 else inp
	var dx := 0.0
	var dy := 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) or Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_LEFT):
		dx -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) or Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_RIGHT):
		dx += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_UP):
		dy -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_DOWN):
		dy += 1.0
	var v := Vector2(dx, dy)
	return v.normalized() if v.length_squared() > 1.0 else v

func _clamp_soul_to_box() -> void:
	var pad := 11.0
	var b := _current_box_rect
	_player_pos.x = clampf(_player_pos.x, b.position.x + pad, b.end.x - pad)
	_player_pos.y = clampf(_player_pos.y, b.position.y + pad, b.end.y - pad)

func _update_wave(dt: float) -> void:
	_wave_elapsed += dt
	_is_focusing = Input.is_action_pressed("focus") or Input.is_key_pressed(KEY_SHIFT) or Input.is_joy_button_pressed(0, JOY_BUTTON_LEFT_SHOULDER) or Input.is_joy_button_pressed(0, JOY_BUTTON_B)
	var inp := _read_dir_input()
	var spd := SOUL_SPEED_FOCUS if _is_focusing else SOUL_SPEED_NORMAL
	_player_pos += inp * spd * dt
	_clamp_soul_to_box()
	_soul_speed = (_player_pos - _soul_prev_pos).length() / maxf(0.001, dt)
	_soul_prev_pos = _player_pos

	_spawn_wave_patterns(dt)
	_update_telegraphs(dt)
	_update_bullets(dt)

	if hp <= 0:
		return
	if _wave_elapsed >= _wave_duration:
		_on_wave_finished()

func _set_color_banner(b_color: int) -> void:
	if b_color == BulletColor.CYAN:
		_color_banner = "AZUL: Quédate quieto"
		_color_banner_timer = 1.6
	elif b_color == BulletColor.ORANGE:
		_color_banner = "NARANJA: Sigue moviéndote"
		_color_banner_timer = 1.6

func _spawn_wave_patterns(dt: float) -> void:
	var touch_comfort := 0.88 if MobileControls.is_touch_device() else 1.0
	var sp := _wave_calm_mult * touch_comfort
	var b := _current_box_rect
	var c := b.get_center()

	_spawn_accum_a += dt
	_spawn_accum_b += dt
	_spawn_accum_c += dt

	match kind:
		Kind.TERMO_RECESO:
			match _round_idx:
				0:
					if _spawn_accum_a >= 1.05:
						_spawn_accum_a = 0.0
						_spawn_step += 1
						var col_x := lerpf(b.position.x + 28.0, b.end.x - 28.0, fmod(float(_spawn_step) * 0.37 + 0.12, 1.0))
						_add_lane_telegraph(Rect2(col_x - 16.0, b.position.y + 4.0, 32.0, b.size.y - 8.0), 0.72, BulletColor.WHITE, "steam_col", {"x": col_x, "speed": 152.0 * sp})
					if _spawn_accum_b >= 2.25:
						_spawn_accum_b = 0.0
						var b_col: int = BulletColor.CYAN if (_spawn_step % 2 == 0) else BulletColor.ORANGE
						_set_color_banner(b_col)
						_add_lane_telegraph(Rect2(b.position.x + 4.0, b.position.y + 4.0, 26.0, b.size.y - 8.0), 0.78, b_col, "sweep_h", {"from_left": true, "speed": 168.0 * sp})
					if _spawn_accum_c >= 1.90:
						_spawn_accum_c = 0.0
						_spawn_green_collectible(b, false)
				1:
					if _spawn_accum_a >= 0.92:
						_spawn_accum_a = 0.0
						_spawn_step += 1
						var from_left := (_spawn_step % 2 == 0)
						var orig := Vector2(b.position.x + 8.0 if from_left else b.end.x - 8.0, lerpf(b.position.y + 24.0, b.end.y - 24.0, fmod(float(_spawn_step) * 0.29, 1.0)))
						_add_aim_telegraph(orig, _player_pos, 0.70, BulletColor.WHITE, 162.0 * sp, 2)
					if _spawn_accum_b >= 2.05:
						_spawn_accum_b = 0.0
						var is_orange := (_spawn_step % 3 != 0)
						var b_col: int = BulletColor.ORANGE if is_orange else BulletColor.CYAN
						_set_color_banner(b_col)
						var from_l := (_spawn_step % 2 == 0)
						var rx := (b.position.x + 4.0) if from_l else (b.end.x - 30.0)
						_add_lane_telegraph(Rect2(rx, b.position.y + 4.0, 26.0, b.size.y - 8.0), 0.76, b_col, "sweep_h", {"from_left": from_l, "speed": 176.0 * sp})
					if _spawn_accum_c >= 1.85:
						_spawn_accum_c = 0.0
						_spawn_green_collectible(b, _spawn_step % 3 == 0)
				_:
					if _spawn_accum_a >= 0.95:
						_spawn_accum_a = 0.0
						_spawn_step += 1
						var orig_top := Vector2(c.x + sin(float(_spawn_step) * 1.1) * (b.size.x * 0.34), b.position.y + 8.0)
						_add_aim_telegraph(orig_top, _player_pos, 0.68, BulletColor.WHITE, 155.0 * sp, 3)
					if _spawn_accum_b >= 1.75:
						_spawn_accum_b = 0.0
						var is_cyan := (_spawn_step % 2 == 0)
						var b_col: int = BulletColor.CYAN if is_cyan else BulletColor.ORANGE
						_set_color_banner(b_col)
						var horiz := (_spawn_step % 4 < 2)
						if horiz:
							_add_lane_telegraph(Rect2(b.position.x + 4.0, b.position.y + 4.0, 26.0, b.size.y - 8.0), 0.76, b_col, "sweep_h", {"from_left": true, "speed": 178.0 * sp})
						else:
							_add_lane_telegraph(Rect2(b.position.x + 4.0, b.position.y + 4.0, b.size.x - 8.0, 24.0), 0.76, b_col, "sweep_v", {"from_top": true, "speed": 146.0 * sp})
					if _spawn_accum_c >= 1.80:
						_spawn_accum_c = 0.0
						_spawn_green_collectible(b, _spawn_step % 2 == 0)

		Kind.APUNTES_VIENTO:
			match _round_idx:
				0:
					if _spawn_accum_a >= 1.05:
						_spawn_accum_a = 0.0
						_spawn_step += 1
						var lane_y := lerpf(b.position.y + 24.0, b.end.y - 24.0, fmod(float(_spawn_step) * 0.41 + 0.08, 1.0))
						var from_l := (_spawn_step % 2 == 0)
						_add_lane_telegraph(Rect2(b.position.x + 4.0, lane_y - 14.0, b.size.x - 8.0, 28.0), 0.70, BulletColor.WHITE, "wind_lane", {"y": lane_y, "from_left": from_l, "speed": 182.0 * sp})
					if _spawn_accum_b >= 2.25:
						_spawn_accum_b = 0.0
						var b_col: int = BulletColor.CYAN if (_spawn_step % 2 == 0) else BulletColor.ORANGE
						_set_color_banner(b_col)
						_add_lane_telegraph(Rect2(b.end.x - 30.0, b.position.y + 4.0, 26.0, b.size.y - 8.0), 0.76, b_col, "sweep_h", {"from_left": false, "speed": 182.0 * sp})
					if _spawn_accum_c >= 1.55:
						_spawn_accum_c = 0.0
						_spawn_green_collectible(b, _spawn_step % 3 == 0)
				1:
					if _spawn_accum_a >= 0.96:
						_spawn_accum_a = 0.0
						_spawn_step += 1
						var corner := Vector2(b.position.x + 10.0, b.position.y + 10.0) if (_spawn_step % 2 == 0) else Vector2(b.end.x - 10.0, b.position.y + 10.0)
						_add_aim_telegraph(corner, _player_pos, 0.68, BulletColor.WHITE, 165.0 * sp, 2)
					if _spawn_accum_b >= 1.85:
						_spawn_accum_b = 0.0
						var b_col: int = BulletColor.ORANGE if (_spawn_step % 2 == 1) else BulletColor.CYAN
						_set_color_banner(b_col)
						var from_l := (_spawn_step % 2 == 0)
						var rx := (b.position.x + 4.0) if from_l else (b.end.x - 30.0)
						_add_lane_telegraph(Rect2(rx, b.position.y + 4.0, 26.0, b.size.y - 8.0), 0.74, b_col, "sweep_h", {"from_left": from_l, "speed": 186.0 * sp})
					if _spawn_accum_c >= 1.60:
						_spawn_accum_c = 0.0
						_spawn_green_collectible(b, _spawn_step % 2 == 0)
				_:
					if _spawn_accum_a >= 1.10:
						_spawn_accum_a = 0.0
						_spawn_step += 1
						_add_lane_telegraph(Rect2(c.x - 24.0, c.y - 24.0, 48.0, 48.0), 0.72, BulletColor.WHITE, "vortex_burst", {"center": c, "speed": 144.0 * sp, "offset": float(_spawn_step) * 0.45})
					if _spawn_accum_b >= 1.85:
						_spawn_accum_b = 0.0
						var b_col: int = BulletColor.CYAN if (_spawn_step % 2 == 0) else BulletColor.ORANGE
						_set_color_banner(b_col)
						_add_lane_telegraph(Rect2(b.position.x + 4.0, b.position.y + 4.0, b.size.x - 8.0, 24.0), 0.76, b_col, "sweep_v", {"from_top": true, "speed": 152.0 * sp})
					if _spawn_accum_c >= 1.50:
						_spawn_accum_c = 0.0
						_spawn_green_collectible(b, true)

		Kind.CHAT_GRUPO:
			var interval_a := 0.94 / maxf(0.75, _wave_calm_mult)
			if _spawn_accum_a >= interval_a:
				_spawn_accum_a = 0.0
				_spawn_step += 1
				var from_l := (_spawn_step % 2 == 0)
				var orig := Vector2(b.position.x + 10.0 if from_l else b.end.x - 10.0, lerpf(b.position.y + 22.0, b.end.y - 22.0, fmod(float(_spawn_step) * 0.37, 1.0)))
				_add_aim_telegraph(orig, _player_pos, 0.68, BulletColor.WHITE, 158.0 * sp, 1 if _round_idx == 0 else 2)
			if _spawn_accum_b >= 1.80:
				_spawn_accum_b = 0.0
				var b_col: int = BulletColor.CYAN
				if _round_idx == 1:
					b_col = BulletColor.ORANGE if (_spawn_step % 3 != 0) else BulletColor.CYAN
				elif _round_idx >= 2:
					b_col = BulletColor.CYAN if (_spawn_step % 2 == 0) else BulletColor.ORANGE
				else:
					b_col = BulletColor.CYAN if (_spawn_step % 2 == 0) else BulletColor.ORANGE
				_set_color_banner(b_col)
				var from_l := (_spawn_step % 2 == 0)
				var rx := (b.position.x + 4.0) if from_l else (b.end.x - 30.0)
				_add_lane_telegraph(Rect2(rx, b.position.y + 4.0, 26.0, b.size.y - 8.0), 0.74, b_col, "sweep_h", {"from_left": from_l, "speed": 176.0 * sp})
			var green_interval := 1.45 if _wave_calm_mult < 0.9 else 2.25
			if _spawn_accum_c >= green_interval:
				_spawn_accum_c = 0.0
				_spawn_green_collectible(b, false)

func _add_lane_telegraph(rect: Rect2, warn_time: float, b_color: int, action: String, payload: Dictionary) -> void:
	_telegraphs.append({
		"type": "lane",
		"rect": rect,
		"warn_left": warn_time,
		"warn_max": warn_time,
		"color": b_color,
		"action": action,
		"payload": payload,
	})
	_play_synth("warn", 1.15 if b_color == BulletColor.CYAN else (0.95 if b_color == BulletColor.ORANGE else 1.05))

func _add_aim_telegraph(origin: Vector2, target: Vector2, warn_time: float, b_color: int, speed: float, count: int) -> void:
	var dir := (target - origin).normalized()
	if dir.length_squared() < 0.01:
		dir = Vector2.DOWN
	_telegraphs.append({
		"type": "aim_line",
		"origin": origin,
		"dir": dir,
		"warn_left": warn_time,
		"warn_max": warn_time,
		"color": b_color,
		"speed": speed,
		"count": count,
	})
	_play_synth("warn", 1.08)

func _spawn_green_collectible(b: Rect2, golden: bool = false) -> void:
	var pos := Vector2(randf_range(b.position.x + 26.0, b.end.x - 26.0), b.position.y + 12.0)
	var vel := Vector2(randf_range(-20.0, 20.0), randf_range(38.0, 56.0))
	var shape := "page" if kind == Kind.APUNTES_VIENTO else ("drop" if kind == Kind.TERMO_RECESO else "heart_orb")
	_bullets.append({
		"pos": pos,
		"vel": vel,
		"radius": 9.5,
		"size": Vector2(18.0, 20.0),
		"color": BulletColor.GREEN,
		"shape": shape,
		"golden": golden,
		"sway": randf_range(0.0, TAU),
		"life": 5.2,
		"grazed": false,
	})

func _add_circle_bullet(pos: Vector2, vel: Vector2, radius: float, b_color: int, shape: String = "orb") -> void:
	_bullets.append({
		"pos": pos,
		"vel": vel,
		"radius": radius,
		"size": Vector2(radius * 2.0, radius * 2.0),
		"color": b_color,
		"shape": shape,
		"golden": false,
		"sway": 0.0,
		"life": 4.8,
		"grazed": false,
	})

func _add_bar_bullet(pos: Vector2, vel: Vector2, sz: Vector2, b_color: int) -> void:
	_bullets.append({
		"pos": pos,
		"vel": vel,
		"radius": 0.0,
		"size": sz,
		"color": b_color,
		"shape": "bar",
		"golden": false,
		"sway": 0.0,
		"life": 4.5,
		"grazed": false,
	})

func _update_telegraphs(dt: float) -> void:
	var b := _current_box_rect
	for i in range(_telegraphs.size() - 1, -1, -1):
		var tg: Dictionary = _telegraphs[i]
		tg["warn_left"] = float(tg["warn_left"]) - dt
		if float(tg["warn_left"]) > 0.0:
			continue
		var tg_type := str(tg["type"])
		var b_col := int(tg["color"])
		if tg_type == "aim_line":
			var origin := tg["origin"] as Vector2
			var dir := tg["dir"] as Vector2
			var spd := float(tg["speed"])
			var cnt := int(tg["count"])
			var shape := "drop" if kind == Kind.TERMO_RECESO else ("ping" if kind == Kind.CHAT_GRUPO else "orb")
			if cnt <= 1:
				_add_circle_bullet(origin, dir * spd, 6.0, b_col, shape)
			else:
				for k in range(cnt):
					var spread := (float(k) - float(cnt - 1) * 0.5) * 0.22
					_add_circle_bullet(origin, dir.rotated(spread) * spd, 5.5, b_col, shape)
		else:
			var action := str(tg["action"])
			var pl: Dictionary = tg["payload"]
			match action:
				"steam_col":
					var cx := float(pl["x"])
					var spd := float(pl["speed"])
					for k in range(3):
						_add_circle_bullet(Vector2(cx + (float(k - 1) * 8.0), b.end.y + float(k) * 18.0), Vector2(0.0, -spd), 6.5, b_col, "ring")
				"sweep_h":
					var from_l := bool(pl["from_left"])
					var spd := float(pl["speed"])
					var sx := (b.position.x - 10.0) if from_l else (b.end.x + 10.0)
					var vx := spd if from_l else -spd
					_add_bar_bullet(Vector2(sx, b.get_center().y), Vector2(vx, 0.0), Vector2(16.0, b.size.y - 6.0), b_col)
				"sweep_v":
					var from_t := bool(pl["from_top"])
					var spd := float(pl["speed"])
					var sy := (b.position.y - 10.0) if from_t else (b.end.y + 10.0)
					var vy := spd if from_t else -spd
					_add_bar_bullet(Vector2(b.get_center().x, sy), Vector2(0.0, vy), Vector2(b.size.x - 6.0, 16.0), b_col)
				"wind_lane":
					var ly := float(pl["y"])
					var from_l := bool(pl["from_left"])
					var spd := float(pl["speed"])
					var sx := (b.position.x - 10.0) if from_l else (b.end.x + 10.0)
					var vx := spd if from_l else -spd
					for k in range(3):
						_add_circle_bullet(Vector2(sx - signf(vx) * float(k) * 26.0, ly + float(k % 2 - 0.5) * 8.0), Vector2(vx, 0.0), 6.0, b_col, "diamond")
				"vortex_burst":
					var ctr := pl["center"] as Vector2
					var spd := float(pl["speed"])
					var off_a := float(pl["offset"])
					for arm in range(6):
						var ang := off_a + float(arm) * (TAU / 6.0)
						_add_circle_bullet(ctr, Vector2(cos(ang), sin(ang)) * spd, 5.5, b_col, "diamond")
		_telegraphs.remove_at(i)

func _update_bullets(dt: float) -> void:
	var b := _current_box_rect
	var bounds := b.grow(48.0)

	for i in range(_bullets.size() - 1, -1, -1):
		var bl: Dictionary = _bullets[i]
		var pos := bl["pos"] as Vector2
		var vel := bl["vel"] as Vector2
		var b_col := int(bl["color"])
		if b_col == BulletColor.GREEN:
			var sway := float(bl["sway"]) + dt * 3.2
			bl["sway"] = sway
			pos += Vector2(vel.x + sin(sway) * 26.0, vel.y) * dt
		else:
			pos += vel * dt
		bl["pos"] = pos
		bl["life"] = float(bl["life"]) - dt
		if float(bl["life"]) <= 0.0 or not bounds.has_point(pos):
			_bullets.remove_at(i)
			continue

		var shape := str(bl["shape"])
		var dist_sq := 999999.0
		var hit := false
		if shape == "bar":
			var half := (bl["size"] as Vector2) * 0.5
			var closest := Vector2(clampf(_player_pos.x, pos.x - half.x, pos.x + half.x), clampf(_player_pos.y, pos.y - half.y, pos.y + half.y))
			dist_sq = _player_pos.distance_squared_to(closest)
			hit = dist_sq <= SOUL_HITBOX_RADIUS * SOUL_HITBOX_RADIUS
		else:
			var r_hit := SOUL_HITBOX_RADIUS + float(bl["radius"])
			dist_sq = _player_pos.distance_squared_to(pos)
			hit = dist_sq <= r_hit * r_hit

		if b_col == BulletColor.GREEN:
			var collect_r := 13.0 + float(bl["radius"])
			if _player_pos.distance_squared_to(pos) <= collect_r * collect_r:
				var is_gold := bool(bl.get("golden", false))
				var pts := 2 if is_gold else 1
				_score += pts
				var healed := mini(max_hp - hp, 2)
				hp += healed
				var pop_txt := "+%d · +%d HP" % [pts, healed] if healed > 0 else "+%d" % pts
				_add_popup(pos + Vector2(0.0, -8.0), pop_txt, Color(0.32, 0.98, 0.56))
				_play_synth("collect", 1.32 if is_gold else 1.15)
				_bullets.remove_at(i)
			continue

		if hit:
			if can_bullet_hurt_soul(b_col, _soul_speed):
				if apply_soul_damage(4) and shape != "bar":
					_bullets.remove_at(i)
			elif not bool(bl["grazed"]):
				bl["grazed"] = true
				_grazes += 1
				_play_synth("graze", 1.1)
		elif not bool(bl["grazed"]):
			var graze_thresh := SOUL_GRAZE_RADIUS + (float(bl["radius"]) if shape != "bar" else 0.0)
			if dist_sq <= graze_thresh * graze_thresh:
				bl["grazed"] = true
				_grazes += 1
				_add_popup(_player_pos + Vector2(10.0, -10.0), "ROCE", Color(0.85, 0.92, 1.0))
				_play_synth("graze", 1.2)

func _add_popup(pos: Vector2, txt: String, col: Color) -> void:
	_popups.append({"pos": pos, "text": txt, "color": col, "life": 0.65, "max_life": 0.65})

func _update_popups(dt: float) -> void:
	for i in range(_popups.size() - 1, -1, -1):
		var p: Dictionary = _popups[i]
		p["pos"] = (p["pos"] as Vector2) + Vector2(0.0, -24.0) * dt
		p["life"] = float(p["life"]) - dt
		if float(p["life"]) <= 0.0:
			_popups.remove_at(i)

func _input(event: InputEvent) -> void:
	if _emitted_finished:
		return
	var is_real_mouse := event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION
	var is_real_touch := (event is InputEventScreenTouch or event is InputEventScreenDrag) and event.device != InputEvent.DEVICE_ID_EMULATION

	if allow_standalone_exit:
		var hit_exit := false
		if is_real_mouse and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			hit_exit = _get_exit_rect().has_point((event as InputEventMouseButton).position)
		elif event is InputEventScreenTouch and is_real_touch and (event as InputEventScreenTouch).pressed:
			hit_exit = _get_exit_rect().has_point((event as InputEventScreenTouch).position)
		elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			hit_exit = true
		if hit_exit:
			_won_result = false
			_emit_reward_and_close()
			_mark_handled()
			return

	if phase == Phase.WAVE:
		_handle_wave_input(event, is_real_mouse, is_real_touch)
		return

	if phase == Phase.ACT_CHOICE:
		_handle_act_input(event, is_real_mouse, is_real_touch)
		return

	# INTRO, DIALOG, SUMMARY, DEFEAT: advance typewriter / phase
	var pressed_confirm := false
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_Z]:
			pressed_confirm = true
	elif event is InputEventJoypadButton and event.pressed and not event.is_echo():
		if event.button_index in [JOY_BUTTON_A, JOY_BUTTON_START, JOY_BUTTON_X]:
			pressed_confirm = true
	elif is_real_mouse and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var now_m := Time.get_ticks_msec()
		if now_m - _pointer_cooldown_ms >= 100:
			_pointer_cooldown_ms = now_m
			pressed_confirm = true
	elif event is InputEventScreenTouch and is_real_touch and (event as InputEventScreenTouch).pressed:
		var now_t := Time.get_ticks_msec()
		if now_t - _pointer_cooldown_ms >= 100:
			_pointer_cooldown_ms = now_t
			pressed_confirm = true

	if pressed_confirm:
		advance_dialogue()
		_mark_handled()

func _handle_wave_input(event: InputEvent, is_real_mouse: bool, is_real_touch: bool) -> void:
	if is_real_mouse:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_mouse_dragging = mb.pressed
			_last_mouse_pos = mb.position
			_mark_handled()
	elif event is InputEventMouseMotion and _mouse_dragging and event.device != InputEvent.DEVICE_ID_EMULATION:
		var mm := event as InputEventMouseMotion
		_player_pos += (mm.position - _last_mouse_pos) * 1.15
		_last_mouse_pos = mm.position
		_clamp_soul_to_box()
		_mark_handled()
	elif event is InputEventScreenTouch and is_real_touch:
		var st := event as InputEventScreenTouch
		if st.pressed and _drag_touch_id == -1:
			_drag_touch_id = st.index
			_last_touch_pos = st.position
		elif not st.pressed and st.index == _drag_touch_id:
			_drag_touch_id = -1
		_mark_handled()
	elif event is InputEventScreenDrag and is_real_touch:
		var sd := event as InputEventScreenDrag
		if sd.index == _drag_touch_id:
			_player_pos += (sd.position - _last_touch_pos) * 1.15
			_last_touch_pos = sd.position
			_clamp_soul_to_box()
		_mark_handled()

func _handle_act_input(event: InputEvent, is_real_mouse: bool, is_real_touch: bool) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_UP, KEY_W:
				_chat_selected = posmod(_chat_selected - 1, 3)
				_play_synth("cursor", 1.0)
				_queue_redraw_all()
				_mark_handled()
			KEY_DOWN, KEY_S:
				_chat_selected = posmod(_chat_selected + 1, 3)
				_play_synth("cursor", 1.0)
				_queue_redraw_all()
				_mark_handled()
			KEY_1:
				_choose_chat_option(0)
				_mark_handled()
			KEY_2:
				_choose_chat_option(1)
				_mark_handled()
			KEY_3:
				_choose_chat_option(2)
				_mark_handled()
			KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_Z:
				_choose_chat_option(_chat_selected)
				_mark_handled()
	elif event is InputEventJoypadButton and event.pressed and not event.is_echo():
		match event.button_index:
			JOY_BUTTON_DPAD_UP:
				_chat_selected = posmod(_chat_selected - 1, 3)
				_play_synth("cursor", 1.0)
				_queue_redraw_all()
				_mark_handled()
			JOY_BUTTON_DPAD_DOWN:
				_chat_selected = posmod(_chat_selected + 1, 3)
				_play_synth("cursor", 1.0)
				_queue_redraw_all()
				_mark_handled()
			JOY_BUTTON_A, JOY_BUTTON_START:
				_choose_chat_option(_chat_selected)
				_mark_handled()
	elif event is InputEventJoypadMotion and event.axis == JOY_AXIS_LEFT_Y and absf(event.axis_value) >= 0.60 and _joy_nav_cooldown <= 0.0:
		_joy_nav_cooldown = 0.22
		var dir_y := 1 if event.axis_value > 0.0 else -1
		_chat_selected = posmod(_chat_selected + dir_y, 3)
		_play_synth("cursor", 1.0)
		_queue_redraw_all()
		_mark_handled()
	elif (is_real_mouse and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT) or (event is InputEventScreenTouch and is_real_touch and (event as InputEventScreenTouch).pressed):
		var p: Vector2 = (event as InputEventMouseButton).position if event is InputEventMouseButton else (event as InputEventScreenTouch).position
		var orects := _get_chat_option_rects()
		for i in range(orects.size()):
			if orects[i].has_point(p):
				_choose_chat_option(i)
				_mark_handled()
				return

func _mark_handled() -> void:
	if is_inside_tree() and get_viewport():
		get_viewport().set_input_as_handled()

func _bullet_rgb(b_color: int) -> Color:
	match b_color:
		BulletColor.CYAN:
			return Color(0.22, 0.90, 1.0)
		BulletColor.ORANGE:
			return Color(1.0, 0.58, 0.14)
		BulletColor.GREEN:
			return Color(0.26, 0.96, 0.50)
		_:
			return Color.WHITE

func _draw_pixel_heart(target: Control, center: Vector2, col: Color, px: float = 1.8) -> void:
	for ry in range(HEART_ROWS.size()):
		var line: String = HEART_ROWS[ry]
		for rx in range(line.length()):
			if line[rx] == "X":
				target.draw_rect(Rect2(center + Vector2((float(rx) - 4.0) * px, (float(ry) - 3.5) * px), Vector2(px + 0.25, px + 0.25)), col)

func _on_bg_draw() -> void:
	var vp := _get_vp_size()
	var sr := _get_safe_rect()
	var ar := _current_box_rect
	var font := ThemeDB.fallback_font
	var info := get_kind_info(kind)

	# Fondo oscuro estilo Undertale con acento institucional COBAEM guinda/dorado
	_bg_canvas.draw_rect(Rect2(Vector2(-16, -16), vp + Vector2(32, 32)), Color(0.015, 0.015, 0.03))
	var hdr_rect := Rect2(sr.position.x, sr.position.y, sr.size.x, 42.0)
	_bg_canvas.draw_rect(hdr_rect, Color(0.16, 0.03, 0.06, 0.88))
	_bg_canvas.draw_line(Vector2(hdr_rect.position.x, hdr_rect.end.y), Vector2(hdr_rect.end.x, hdr_rect.end.y), Color(0.95, 0.80, 0.28), 2.0)

	_bg_canvas.draw_string(font, Vector2(sr.position.x + 12.0, sr.position.y + 18.0), "RECESO CEMSaD 22 · %s" % str(info["title"]).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.90, 0.34))
	_bg_canvas.draw_string(font, Vector2(sr.position.x + 12.0, sr.position.y + 34.0), str(info["subtitle"]), HORIZONTAL_ALIGNMENT_LEFT, int(sr.size.x - 104.0), 10, Color(0.88, 0.91, 0.98))

	if allow_standalone_exit:
		var er := _get_exit_rect()
		_bg_canvas.draw_rect(er, Color(0.05, 0.05, 0.08))
		_bg_canvas.draw_rect(er, Color(1.0, 0.58, 0.14), false, 2.0)
		_bg_canvas.draw_string(font, Vector2(er.position.x, er.position.y + 17.0), "SALIR", HORIZONTAL_ALIGNMENT_CENTER, int(er.size.x), 11, Color(1.0, 0.90, 0.35))

	# Sub-barra de oleada y aviso de color activo sobre la caja
	var wave_hdr_y := ar.position.y - 10.0
	if phase == Phase.WAVE:
		var time_left := maxf(0.0, _wave_duration - _wave_elapsed)
		var status_str := "OLEADA %d/3 · %s · %.1fs · PUNTOS: %d" % [mini(3, _round_idx + 1), _wave_title, time_left, _score]
		_bg_canvas.draw_string(font, Vector2(sr.position.x, ar.position.y - 24.0), status_str, HORIZONTAL_ALIGNMENT_CENTER, int(sr.size.x), 11, Color(0.92, 0.95, 1.0))
		if not _color_banner.is_empty():
			var bcol := Color(0.24, 0.92, 1.0) if "AZUL" in _color_banner else Color(1.0, 0.62, 0.16)
			_bg_canvas.draw_string(font, Vector2(sr.position.x, wave_hdr_y), _color_banner, HORIZONTAL_ALIGNMENT_CENTER, int(sr.size.x), 12, bcol)
	elif not _dialog_speaker.is_empty():
		_bg_canvas.draw_string(font, Vector2(ar.position.x + 4.0, wave_hdr_y), _dialog_speaker, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.88, 0.32))

	# Caja de Batalla Undertale (interior negro, borde blanco nítido)
	_bg_canvas.draw_rect(ar, Color(0.0, 0.0, 0.0, 1.0))
	var border_col := Color(1.0, 0.35, 0.35) if _damage_flash > 0.15 else Color.WHITE
	_bg_canvas.draw_rect(ar, border_col, false, 4.0)

	# Barra retro HP estilo Undertale (Amarillo sobre Rojo + Lectura numérica) + Leyenda compacta
	_draw_retro_hud_footer(sr, ar, font)

	if _damage_flash > 0.01:
		_bg_canvas.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.95, 0.10, 0.16, _damage_flash * 0.28))

func _draw_retro_hud_footer(sr: Rect2, ar: Rect2, font: Font) -> void:
	var hud_y := minf(sr.end.y - 44.0, ar.end.y + 18.0)
	var hero_tag := "GUARDIANA" if _is_female_hero() else "GUARDIÁN"

	var left_x := sr.position.x + 12.0
	_bg_canvas.draw_string(font, Vector2(left_x, hud_y + 13.0), "%s   LV 1" % hero_tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)

	var bar_w := clampf(sr.size.x * 0.22, 110.0, 164.0)
	var bar_x := sr.get_center().x - bar_w * 0.5 - 24.0
	_bg_canvas.draw_string(font, Vector2(bar_x - 24.0, hud_y + 13.0), "HP", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.90, 0.22))
	var hp_rect := Rect2(bar_x, hud_y, bar_w, 16.0)
	_bg_canvas.draw_rect(hp_rect, Color(0.84, 0.12, 0.14))
	var hp_ratio := clampf(float(hp) / float(maxi(1, max_hp)), 0.0, 1.0)
	if hp_ratio > 0.0:
		_bg_canvas.draw_rect(Rect2(hp_rect.position, Vector2(hp_rect.size.x * hp_ratio, hp_rect.size.y)), Color(1.0, 0.90, 0.16))
	_bg_canvas.draw_rect(hp_rect, Color.WHITE, false, 1.5)
	_bg_canvas.draw_string(font, Vector2(hp_rect.end.x + 10.0, hud_y + 13.0), "HP %02d / %02d" % [hp, max_hp], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)

	# Leyenda compacta de colores Undertale
	var leg_y := hud_y + 32.0
	var lx := left_x
	_bg_canvas.draw_circle(Vector2(lx + 5.0, leg_y - 4.0), 4.5, Color(0.22, 0.90, 1.0))
	_bg_canvas.draw_string(font, Vector2(lx + 14.0, leg_y), "AZUL: Quieto", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.55, 0.94, 1.0))
	lx += 108.0
	_bg_canvas.draw_circle(Vector2(lx + 5.0, leg_y - 4.0), 4.5, Color(1.0, 0.58, 0.14))
	_bg_canvas.draw_string(font, Vector2(lx + 14.0, leg_y), "NARANJA: Muévete", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.76, 0.42))
	lx += 136.0
	_bg_canvas.draw_circle(Vector2(lx + 5.0, leg_y - 4.0), 4.5, Color(0.26, 0.96, 0.50))
	_bg_canvas.draw_string(font, Vector2(lx + 14.0, leg_y), "VERDE: +Puntos y +2 HP", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.55, 0.98, 0.68))

	var hint_right := "Shift/B: Enfoque · Roces: %d" % _grazes
	_bg_canvas.draw_string(font, Vector2(sr.end.x - 190.0, leg_y), hint_right, HORIZONTAL_ALIGNMENT_RIGHT, 180, 10, Color(0.74, 0.80, 0.90))

func _on_arena_draw() -> void:
	var off := _arena_clip.position
	var sz := _arena_clip.size
	var font := ThemeDB.fallback_font

	if phase in [Phase.INTRO, Phase.DIALOG, Phase.SUMMARY, Phase.DEFEAT]:
		var vis_txt := get_visible_dialogue_text()
		var txt_col := Color(0.32, 0.96, 0.56) if phase == Phase.SUMMARY else (Color(1.0, 0.88, 0.45) if phase == Phase.DEFEAT else Color.WHITE)
		_draw_wrapped_text(_arena_clip, font, Vector2(18.0, 32.0), sz.x - 36.0, vis_txt, 14, txt_col)
		var prompt_blink := 0.55 + 0.45 * absf(sin(_time * 4.5))
		var prompt_txt := "Espacio / Enter / Botón A / Tocar para continuar >" if is_dialogue_complete() else "Pulsa para completar línea >"
		_arena_clip.draw_string(font, Vector2(18.0, sz.y - 14.0), prompt_txt, HORIZONTAL_ALIGNMENT_RIGHT, int(sz.x - 36.0), 11, Color(0.82, 0.92, 1.0, prompt_blink))
		return

	if phase == Phase.ACT_CHOICE:
		var r_data: Dictionary = CHAT_ROUNDS[clampi(_round_idx, 0, CHAT_ROUNDS.size() - 1)]
		_arena_clip.draw_string(font, Vector2(14.0, 18.0), "%s  (%d / 3)" % [str(r_data.get("sender", "")), _round_idx + 1], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.34, 0.96, 0.62))
		_draw_wrapped_text(_arena_clip, font, Vector2(14.0, 36.0), sz.x - 28.0, get_visible_dialogue_text(), 12, Color.WHITE)
		var orects := _get_chat_option_rects()
		var opts: Array = r_data.get("options", [])
		for i in range(mini(3, opts.size())):
			var lr := Rect2(orects[i].position - off, orects[i].size)
			var sel := (i == _chat_selected)
			_arena_clip.draw_rect(lr, Color(0.11, 0.13, 0.20) if sel else Color(0.02, 0.02, 0.04))
			_arena_clip.draw_rect(lr, Color(1.0, 0.90, 0.26) if sel else Color(1.0, 0.56, 0.14), false, 2.2 if sel else 1.4)
			if sel:
				_draw_pixel_heart(_arena_clip, Vector2(lr.position.x + 14.0, lr.position.y + lr.size.y * 0.5), Color(1.0, 0.16, 0.22), 1.4)
			_draw_wrapped_text(_arena_clip, font, Vector2(lr.position.x + 28.0, lr.position.y + 15.0), lr.size.x - 36.0, "%d) %s" % [i + 1, str(opts[i].get("label", ""))], 10, Color.WHITE)
		return

	# Phase.WAVE: dibujar telegrafiados, balas, corazón y popups
	_draw_telegraphs(off, font)
	_draw_bullets(off)
	_draw_soul(off)
	_draw_popups(off, font)

func _draw_telegraphs(off: Vector2, font: Font) -> void:
	for tg in _telegraphs:
		var w_left := float(tg["warn_left"])
		var w_max := maxf(0.05, float(tg["warn_max"]))
		var urgency := 1.0 - clampf(w_left / w_max, 0.0, 1.0)
		var blink := 0.35 + 0.65 * absf(sin(_time * (18.0 + urgency * 16.0)))
		var b_col := int(tg["color"])
		var rgb := _bullet_rgb(b_col)
		if b_col == BulletColor.WHITE:
			rgb = Color(1.0, 0.30, 0.36)

		if str(tg["type"]) == "lane":
			var r := Rect2((tg["rect"] as Rect2).position - off, (tg["rect"] as Rect2).size)
			_arena_clip.draw_rect(r, Color(rgb.r, rgb.g, rgb.b, 0.14 + 0.18 * blink))
			_arena_clip.draw_rect(r, Color(rgb.r, rgb.g, rgb.b, 0.55 + 0.45 * blink), false, 2.0)
			var ctr := r.get_center()
			_arena_clip.draw_string(font, Vector2(ctr.x - 5.0, ctr.y + 5.0), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(rgb.r, rgb.g, rgb.b, 0.75 + 0.25 * blink))
		else:
			var p0 := (tg["origin"] as Vector2) - off
			var dir := tg["dir"] as Vector2
			var p1 := p0 + dir * 360.0
			_arena_clip.draw_line(p0, p1, Color(rgb.r, rgb.g, rgb.b, 0.45 + 0.50 * blink), 2.0)
			_arena_clip.draw_circle(p0, 6.0 + 2.0 * blink, Color(rgb.r, rgb.g, rgb.b, 0.85))
			_arena_clip.draw_string(font, p0 + Vector2(-3.0, 4.0), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.BLACK)

func _draw_bullets(off: Vector2) -> void:
	for bl in _bullets:
		var p := (bl["pos"] as Vector2) - off
		var b_col := int(bl["color"])
		var col := _bullet_rgb(b_col)
		var shape := str(bl["shape"])

		if shape == "bar":
			var bsz := bl["size"] as Vector2
			var r := Rect2(p - bsz * 0.5, bsz)
			_arena_clip.draw_rect(r, col)
			_arena_clip.draw_rect(r.grow(-3.0), col.lightened(0.45))
		elif shape == "page":
			var is_gold := bool(bl.get("golden", false))
			var page_col := Color(0.88, 0.98, 0.44) if is_gold else Color(0.32, 0.96, 0.54)
			_arena_clip.draw_rect(Rect2(p - Vector2(8, 10), Vector2(16, 20)), page_col)
			_arena_clip.draw_rect(Rect2(p - Vector2(8, 10), Vector2(16, 20)), Color.WHITE, false, 1.5)
			_arena_clip.draw_rect(Rect2(p - Vector2(5, 5), Vector2(10, 2)), Color(0.06, 0.18, 0.10))
			_arena_clip.draw_rect(Rect2(p - Vector2(5, 0), Vector2(10, 2)), Color(0.06, 0.18, 0.10))
		elif shape == "ring":
			var r := float(bl["radius"])
			_arena_clip.draw_arc(p, r, 0.0, TAU, 16, col, 2.5)
			_arena_clip.draw_circle(p, r * 0.35, Color(col.r, col.g, col.b, 0.45))
		elif shape == "diamond":
			var r := float(bl["radius"]) + 1.5
			var pts := PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)])
			_arena_clip.draw_polygon(pts, PackedColorArray([col]))
		elif shape == "ping":
			var r := float(bl["radius"])
			_arena_clip.draw_rect(Rect2(p - Vector2(r + 2.0, r), Vector2((r + 2.0) * 2.0, r * 1.7)), col)
			_arena_clip.draw_rect(Rect2(p - Vector2(r - 1.0, r - 3.0), Vector2((r - 1.0) * 2.0, 2.0)), Color.BLACK)
		elif shape == "heart_orb":
			_draw_pixel_heart(_arena_clip, p, col, 1.45)
		else:
			var r := float(bl["radius"])
			_arena_clip.draw_circle(p, r, col)
			if b_col == BulletColor.GREEN:
				_arena_clip.draw_circle(p, r * 0.45, Color.WHITE)

func _draw_soul(off: Vector2) -> void:
	var lsoul := _player_pos - off
	if _invuln_timer > 0.0 and int(_time * 22.0) % 2 == 0:
		_draw_pixel_heart(_arena_clip, lsoul, Color(1.0, 0.35, 0.42, 0.28), 1.8)
		return
	var heart_col := Color(1.0, 0.16, 0.24)
	_draw_pixel_heart(_arena_clip, lsoul, heart_col, 1.8)
	if _is_focusing or _soul_speed > MOVING_SPEED_THRESHOLD:
		var core_alpha := 0.95 if _is_focusing else 0.45
		_arena_clip.draw_circle(lsoul, SOUL_HITBOX_RADIUS, Color(1.0, 1.0, 1.0, core_alpha * 0.35))
		_arena_clip.draw_circle(lsoul, 2.2, Color(1.0, 1.0, 1.0, core_alpha))

func _draw_popups(off: Vector2, font: Font) -> void:
	for p in _popups:
		var a := clampf(float(p["life"]) / maxf(0.05, float(p["max_life"])), 0.0, 1.0)
		var col: Color = p["color"]
		var lp := (p["pos"] as Vector2) - off
		_arena_clip.draw_string(font, lp - Vector2(24.0, 0.0), str(p["text"]), HORIZONTAL_ALIGNMENT_CENTER, 48, 10, Color(col.r, col.g, col.b, a))

func _draw_wrapped_text(target: Control, font: Font, pos: Vector2, max_w: float, text: String, sz: int, col: Color) -> void:
	var y := pos.y
	for para in text.split("\n"):
		var line := ""
		for word in para.split(" "):
			var cand := word if line.is_empty() else (line + " " + word)
			if font.get_string_size(cand, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > max_w and not line.is_empty():
				target.draw_string(font, Vector2(pos.x, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)
				y += float(sz) + 5.0
				line = word
			else:
				line = cand
		if not line.is_empty():
			target.draw_string(font, Vector2(pos.x, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)
			y += float(sz) + 5.0
