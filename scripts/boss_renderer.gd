extends RefCounted
class_name BossRenderer

const CIBER_CUBES := [
	Vector2(-10, -28), Vector2(4, -30), Vector2(-14, -14), Vector2(0, -16), Vector2(12, -20)
]
const PLAGIO_LINES := [-46.0, -38.0, -30.0, -22.0]
const FRACTURE_SEGMENTS := [
	[Vector2(-2, -62), Vector2(3, -52), Vector2(-4, -40), Vector2(2, -24)],
	[Vector2(-12, -46), Vector2(-4, -36), Vector2(-10, -22)],
	[Vector2(12, -42), Vector2(5, -30), Vector2(14, -18)],
	[Vector2(0, -28), Vector2(-8, -12), Vector2(6, -8)],
]

static var _poly_buf: PackedVector2Array = PackedVector2Array()
static var _poly_closed_buf: PackedVector2Array = PackedVector2Array()

static func _xform_rect(x: float, y: float, w: float, h: float, origin: Vector2, scale_f: float) -> Rect2:
	return Rect2(origin.x + x * scale_f, origin.y + y * scale_f, w * scale_f, h * scale_f)

static func _xform_pt(x: float, y: float, origin: Vector2, scale_f: float) -> Vector2:
	return Vector2(origin.x + x * scale_f, origin.y + y * scale_f)

static func _set_poly3(origin: Vector2, scale_f: float, x0: float, y0: float, x1: float, y1: float, x2: float, y2: float) -> PackedVector2Array:
	_poly_buf.resize(3)
	_poly_buf[0] = Vector2(origin.x + x0 * scale_f, origin.y + y0 * scale_f)
	_poly_buf[1] = Vector2(origin.x + x1 * scale_f, origin.y + y1 * scale_f)
	_poly_buf[2] = Vector2(origin.x + x2 * scale_f, origin.y + y2 * scale_f)
	return _poly_buf

static func _set_poly4(origin: Vector2, scale_f: float, x0: float, y0: float, x1: float, y1: float, x2: float, y2: float, x3: float, y3: float) -> PackedVector2Array:
	_poly_buf.resize(4)
	_poly_buf[0] = Vector2(origin.x + x0 * scale_f, origin.y + y0 * scale_f)
	_poly_buf[1] = Vector2(origin.x + x1 * scale_f, origin.y + y1 * scale_f)
	_poly_buf[2] = Vector2(origin.x + x2 * scale_f, origin.y + y2 * scale_f)
	_poly_buf[3] = Vector2(origin.x + x3 * scale_f, origin.y + y3 * scale_f)
	return _poly_buf

static func _close_poly_buf() -> PackedVector2Array:
	var n := _poly_buf.size()
	_poly_closed_buf.resize(n + 1)
	for i in range(n):
		_poly_closed_buf[i] = _poly_buf[i]
	_poly_closed_buf[n] = _poly_buf[0]
	return _poly_closed_buf

static func draw_boss_silhouette(
	canvas: CanvasItem,
	boss_type: int,
	origin: Vector2,
	anim_time: float,
	base_col: Color,
	acc_col: Color,
	is_esperanza_defenseless: bool = false,
	is_shattering: bool = false,
	scale_f: float = 1.0
) -> void:
	var breathe := sin(anim_time * 4.0) * 2.0
	if is_esperanza_defenseless:
		breathe = sin(anim_time * 12.0) * 1.2
	var outline := Color(0.06, 0.05, 0.09, 0.96) if not is_shattering else Color(0.95, 0.95, 0.95, 0.95)

	match boss_type:
		BossData.BossType.APATIA:
			var hover := sin(anim_time * 2.8) * 3.5 + breathe * 0.5
			_poly_buf.resize(10)
			_poly_buf[0] = _xform_pt(0, -76 + hover, origin, scale_f)
			_poly_buf[1] = _xform_pt(17, -60 + hover, origin, scale_f)
			_poly_buf[2] = _xform_pt(21, -24 + hover, origin, scale_f)
			_poly_buf[3] = _xform_pt(17, -8 + hover + sin(anim_time * 5.0) * 3.0, origin, scale_f)
			_poly_buf[4] = _xform_pt(8, -17 + hover, origin, scale_f)
			_poly_buf[5] = _xform_pt(2, -4 + hover + cos(anim_time * 4.5) * 3.5, origin, scale_f)
			_poly_buf[6] = _xform_pt(-5, -16 + hover, origin, scale_f)
			_poly_buf[7] = _xform_pt(-13, -5 + hover + sin(anim_time * 4.2 + 1.2) * 3.0, origin, scale_f)
			_poly_buf[8] = _xform_pt(-21, -22 + hover, origin, scale_f)
			_poly_buf[9] = _xform_pt(-17, -60 + hover, origin, scale_f)
			canvas.draw_colored_polygon(_poly_buf, base_col)
			canvas.draw_polyline(_close_poly_buf(), outline, 2.2 * scale_f)

			_poly_buf.resize(5)
			_poly_buf[0] = _xform_pt(-15, -56 + hover, origin, scale_f)
			_poly_buf[1] = _xform_pt(0, -76 + hover, origin, scale_f)
			_poly_buf[2] = _xform_pt(15, -56 + hover, origin, scale_f)
			_poly_buf[3] = _xform_pt(10, -44 + hover, origin, scale_f)
			_poly_buf[4] = _xform_pt(-10, -44 + hover, origin, scale_f)
			canvas.draw_colored_polygon(_poly_buf, base_col.darkened(0.28))

			canvas.draw_rect(_xform_rect(-9, -60 + hover, 18, 12, origin, scale_f), Color(0.05, 0.04, 0.09))
			var slit_col := acc_col if not is_shattering else Color(0.92, 0.92, 0.92)
			canvas.draw_rect(_xform_rect(-7, -56 + hover, 5, 2, origin, scale_f), slit_col)
			canvas.draw_rect(_xform_rect(2, -56 + hover, 5, 2, origin, scale_f), slit_col)

			canvas.draw_colored_polygon(_set_poly3(origin, scale_f, -18, -44 + hover, -26, -24 + hover, -17, -20 + hover), base_col.darkened(0.18))
			canvas.draw_colored_polygon(_set_poly3(origin, scale_f, 18, -44 + hover, 26, -24 + hover, 17, -20 + hover), base_col.darkened(0.18))
			canvas.draw_colored_polygon(_set_poly3(origin, scale_f, -6, -38 + hover, 6, -38 + hover, 0, -30 + hover), Color(0.65, 0.88, 1.0, 0.85))
			canvas.draw_colored_polygon(_set_poly3(origin, scale_f, 0, -30 + hover, 6, -22 + hover, -6, -22 + hover), Color(0.55, 0.45, 0.85, 0.85))

		BossData.BossType.DESPERDICIO:
			var wobble := sin(anim_time * 3.4) * 1.5
			_poly_buf.resize(8)
			_poly_buf[0] = _xform_pt(-15, -56 + breathe, origin, scale_f)
			_poly_buf[1] = _xform_pt(12, -58 + breathe, origin, scale_f)
			_poly_buf[2] = _xform_pt(24, -40 + breathe, origin, scale_f)
			_poly_buf[3] = _xform_pt(27, -14 + breathe, origin, scale_f)
			_poly_buf[4] = _xform_pt(21, -2, origin, scale_f)
			_poly_buf[5] = _xform_pt(-22, -2, origin, scale_f)
			_poly_buf[6] = _xform_pt(-27, -16 + breathe, origin, scale_f)
			_poly_buf[7] = _xform_pt(-22, -40 + breathe, origin, scale_f)
			canvas.draw_colored_polygon(_poly_buf, base_col)
			canvas.draw_polyline(_close_poly_buf(), outline, 2.4 * scale_f)

			canvas.draw_rect(_xform_rect(-19, -24 + breathe, 38, 14, origin, scale_f), base_col.darkened(0.26))
			canvas.draw_rect(_xform_rect(-12, -54 + breathe, 24, 16, origin, scale_f), base_col.lightened(0.08))
			canvas.draw_colored_polygon(_set_poly3(origin, scale_f, -10, -58 + breathe, -16, -69 + breathe, -4, -60 + breathe), acc_col)
			canvas.draw_colored_polygon(_set_poly3(origin, scale_f, 4, -58 + breathe, 11, -68 + breathe, 15, -57 + breathe), Color(0.88, 0.90, 0.86))
			canvas.draw_rect(_xform_rect(16, -48 + breathe + wobble, 10, 12, origin, scale_f), Color(0.62, 0.66, 0.72))
			canvas.draw_rect(_xform_rect(16, -44 + breathe + wobble, 10, 4, origin, scale_f), Color(0.82, 0.25, 0.25))
			var shield_c := _xform_pt(-25, -24 + breathe - wobble, origin, scale_f)
			canvas.draw_circle(shield_c, 11.0 * scale_f, Color(0.45, 0.49, 0.54))
			canvas.draw_arc(shield_c, 11.0 * scale_f, 0.0, TAU, 18, outline, 2.0 * scale_f)
			canvas.draw_rect(_xform_rect(-28, -26 + breathe - wobble, 6, 4, origin, scale_f), Color(0.75, 0.78, 0.84))
			canvas.draw_rect(_xform_rect(-9, -49 + breathe, 6, 5, origin, scale_f), Color(1.0, 0.88, 0.20))
			canvas.draw_rect(_xform_rect(3, -50 + breathe, 5, 6, origin, scale_f), Color(1.0, 0.88, 0.20))
			canvas.draw_rect(_xform_rect(-10, -36 + breathe, 20, 6, origin, scale_f), Color(0.16, 0.12, 0.08))
			canvas.draw_rect(_xform_rect(-7, -36 + breathe, 4, 3, origin, scale_f), Color(0.92, 0.90, 0.78))
			canvas.draw_rect(_xform_rect(4, -33 + breathe, 4, 3, origin, scale_f), Color(0.92, 0.90, 0.78))

		BossData.BossType.INTOLERANCIA:
			_poly_buf.resize(8)
			_poly_buf[0] = _xform_pt(-20, -68 + breathe, origin, scale_f)
			_poly_buf[1] = _xform_pt(-10, -54 + breathe, origin, scale_f)
			_poly_buf[2] = _xform_pt(10, -54 + breathe, origin, scale_f)
			_poly_buf[3] = _xform_pt(20, -68 + breathe, origin, scale_f)
			_poly_buf[4] = _xform_pt(18, -32 + breathe, origin, scale_f)
			_poly_buf[5] = _xform_pt(24, -2, origin, scale_f)
			_poly_buf[6] = _xform_pt(-24, -2, origin, scale_f)
			_poly_buf[7] = _xform_pt(-18, -32 + breathe, origin, scale_f)
			canvas.draw_colored_polygon(_poly_buf, base_col.darkened(0.32))
			canvas.draw_polyline(_close_poly_buf(), outline, 2.2 * scale_f)

			_poly_buf.resize(6)
			_poly_buf[0] = _xform_pt(-14, -48 + breathe, origin, scale_f)
			_poly_buf[1] = _xform_pt(14, -48 + breathe, origin, scale_f)
			_poly_buf[2] = _xform_pt(6, -24 + breathe, origin, scale_f)
			_poly_buf[3] = _xform_pt(12, -4, origin, scale_f)
			_poly_buf[4] = _xform_pt(-12, -4, origin, scale_f)
			_poly_buf[5] = _xform_pt(-6, -24 + breathe, origin, scale_f)
			canvas.draw_colored_polygon(_poly_buf, base_col)

			canvas.draw_line(_xform_pt(-12, -46 + breathe, origin, scale_f), _xform_pt(8, -22 + breathe, origin, scale_f), Color(1.0, 0.86, 0.34), 3.0 * scale_f)
			var face_rect := _xform_rect(-10, -68 + breathe, 20, 20, origin, scale_f)
			canvas.draw_rect(face_rect, Color(0.86, 0.72, 0.68))
			canvas.draw_rect(face_rect, outline, false, 1.6 * scale_f)

			_poly_buf.resize(7)
			_poly_buf[0] = _xform_pt(-11, -68 + breathe, origin, scale_f)
			_poly_buf[1] = _xform_pt(-9, -82 + breathe, origin, scale_f)
			_poly_buf[2] = _xform_pt(-3, -72 + breathe, origin, scale_f)
			_poly_buf[3] = _xform_pt(0, -84 + breathe, origin, scale_f)
			_poly_buf[4] = _xform_pt(3, -72 + breathe, origin, scale_f)
			_poly_buf[5] = _xform_pt(9, -82 + breathe, origin, scale_f)
			_poly_buf[6] = _xform_pt(11, -68 + breathe, origin, scale_f)
			canvas.draw_colored_polygon(_poly_buf, Color(1.0, 0.85, 0.28))

			canvas.draw_line(_xform_pt(-8, -62 + breathe, origin, scale_f), _xform_pt(-2, -59 + breathe, origin, scale_f), outline, 2.0 * scale_f)
			canvas.draw_line(_xform_pt(2, -59 + breathe, origin, scale_f), _xform_pt(8, -62 + breathe, origin, scale_f), outline, 2.0 * scale_f)
			canvas.draw_rect(_xform_rect(-7, -58 + breathe, 4, 3, origin, scale_f), Color(0.98, 0.96, 1.0))
			var mono_c := _xform_pt(5, -56 + breathe, origin, scale_f)
			canvas.draw_circle(mono_c, 4.5 * scale_f, Color(1.0, 0.88, 0.32, 0.35))
			canvas.draw_arc(mono_c, 4.5 * scale_f, 0.0, TAU, 14, Color(1.0, 0.88, 0.32), 1.6 * scale_f)
			var scep_y := sin(anim_time * 3.6) * 3.0
			canvas.draw_line(_xform_pt(26, -54 + scep_y, origin, scale_f), _xform_pt(26, -12 + scep_y, origin, scale_f), Color(0.95, 0.80, 0.28), 3.0 * scale_f)
			canvas.draw_circle(_xform_pt(26, -57 + scep_y, origin, scale_f), 5.0 * scale_f, acc_col)

		BossData.BossType.CIBERACOSO:
			var glitch_x := sin(anim_time * 18.0) * 1.4 if int(anim_time * 9.0) % 5 == 0 else 0.0
			for idx in range(CIBER_CUBES.size()):
				var cp: Vector2 = CIBER_CUBES[idx]
				var bob := sin(anim_time * 5.0 + float(idx) * 1.3) * 3.0
				var c_col := Color(0.18, 0.85, 0.98) if (idx % 2 == 0) else Color(0.95, 0.26, 0.72)
				var cube_r := _xform_rect(cp.x - 4, cp.y + bob, 8, 8, origin, scale_f)
				canvas.draw_rect(cube_r, base_col)
				canvas.draw_rect(cube_r, c_col, false, 1.4 * scale_f)
			canvas.draw_line(_xform_pt(-8, -68 + breathe, origin, scale_f), _xform_pt(-14, -80 + breathe, origin, scale_f), Color(0.75, 0.85, 0.95), 2.0 * scale_f)
			canvas.draw_line(_xform_pt(8, -68 + breathe, origin, scale_f), _xform_pt(14, -80 + breathe, origin, scale_f), Color(0.75, 0.85, 0.95), 2.0 * scale_f)
			canvas.draw_circle(_xform_pt(-14, -80 + breathe, origin, scale_f), 2.8 * scale_f, Color.CYAN)
			canvas.draw_circle(_xform_pt(14, -80 + breathe, origin, scale_f), 2.8 * scale_f, Color.MAGENTA)
			var wifi_c := _xform_pt(0, -72 + breathe, origin, scale_f)
			for w_i in range(2):
				var wr := (8.0 + float(w_i) * 5.0 + fmod(anim_time * 14.0, 6.0)) * scale_f
				canvas.draw_arc(wifi_c, wr, -PI * 0.78, -PI * 0.22, 12, Color(0.35, 0.95, 1.0, 0.65), 1.5 * scale_f)
			var bezel := _xform_rect(-20 + glitch_x, -68 + breathe, 40, 29, origin, scale_f)
			canvas.draw_rect(bezel, base_col.darkened(0.45))
			canvas.draw_rect(bezel, outline, false, 2.2 * scale_f)
			canvas.draw_rect(_xform_rect(-16 + glitch_x, -64 + breathe, 32, 21, origin, scale_f), Color(0.05, 0.08, 0.16))
			canvas.draw_line(_xform_pt(-15 + glitch_x, -51 + breathe, origin, scale_f), _xform_pt(15 + glitch_x, -51 + breathe, origin, scale_f), Color(0.2, 0.9, 1.0, 0.45), 1.5 * scale_f)
			canvas.draw_line(_xform_pt(-12 + glitch_x, -60 + breathe, origin, scale_f), _xform_pt(-5 + glitch_x, -53 + breathe, origin, scale_f), Color.CYAN, 2.2 * scale_f)
			canvas.draw_line(_xform_pt(-5 + glitch_x, -60 + breathe, origin, scale_f), _xform_pt(-12 + glitch_x, -53 + breathe, origin, scale_f), Color.CYAN, 2.2 * scale_f)
			canvas.draw_rect(_xform_rect(5 + glitch_x, -59 + breathe, 8, 5, origin, scale_f), Color.MAGENTA)
			canvas.draw_rect(_xform_rect(-9 + glitch_x, -48 + breathe, 18, 2, origin, scale_f), Color(1.0, 0.35, 0.55))

		BossData.BossType.PLAGIO:
			var shear := sin(anim_time * 3.6) * 2.5
			canvas.draw_colored_polygon(_set_poly4(
				origin, scale_f,
				0, -68 + breathe - shear, -17, -64 + breathe - shear,
				-20, -10 - shear, 0, -4 - shear
			), Color(0.18, 0.19, 0.28))

			_poly_buf.resize(5)
			_poly_buf[0] = _xform_pt(0, -68 + breathe + shear, origin, scale_f)
			_poly_buf[1] = _xform_pt(11, -66 + breathe + shear, origin, scale_f)
			_poly_buf[2] = _xform_pt(19, -56 + breathe + shear, origin, scale_f)
			_poly_buf[3] = _xform_pt(20, -10 + shear, origin, scale_f)
			_poly_buf[4] = _xform_pt(0, -4 + shear, origin, scale_f)
			canvas.draw_colored_polygon(_poly_buf, Color(0.90, 0.91, 0.95))

			canvas.draw_colored_polygon(_set_poly3(
				origin, scale_f,
				11, -66 + breathe + shear, 11, -56 + breathe + shear, 19, -56 + breathe + shear
			), Color(0.68, 0.72, 0.82))

			for l_y in PLAGIO_LINES:
				canvas.draw_line(_xform_pt(2, l_y + breathe + shear, origin, scale_f), _xform_pt(17, l_y + breathe + shear, origin, scale_f), Color(0.40, 0.65, 0.92, 0.7), 1.3 * scale_f)
			canvas.draw_line(_xform_pt(4, -64 + breathe + shear, origin, scale_f), _xform_pt(4, -8 + shear, origin, scale_f), Color(0.90, 0.32, 0.36, 0.75), 1.4 * scale_f)
			canvas.draw_line(_xform_pt(0, -68 + breathe, origin, scale_f), _xform_pt(0, -4, origin, scale_f), outline, 2.2 * scale_f)
			canvas.draw_rect(_xform_rect(-12, -58 + breathe - shear, 7, 4, origin, scale_f), Color(0.55, 0.85, 1.0))
			canvas.draw_arc(_xform_pt(10, -56 + breathe + shear, origin, scale_f), 3.6 * scale_f, 0.0, TAU, 12, Color(0.88, 0.24, 0.36), 1.8 * scale_f)
			var stamp_y := cos(anim_time * 4.2) * 3.0
			canvas.draw_rect(_xform_rect(-31, -46 + stamp_y, 10, 12, origin, scale_f), Color(0.75, 0.16, 0.24))
			canvas.draw_rect(_xform_rect(-33, -36 + stamp_y, 14, 4, origin, scale_f), Color(0.94, 0.32, 0.38))

		BossData.BossType.BULLYING, _:
			var eye_col := Color(0.45, 0.92, 1.0) if is_esperanza_defenseless else Color(1.0, 0.20, 0.28)
			if is_shattering:
				eye_col = Color(0.96, 0.96, 0.96)
			canvas.draw_arc(_xform_pt(0, -40 + breathe, origin, scale_f), 28.0 * scale_f, anim_time * 1.4, anim_time * 1.4 + PI, 16, Color(acc_col.r, acc_col.g, acc_col.b, 0.45), 2.2 * scale_f)
			canvas.draw_rect(_xform_rect(-15, -18, 11, 16, origin, scale_f), base_col.darkened(0.35))
			canvas.draw_rect(_xform_rect(4, -18, 11, 16, origin, scale_f), base_col.darkened(0.35))

			_set_poly4(origin, scale_f, -23, -52 + breathe, 23, -52 + breathe, 15, -18 + breathe, -15, -18 + breathe)
			canvas.draw_colored_polygon(_poly_buf, base_col)
			canvas.draw_polyline(_close_poly_buf(), outline, 2.4 * scale_f)

			canvas.draw_rect(_xform_rect(-16, -24 + breathe, 32, 6, origin, scale_f), Color(0.16, 0.08, 0.15))
			canvas.draw_rect(_xform_rect(-5, -25 + breathe, 10, 8, origin, scale_f), Color(1.0, 0.85, 0.30))

			canvas.draw_colored_polygon(_set_poly4(origin, scale_f, -30, -42 + breathe, -28, -56 + breathe, -15, -52 + breathe, -18, -36 + breathe), acc_col)
			canvas.draw_colored_polygon(_set_poly4(origin, scale_f, 30, -42 + breathe, 28, -56 + breathe, 15, -52 + breathe, 18, -36 + breathe), acc_col)
			canvas.draw_colored_polygon(_set_poly3(origin, scale_f, -28, -56 + breathe, -34, -64 + breathe, -21, -54 + breathe), Color(1.0, 0.86, 0.34))
			canvas.draw_colored_polygon(_set_poly3(origin, scale_f, 28, -56 + breathe, 34, -64 + breathe, 21, -54 + breathe), Color(1.0, 0.86, 0.34))

			canvas.draw_rect(_xform_rect(-31, -30 + breathe, 9, 13, origin, scale_f), base_col.darkened(0.25))
			canvas.draw_rect(_xform_rect(22, -30 + breathe, 9, 13, origin, scale_f), base_col.darkened(0.25))
			var helm := _xform_rect(-13, -70 + breathe, 26, 20, origin, scale_f)
			canvas.draw_rect(helm, base_col.darkened(0.22))
			canvas.draw_rect(helm, outline, false, 2.2 * scale_f)
			canvas.draw_rect(_xform_rect(-10, -63 + breathe, 20, 8, origin, scale_f), Color(0.08, 0.04, 0.08))
			canvas.draw_rect(_xform_rect(-8, -61 + breathe, 6, 4, origin, scale_f), eye_col)
			canvas.draw_rect(_xform_rect(2, -61 + breathe, 6, 4, origin, scale_f), eye_col)
			canvas.draw_colored_polygon(_set_poly4(origin, scale_f, -12, -66 + breathe, -26, -80 + breathe, -17, -79 + breathe, -8, -70 + breathe), Color(0.95, 0.90, 0.80))
			canvas.draw_colored_polygon(_set_poly4(origin, scale_f, 12, -66 + breathe, 26, -80 + breathe, 17, -79 + breathe, 8, -70 + breathe), Color(0.95, 0.90, 0.80))

static func draw_boss(boss: Node2D) -> void:
	var anim_time: float = float(boss.get("_anim_time"))
	var boss_type: int = int(boss.get("boss_type"))
	var current_state: int = int(boss.get("current_state"))
	var puddles: Array = boss.get("_puddles")
	var is_spell_transition: bool = bool(boss.get("_is_spell_transition"))
	var hazard_pulse: float = float(boss.get("_hazard_pulse"))
	var current_attack_idx: int = int(boss.get("_current_attack_idx"))
	var attack_target_pos: Vector2 = boss.get("_attack_target_pos")
	var boss_texture: Texture2D = boss.get("_boss_texture")
	var barrier_active: bool = bool(boss.get("_barrier_active"))
	var is_covered: bool = bool(boss.get("_is_covered_and_vanished"))
	var is_transforming: bool = bool(boss.get("_is_transforming"))
	var rescued_students: Array = boss.get("rescued_attack_students")
	var is_esperanza_defenseless: bool = bool(boss.get("is_esperanza_defenseless"))
	var esperanza_timer: float = float(boss.get("esperanza_debuff_timer"))
	var max_hp_val: int = maxi(1, int(boss.get("max_hp")))
	var cur_hp_val: int = maxi(0, int(boss.get("current_hp")))
	var hp_ratio: float = clampf(float(cur_hp_val) / float(max_hp_val), 0.0, 1.0)
	var is_shattering: bool = bool(boss.get("is_shattering_at_one_hp"))
	var shatter_prog: float = clampf(float(boss.get("shatter_progress")), 0.0, 1.0)
	var crack_level: float = clampf(float(boss.get("visual_crack_level")), 0.0, 1.0)

	for pud in puddles:
		var local_puddle := boss.to_local(pud["pos"])
		var pulse := 0.40 + sin(anim_time * 5.0) * 0.12
		var p_col := Color(0.35, 0.22, 0.55, pulse)
		boss.draw_circle(local_puddle, pud["radius"], p_col)
		boss.draw_arc(local_puddle, pud["radius"], 0, TAU, 24, Color(0.75, 0.55, 0.95, 0.75), 2.0)

	var shadow_col := Color(0.05, 0.06, 0.10, 0.42)
	if boss_type == BossData.BossType.DESINTERES:
		boss.draw_rect(Rect2(-14, -4, 28, 8), shadow_col)
	else:
		boss.draw_rect(Rect2(-24, -6, 48, 12), shadow_col)
		boss.draw_rect(Rect2(-20, -10, 40, 20), shadow_col)

	var data: Dictionary = BossData.BOSS_DATA[boss_type]
	var base_col: Color = data["color"]
	var acc_col: Color = data["accent_color"]
	if is_shattering:
		var mono_v := 0.35 + 0.15 * sin(anim_time * 36.0)
		base_col = Color(mono_v, mono_v, mono_v)
		acc_col = Color(0.88, 0.88, 0.88)

	if hp_ratio <= 0.50 and cur_hp_val > 0 and not is_shattering:
		var pulse_50 := 36.0 + sin(anim_time * 8.0) * 5.0
		boss.draw_arc(Vector2(0, -28), pulse_50, anim_time * 2.2, anim_time * 2.2 + TAU, 28, Color(acc_col.r, acc_col.g, acc_col.b, 0.48), 2.0)

	if boss_type == BossData.BossType.BULLYING:
		var circle_ang := anim_time * 0.8
		var circle_col := Color(1.0, 0.88, 0.32, 0.35) if is_esperanza_defenseless else Color(1.0, 0.35, 0.60, 0.24 + sin(anim_time * 3.0) * 0.08)
		boss.draw_arc(Vector2(0, -6), 46.0, circle_ang, circle_ang + TAU, 32, circle_col, 2.2)
		boss.draw_arc(Vector2(0, -6), 38.0, -circle_ang, -circle_ang + TAU, 24, circle_col * 0.8, 1.5)

	if is_spell_transition:
		var dome_alpha := 0.45 + sin(anim_time * 12.0) * 0.20
		boss.draw_circle(Vector2(0, -28), 54.0, Color(1.0, 0.85, 0.3, dome_alpha * 0.3))
		boss.draw_arc(Vector2(0, -28), 54.0, 0, TAU, 32, Color(1.0, 0.95, 0.5, dome_alpha), 2.5)

	if current_state == 2:
		var pulse_alpha := 0.35 + sin(hazard_pulse) * 0.25
		var warn_col := Color(1.0, 0.25, 0.25, clampf(pulse_alpha, 0.15, 0.7))

		var is_radial: bool = (
			(boss_type == BossData.BossType.APATIA and current_attack_idx != 1)
			or (boss_type == BossData.BossType.INTOLERANCIA and current_attack_idx == 0)
			or (boss_type == BossData.BossType.CIBERACOSO and current_attack_idx == 1)
			or (boss_type == BossData.BossType.BULLYING)
			or (boss_type == BossData.BossType.DESINTERES)
		)

		if is_radial:
			var slam_r := 105.0 if boss_type != BossData.BossType.BULLYING else 124.0
			boss.draw_circle(Vector2.ZERO, slam_r, warn_col * Color(1, 1, 1, 0.45))
			boss.draw_arc(Vector2.ZERO, slam_r, 0, TAU, 32, Color(1.0, 0.95, 0.3, 0.85), 2.6)
		else:
			var local_target := boss.to_local(attack_target_pos)
			var to_target := local_target.normalized() * clampf(local_target.length(), 60.0, 240.0)
			boss.draw_line(Vector2.ZERO, to_target, warn_col, 18.0)
			boss.draw_line(Vector2.ZERO, to_target, Color(1.0, 0.9, 0.2, pulse_alpha * 0.8), 2.0)
			boss.draw_circle(to_target, 30.0, warn_col)
			boss.draw_arc(to_target, 30.0, 0, TAU, 16, Color(1.0, 1.0, 0.3, 0.8), 2.0)

	var breathe := sin(anim_time * 4.0) * 2.0
	if is_esperanza_defenseless:
		breathe = sin(anim_time * 12.0) * 1.2
	if boss_type == BossData.BossType.DESINTERES:
		if boss_texture != null:
			boss.draw_texture_rect(boss_texture, Rect2(-32, -68 + breathe, 64, 64), false)
		else:
			boss.draw_rect(Rect2(-12, -64 + breathe, 24, 18), Color(0.57, 0.60, 0.65))
			boss.draw_rect(Rect2(-8, -58 + breathe, 5, 4), Color.WHITE)
			boss.draw_rect(Rect2(3, -58 + breathe, 5, 4), Color.WHITE)
			boss.draw_rect(Rect2(-2, -44 + breathe, 4, 14), Color(0.47, 0.18, 0.22))
	else:
		draw_boss_silhouette(boss, boss_type, Vector2.ZERO, anim_time, base_col, acc_col, is_esperanza_defenseless, is_shattering, 1.0)

	if barrier_active or is_covered:
		for i in range(3):
			var ang := anim_time * 5.0 + float(i) * (TAU / 3.0)
			var shield_pos := Vector2(cos(ang), sin(ang) * 0.6) * 36.0 + Vector2(0, -26)
			boss.draw_circle(shield_pos, 7.0, Color(0.4, 0.85, 1.0, 0.85))
			boss.draw_arc(shield_pos, 7.0, 0, TAU, 12, Color.WHITE, 1.5)

	if is_esperanza_defenseless:
		var esp_r := 46.0 + sin(anim_time * 6.0) * 4.0
		boss.draw_circle(Vector2(0, -28), esp_r, Color(1.0, 0.90, 0.35, 0.16))
		boss.draw_arc(Vector2(0, -28), esp_r, anim_time * 1.8, anim_time * 1.8 + TAU, 36, Color(1.0, 0.92, 0.40, 0.92), 2.5)
		boss.draw_arc(Vector2(0, -28), esp_r * 0.72, -anim_time * 2.2, -anim_time * 2.2 + TAU, 24, Color(0.55, 0.96, 1.0, 0.75), 1.6)
		if esperanza_timer > 0.0:
			for i in range(4):
				var sa := anim_time * 3.0 + float(i) * (TAU / 4.0)
				var sp := Vector2(cos(sa) * 26.0, -78.0 + sin(sa) * 7.0)
				boss.draw_circle(sp, 3.2, Color(1.0, 0.95, 0.45))

	if is_transforming:
		var aura_r := 52.0 + sin(anim_time * 14.0) * 8.0
		boss.draw_circle(Vector2(0, -28), aura_r, Color(0.65, 0.15, 0.85, 0.28))
		boss.draw_arc(Vector2(0, -28), aura_r, 0, TAU, 36, Color(1.0, 0.35, 0.75, 0.85), 3.0)
		for ally in rescued_students:
			if is_instance_valid(ally):
				var from_pt := boss.to_local(ally.global_position + Vector2(0, -22))
				var ray_col: Color = ally.get_meta("color", Color(1.0, 0.92, 0.45))
				boss.draw_line(from_pt, Vector2(0, -28), ray_col, 3.0)
				boss.draw_line(from_pt, Vector2(0, -28), Color(1.0, 1.0, 1.0, 0.8), 1.2)

	if current_state == 5 and not is_esperanza_defenseless:
		for i in range(3):
			var star_ang := anim_time * 8.0 + float(i) * (TAU / 3.0)
			var star_pos := Vector2(cos(star_ang) * 16.0, -82.0 + sin(star_ang) * 5.0)
			boss.draw_circle(star_pos, 3.0, Color(1.0, 0.9, 0.2))

	if crack_level > 0.05 or hp_ratio <= 0.25 or is_shattering:
		var effective_crack := maxf(crack_level, (0.35 if hp_ratio <= 0.25 else 0.0) + shatter_prog * 0.65)
		_draw_fracture_cracks(boss, breathe, effective_crack, is_shattering)

static func _draw_fracture_cracks(boss: Node2D, breathe: float, crack_level: float, is_shattering: bool) -> void:
	var crack_col := Color(1.0, 1.0, 1.0, clampf(0.45 + crack_level * 0.55, 0.0, 1.0))
	var outline_col := Color(0.05, 0.05, 0.08, 0.9)
	var b_off := Vector2(0.0, breathe)
	var count := clampi(int(ceil(crack_level * float(FRACTURE_SEGMENTS.size()))), 1, FRACTURE_SEGMENTS.size())
	var line_w := 1.8 if is_shattering else 1.4
	for idx in range(count):
		var pts: Array = FRACTURE_SEGMENTS[idx]
		for j in range(pts.size() - 1):
			var p0: Vector2 = pts[j] + b_off
			var p1: Vector2 = pts[j + 1] + b_off
			boss.draw_line(p0, p1, outline_col, 3.2)
			boss.draw_line(p0, p1, crack_col, line_w)
