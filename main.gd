extends Node2D

const PAPER := Color("#fdfbf7")
const GRID := Color("#cde0f5")
const INK := Color("#1a3a8a")
const RED := Color("#d92626")
const GREEN := Color("#1e8449")
const SAVE_PATH := "user://begunoid.cfg"

var sfx: Node
var player: Node2D

var plats: Array = []
var spikes: Array[Vector2] = []
var springs: Array[Vector2] = []
var bars: Array[Vector2] = []

var gen_x := 670.0
var gen_y := 440.0
var cam_x := 0.0
var cam_y := 160.0
var zoom_val := 0.5
var best_m := 0
var swapped := false
var rec_done := false
var over := {}

var demo := true
var demo_t := 0.0
var demo_acts: Array = []
var hint_text := "Прыжок через шипы"

var key_l := 0.0
var key_r := 0.0
var key_s := false
var touch_l := 0.0
var touch_r := 0.0
var t0 := 0.0

var lbl_st: Label
var lbl_rec: Label
var ov_box: CenterContainer
var lbl_hint: Label
var btn_snd: Button
var btn_l: Button
var btn_r: Button
var btn_s: Button
var btn_j: Button

func _ready() -> void:
	sfx = preload("res://sfx.gd").new()
	add_child(sfx)
	player = preload("res://player.gd").new()
	add_child(player)
	_load_save()
	_build_hud()
	setup_demo()

func _load_save() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		best_m = cfg.get_value("save", "best_m", 0)
		sfx.muted = cfg.get_value("save", "muted", false)
		swapped = cfg.get_value("save", "swapped", false)

func _write_save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("save", "best_m", best_m)
	cfg.set_value("save", "muted", sfx.muted)
	cfg.set_value("save", "swapped", swapped)
	cfg.save(SAVE_PATH)
func _make_btn(txt: String, font_sz: int, border_alpha := 0.55, text_alpha := 0.85, radius := 8) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", font_sz)
	b.add_theme_color_override("font_color", Color(INK, text_alpha))
	b.add_theme_color_override("font_hover_color", Color(INK, 1.0))
	b.add_theme_color_override("font_pressed_color", Color(INK, 1.0))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.border_color = Color(INK, border_alpha)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	var sb_p := sb.duplicate()
	sb_p.border_color = Color(INK, 0.9)
	b.add_theme_stylebox_override("pressed", sb_p)
	return b

func _build_hud() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)

	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 48; top.offset_right = -48; top.offset_top = 36; top.offset_bottom = 160
	cl.add_child(top)

	lbl_st = Label.new()
	lbl_st.text = "0 м"
	lbl_st.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_st.add_theme_font_size_override("font_size", 76)
	lbl_st.add_theme_color_override("font_color", INK)
	top.add_child(lbl_st)

	var mid := HBoxContainer.new()
	mid.add_theme_constant_override("separation", 24)
	top.add_child(mid)

	btn_snd = _make_btn("🔇" if sfx.muted else "🔊", 56, 0.55, 0.85, 24)
	btn_snd.custom_minimum_size = Vector2(120, 110)
	btn_snd.pressed.connect(func():
		sfx.muted = not sfx.muted
		btn_snd.text = "🔇" if sfx.muted else "🔊"
		_write_save()
		if not sfx.muted: sfx.tone(440.0, 660.0, 0.09, 0.12)
	)
	mid.add_child(btn_snd)

	var btn_swp := _make_btn("⇄", 56, 0.55, 0.85, 24)
	btn_swp.custom_minimum_size = Vector2(120, 110)
	btn_swp.pressed.connect(func():
		swapped = not swapped
		_write_save()
		_apply_btns()
	)
	mid.add_child(btn_swp)

	lbl_rec = Label.new()
	lbl_rec.text = "Рекорд: %d м" % best_m
	lbl_rec.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_rec.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_rec.add_theme_font_size_override("font_size", 76)
	lbl_rec.add_theme_color_override("font_color", INK)
	top.add_child(lbl_rec)

	ov_box = CenterContainer.new()
	ov_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	ov_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(ov_box)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 28)
	ov_box.add_child(vb)

	var title := Label.new()
	title.text = "Бегуноид"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 140)
	title.add_theme_color_override("font_color", INK)
	vb.add_child(title)

	lbl_hint = Label.new()
	lbl_hint.text = hint_text
	lbl_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_hint.add_theme_font_size_override("font_size", 64)
	lbl_hint.add_theme_color_override("font_color", RED)
	vb.add_child(lbl_hint)

	var play_btn := _make_btn("▶ Играть", 76, 0.85, 1.0, 36)
	play_btn.custom_minimum_size = Vector2(460, 150)
	play_btn.pressed.connect(start_game)
	vb.add_child(play_btn)

	btn_l = _make_btn("◀", 88, 0.45, 0.65, 42)
	btn_r = _make_btn("▶", 88, 0.45, 0.65, 42)
	btn_s = _make_btn("▼", 88, 0.45, 0.65, 42)
	btn_j = _make_btn("▲", 88, 0.45, 0.65, 42)
	for b in [btn_l, btn_r, btn_s, btn_j]:
		b.custom_minimum_size = Vector2(264, 264)
		cl.add_child(b)

	btn_l.button_down.connect(func(): if demo: start_game() else: touch_l = 1.0)
	btn_l.button_up.connect(func(): touch_l = 0.0)
	btn_r.button_down.connect(func(): if demo: start_game() else: touch_r = 1.0)
	btn_r.button_up.connect(func(): touch_r = 0.0)
	btn_j.button_down.connect(func():
		if demo: start_game(); return
		if not over.is_empty(): init_game(); return
		player.jump(sfx)
	)
	btn_s.button_down.connect(func():
		if demo: start_game(); return
		if not over.is_empty(): init_game(); return
		key_s = true; player.slide(sfx)
	)
	btn_s.button_up.connect(func(): key_s = false)
	_apply_btns()

func _apply_btns() -> void:
	var pos_list := [btn_s, btn_j, btn_l, btn_r] if swapped else [btn_l, btn_r, btn_s, btn_j]
	var offsets := [70.0, 360.0, -624.0, -334.0]
	for i in range(4):
		var b: Button = pos_list[i]
		var left_side := i < 2
		b.set_anchors_preset(Control.PRESET_BOTTOM_LEFT if left_side else Control.PRESET_BOTTOM_RIGHT)
		b.offset_top = -314.0
		b.offset_bottom = -50.0
		b.offset_left = offsets[i]
		b.offset_right = offsets[i] + 264.0

func start_game() -> void:
	if not demo:
		return
	demo = false
	ov_box.visible = false
	key_l = 0.0; key_r = 0.0; key_s = false; touch_l = 0.0; touch_r = 0.0
	init_game()
	sfx.tone(330.0, 523.0, 0.12, 0.14)

func setup_demo() -> void:
	t0 = 0.0; demo_t = 0.0; over = {}; rec_done = false
	player.reset_state(Vector2(90.0, 404.0), true)
	cam_y = 160.0
	plats = [
		{x = 320.0, y = 450.0, w = 620.0, type = "norm", ft = 0.0, gone = false},
		{x = 1080.0, y = 450.0, w = 520.0, type = "norm", ft = 0.0, gone = false},
		{x = 1550.0, y = 345.0, w = 260.0, type = "norm", ft = 0.0, gone = false},
		{x = 1860.0, y = 345.0, w = 210.0, type = "frag", ft = 0.0, gone = false},
		{x = 2260.0, y = 250.0, w = 420.0, type = "norm", ft = 0.0, gone = false}
	]
	spikes = [Vector2(340.0, 434.0)]
	bars = [Vector2(1140.0, 404.0)]
	springs = [Vector2(1930.0, 329.0)]
	key_l = 0.0; key_r = 1.0; key_s = false
	hint_text = "Прыжок через шипы"
	if lbl_hint: lbl_hint.text = hint_text
	demo_acts = [
		{t = 0.42, done = false, fn = func(): hint_text = "Прыжок через шипы"; lbl_hint.text = hint_text; player.jump(sfx)},
		{t = 1.25, done = false, fn = func(): hint_text = "Двойной прыжок с сальто"; lbl_hint.text = hint_text; player.jump(sfx)},
		{t = 1.66, done = false, fn = func(): player.jump(sfx)},
		{t = 2.12, done = false, fn = func(): hint_text = "Быстрое приземление и подкат"; lbl_hint.text = hint_text; key_s = true; player.slide(sfx)},
		{t = 3.18, done = false, fn = func(): key_s = false; hint_text = "Этажи и зацеп за уступ"; lbl_hint.text = hint_text; player.jump(sfx)},
		{t = 3.56, done = false, fn = func(): player.jump(sfx)},
		{t = 4.45, done = false, fn = func(): hint_text = "Хрупкая платформа и пружина"; lbl_hint.text = hint_text},
		{t = 6.15, done = false, fn = func(): setup_demo()}
	]

func init_game() -> void:
	if demo:
		setup_demo()
		return
	t0 = 0.0; over = {}; rec_done = false
	player.reset_state(Vector2(90.0, 350.0), false)
	cam_y = 160.0
	plats = [{x = 340.0, y = 450.0, w = 660.0, type = "norm", ft = 0.0, gone = false}]
	spikes.clear(); springs.clear(); bars.clear()
	gen_x = 670.0; gen_y = 440.0
	for _i in range(12):
		spawn_chunk()

func _add_details(cx: float, cy: float, w: float) -> void:
	if w >= 680.0:
		var o1 := roundf(w * 0.23)
		if randf() < 0.55:
			bars.append(Vector2(cx - o1, cy - 46.0))
			spikes.append(Vector2(cx + o1, cy - 16.0))
		else:
			spikes.append(Vector2(cx - o1, cy - 16.0))
			bars.append(Vector2(cx + o1, cy - 46.0))
	elif w >= 460.0:
		if randf() < 0.52:
			bars.append(Vector2(cx, cy - 46.0))
		else:
			spikes.append(Vector2(cx, cy - 16.0))
	elif w >= 320.0 and randf() < 0.65:
		spikes.append(Vector2(cx, cy - 16.0))

func spawn_chunk() -> void:
	var mode := randf()
	if mode < 0.34:
		var w_low := roundf(randf_range(620.0, 940.0))
		var gap := roundf(randf_range(95.0, 150.0))
		gen_y = clampf(gen_y + randf_range(-45.0, 50.0), 230.0, 460.0)
		var cx := gen_x + gap + w_low * 0.5
		plats.append({x = cx, y = gen_y, w = w_low, type = "norm", ft = 0.0, gone = false})
		_add_details(cx, gen_y, w_low)

		var step_h := roundf(randf_range(98.0, 130.0))
		var w_top := roundf(w_low * randf_range(0.42, 0.66))
		var top_x := cx + randf_range(-0.35, 0.65) * (w_low * 0.22)
		var top_y := gen_y - step_h
		var top_frag := w_top < 320.0 and randf() < 0.28
		plats.append({x = top_x, y = top_y, w = w_top, type = "frag" if top_frag else "norm", ft = 0.0, gone = false})
		if not top_frag and w_top >= 340.0 and randf() < 0.45:
			bars.append(Vector2(top_x, top_y - 46.0))
		if not top_frag and randf() < 0.32:
			springs.append(Vector2(top_x + w_top * 0.5 - 28.0, top_y - 16.0))
			gen_y = maxf(180.0, top_y - 120.0)
		elif randf() < 0.45:
			gen_y = top_y
		gen_x = cx + w_low * 0.5
	elif mode < 0.62:
		var steps := 2 + (1 if randf() < 0.45 else 0)
		var up := true if gen_y > 290.0 else (false if gen_y < 210.0 else randf() < 0.55)
		for s in range(steps):
			var sw := roundf(randf_range(240.0, 410.0))
			var sgap := roundf(randf_range(80.0, 125.0))
			gen_y = clampf(gen_y + (-1.0 if up else 1.0) * roundf(randf_range(62.0, 96.0)), 175.0, 460.0)
			var sx := gen_x + sgap + sw * 0.5
			var is_frag := s > 0 and sw < 300.0 and randf() < 0.3
			plats.append({x = sx, y = gen_y, w = sw, type = "frag" if is_frag else "norm", ft = 0.0, gone = false})
			if not is_frag and sw >= 340.0 and randf() < 0.5:
				spikes.append(Vector2(sx, gen_y - 16.0))
			gen_x = sx + sw * 0.5
	else:
		var w := roundf(randf_range(460.0, 940.0))
		var gap := roundf(randf_range(105.0, 170.0))
		var is_spring := w < 560.0 and randf() < 0.22
		gen_y = clampf(gen_y + (80.0 if is_spring else randf_range(-58.0, 58.0)), 185.0, 460.0)
		var cx := gen_x + gap + w * 0.5
		plats.append({x = cx, y = gen_y, w = w, type = "norm", ft = 0.0, gone = false})
		if is_spring:
			springs.append(Vector2(cx + w * 0.5 - 30.0, gen_y - 16.0))
			gen_y = maxf(175.0, gen_y - 140.0)
		else:
			_add_details(cx, gen_y, w)
		gen_x = cx + w * 0.5

func die_at(pos: Vector2) -> void:
	if demo:
		setup_demo()
		return
	if not over.is_empty():
		return
	sfx.die()
	var is_rec: bool = player.meters > best_m and player.meters > 0
	if is_rec:
		best_m = player.meters
		_write_save()
	over = {t = 0.0, pos = pos, rec = is_rec}

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if demo and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_RIGHT, KEY_D, KEY_UP, KEY_W]:
			start_game()
			return
		if not over.is_empty() and event.keycode in [KEY_SPACE, KEY_ENTER]:
			init_game()
			return
		if event.keycode in [KEY_SPACE, KEY_UP, KEY_W]:
			player.jump(sfx)
		elif event.keycode in [KEY_DOWN, KEY_S]:
			key_s = true
			player.slide(sfx)
	if event is InputEventKey and not event.pressed:
		if event.keycode in [KEY_DOWN, KEY_S]:
			key_s = false
func _process(raw_dt: float) -> void:
	var dt := minf(0.05, raw_dt) * (0.5 if demo else 1.0)
	t0 += dt

	if not over.is_empty() and not demo:
		over.t += dt
		if over.t > 0.85:
			init_game()
	else:
		if demo:
			demo_t += dt
			for a in demo_acts:
				if not a.done and demo_t >= a.t:
					a.done = true
					a.fn.call()
					if demo_t == 0.0:
						break
		else:
			key_l = 1.0 if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A) else touch_l
			key_r = 1.0 if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D) else touch_r
			while gen_x < player.world_pos.x + 2800.0:
				spawn_chunk()
			while plats.size() > 45 and plats[0].x + plats[0].w * 0.5 < player.world_pos.x - 1200.0:
				plats.pop_front()
			while not spikes.is_empty() and spikes[0].x < player.world_pos.x - 1200.0:
				spikes.pop_front()
			while not springs.is_empty() and springs[0].x < player.world_pos.x - 1200.0:
				springs.pop_front()
			while not bars.is_empty() and bars[0].x < player.world_pos.x - 1200.0:
				bars.pop_front()

		for pl in plats:
			if pl.type == "frag" and pl.ft > 0.0:
				pl.ft += dt
				if pl.ft > 0.65:
					pl.gone = true

		player.step_physics(dt, key_r - key_l, key_s, plats, sfx)

		if not demo:
			player.meters = maxi(player.meters, int(floor((player.world_pos.x - 90.0) / 32.0)))
			if not rec_done and best_m > 0 and player.meters > best_m:
				rec_done = true
				sfx.record()

		for s in springs:
			if absf(player.world_pos.x - s.x) < 26.0 and absf(player.world_pos.y + 20.0 - s.y) < 24.0:
				player.grab_plat = {}
				player.grab_t = 0.0
				player.slide_t = 0.0
				player.slide_buf = 0.0
				player.fast_drop = false
				player.vy = -720.0
				player.jumps = 1
				player.spin = true
				player.spin_ang = 0.0
				sfx.spring()
		for s in spikes:
			if absf(player.world_pos.x - s.x) < 30.0 and absf(player.world_pos.y + 20.0 - s.y) < 18.0:
				die_at(s)
				break
		var top_y: float = player.world_pos.y + 12.0 if player.slide_t > 0.0 else player.world_pos.y - 32.0
		for b in bars:
			if absf(player.world_pos.x - b.x) < 38.0 and top_y < b.y + 10.0 and player.world_pos.y + 36.0 > b.y - 10.0:
				die_at(b)
				break
		if over.is_empty() and player.world_pos.y > 900.0:
			die_at(player.world_pos)

	lbl_st.text = "%d м" % player.meters
	lbl_rec.text = "Рекорд: %d м" % maxi(best_m, player.meters)

	var vp := get_viewport_rect().size
	var z := clampf((vp.x / 640.0) * zoom_val, 0.4, 2.6)
	cam_x = player.world_pos.x - vp.x / z * 0.4
	var target_y := minf(280.0, player.world_pos.y - vp.y / z * 0.44)
	cam_y += (target_y - cam_y) * minf(1.0, dt * (7.5 if (player.on_floor or not player.grab_plat.is_empty()) else 3.8))

	player.scale = Vector2(z * player.dir, z)
	player.position = (player.world_pos - Vector2(cam_x, cam_y)) * z
	queue_redraw()

func _wbl(s: float) -> float:
	return sin(s * 12.98 + floorf(t0 * 5.0) * 78.23) * 0.2

func _draw() -> void:
	var vp := get_viewport_rect().size
	var z := clampf((vp.x / 640.0) * zoom_val, 0.4, 2.6)
	draw_rect(Rect2(Vector2.ZERO, vp), PAPER, true)

	var st := 32.0 * z
	var gx := fposmod(-cam_x * z, st)
	while gx < vp.x:
		draw_line(Vector2(gx, 0.0), Vector2(gx, vp.y), GRID, 1.0)
		gx += st
	var gy := fposmod(-cam_y * z, st)
	while gy < vp.y:
		draw_line(Vector2(0.0, gy), Vector2(vp.x, gy), GRID, 1.0)
		gy += st

	draw_set_transform(Vector2(-cam_x * z, -cam_y * z), 0.0, Vector2(z, z))
	for i in range(plats.size()):
		var b: Dictionary = plats[i]
		if b.gone:
			continue
		var col := INK
		if b.type == "frag" and b.ft > 0.0:
			col.a = maxf(0.2, 1.0 - b.ft * 1.3)
		var p1 := Vector2(b.x - b.w * 0.5 + _wbl(i), b.y - 8.0 + _wbl(i + 1))
		var p2 := Vector2(b.x + b.w * 0.5 + _wbl(i + 2), b.y - 8.0 + _wbl(i + 3))
		if b.type == "frag":
			draw_dashed_line(p1, p2, col, 4.0, 10.0)
		else:
			draw_line(p1, p2, col, 4.0, true)

	for i in range(springs.size()):
		var s := springs[i]
		draw_rect(Rect2(s.x - 14.0 + _wbl(i + 4), s.y - 6.0 + _wbl(i + 5), 28.0, 14.0), GREEN, false, 3.0)

	for i in range(spikes.size()):
		var s := spikes[i]
		var pts := PackedVector2Array()
		var offsets := [-24.0, -12.0, 0.0, 12.0, 24.0]
		for k in range(5):
			pts.append(Vector2(s.x + offsets[k] + _wbl(i + k), s.y + (-10.0 if k % 2 == 1 else 8.0) + _wbl(i + k + 9)))
		draw_polyline(pts, RED, 3.5, true)

	for i in range(bars.size()):
		var b := bars[i]
		draw_line(Vector2(b.x - 36.0 + _wbl(i), b.y + _wbl(i + 1)), Vector2(b.x + 36.0 + _wbl(i + 2), b.y + _wbl(i + 3)), RED, 5.0, true)

	if not over.is_empty() and not demo:
		var ang: float = minf(1.0, over.t * 5.0) * PI * 2.15
		draw_arc(over.pos, 38.0, 0.0, ang, 32, RED, 3.5, true)
