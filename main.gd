extends Node2D

const PEN_COLOR := Color("#1a3a8a")
const SAVE_PATH := "user://begunoid_records.cfg"

var score_label: Label
var time_label: Label
var swap_controls: bool = false
var current_level: int = 1
var level_timer: float = 0.0
var is_running: bool = false

func _ready() -> void:
	show_menu()

func _process(delta: float) -> void:
	if is_running and is_instance_valid(time_label):
		level_timer += delta
		time_label.text = "Время: %.1f с" % level_timer

func show_menu() -> void:
	_clear()
	is_running = false
	var ui := CanvasLayer.new()
	add_child(ui)
	
	var bg := Control.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.draw.connect(func(): NotebookLevel.draw_sheet(bg, Vector2(2400, 1400)))
	ui.add_child(bg)
	
	var title := Label.new()
	title.text = "БЕГУНОИД"
	title.position = Vector2(455, 55)
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", PEN_COLOR)
	ui.add_child(title)

	var sub := Label.new()
	sub.text = "Спасись от красной двойки! Выбери главу тетради:"
	sub.position = Vector2(345, 135)
	sub.add_theme_font_size_override("font_size", 24)
	sub.add_theme_color_override("font_color", PEN_COLOR)
	ui.add_child(sub)
	
	var names := ["1. Арифметика", "2. Геометрия", "3. Физика (Луна)", "4. Контрольная"]
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	
	for i in range(4):
		var lvl_idx := i + 1
		var col_x := 220 + (i % 2) * 440
		var row_y := 195 + (i / 2) * 145
		
		var lvl_btn := Button.new()
		lvl_btn.text = " " + names[i] + " "
		lvl_btn.position = Vector2(col_x, row_y)
		lvl_btn.custom_minimum_size = Vector2(380, 56)
		lvl_btn.add_theme_font_size_override("font_size", 28)
		_style_btn(lvl_btn)
		lvl_btn.pressed.connect(func(): start_game(lvl_idx))
		ui.add_child(lvl_btn)
		
		var best_stars: int = cfg.get_value("lvl_%d" % lvl_idx, "stars", -1)
		var max_stars: int = cfg.get_value("lvl_%d" % lvl_idx, "total", 0)
		var best_time: float = cfg.get_value("lvl_%d" % lvl_idx, "time", 0.0)
		
		var rec := Label.new()
		if best_stars >= 0:
			rec.text = "Рекорд: %d/%d зв. | %.1f с" % [best_stars, max_stars, best_time]
		else:
			rec.text = "Рекорд: ещё не пройден"
		rec.position = Vector2(col_x + 35, row_y + 64)
		rec.add_theme_font_size_override("font_size", 20)
		rec.add_theme_color_override("font_color", Color(0.1, 0.23, 0.54, 0.85))
		ui.add_child(rec)
	
	var swap_btn := Button.new()
	swap_btn.text = " Кнопки: Наоборот " if swap_controls else " Кнопки: Обычные "
	swap_btn.position = Vector2(465, 515)
	swap_btn.add_theme_font_size_override("font_size", 30)
	_style_btn(swap_btn)
	swap_btn.pressed.connect(func():
		swap_controls = !swap_controls
		swap_btn.text = " Кнопки: Наоборот " if swap_controls else " Кнопки: Обычные "
	)
	ui.add_child(swap_btn)
func start_game(lvl: int) -> void:
	_clear()
	current_level = lvl
	level_timer = 0.0
	is_running = true
	
	var level := NotebookLevel.new()
	level.level_num = lvl
	add_child(level)
	
	var hud := CanvasLayer.new()
	add_child(hud)
	
	score_label = Label.new()
	score_label.text = "Глава %d | Звёзды: 0 / %d" % [lvl, level.total_stars]
	score_label.position = Vector2(35, 25)
	score_label.add_theme_font_size_override("font_size", 30)
	score_label.add_theme_color_override("font_color", PEN_COLOR)
	hud.add_child(score_label)
	
	time_label = Label.new()
	time_label.text = "Время: 0.0 с"
	time_label.position = Vector2(540, 25)
	time_label.add_theme_font_size_override("font_size", 30)
	time_label.add_theme_color_override("font_color", PEN_COLOR)
	hud.add_child(time_label)
	
	var menu_btn := Button.new()
	menu_btn.text = " Меню "
	menu_btn.position = Vector2(1110, 20)
	menu_btn.add_theme_font_size_override("font_size", 28)
	_style_btn(menu_btn)
	menu_btn.pressed.connect(show_menu)
	hud.add_child(menu_btn)
	
	if swap_controls:
		_touch_btn(hud, Vector2(140, 580), "jump", "up")
		_touch_btn(hud, Vector2(970, 580), "move_left", "left")
		_touch_btn(hud, Vector2(1155, 580), "move_right", "right")
	else:
		_touch_btn(hud, Vector2(125, 580), "move_left", "left")
		_touch_btn(hud, Vector2(310, 580), "move_right", "right")
		_touch_btn(hud, Vector2(1140, 580), "jump", "up")
	
	level.star_collected.connect(func(c, t):
		RetroSFX.play(self, "star")
		score_label.text = "Глава %d | Звёзды: %d / %d" % [current_level, c, t]
	)
	level.level_failed.connect(func():
		is_running = false
		RetroSFX.play(self, "die")
		call_deferred("start_game", current_level)
	)
	level.level_won.connect(func(c, t):
		is_running = false
		RetroSFX.play(self, "win")
		_save_record(current_level, c, t, level_timer)
		score_label.text = "ГЛАВА ПРОЙДЕНА! %d/%d за %.1f с" % [c, t, level_timer]
		await get_tree().create_timer(1.8).timeout
		if current_level < 4:
			start_game(current_level + 1)
		else:
			show_menu()
	)

func _save_record(lvl: int, stars: int, total: int, time_sec: float) -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	var key := "lvl_%d" % lvl
	var old_stars: int = cfg.get_value(key, "stars", -1)
	var old_time: float = cfg.get_value(key, "time", 9999.0)
	if stars > old_stars or (stars == old_stars and time_sec < old_time):
		cfg.set_value(key, "stars", stars)
		cfg.set_value(key, "total", total)
		cfg.set_value(key, "time", time_sec)
		cfg.save(SAVE_PATH)

func _touch_btn(parent: Node, pos: Vector2, action: String, dir: String) -> void:
	var btn := TouchScreenButton.new()
	btn.position = pos
	btn.action = action
	var sh := CircleShape2D.new()
	sh.radius = 75.0
	btn.shape = sh
	var c := Color(0.1, 0.23, 0.54, 0.72)
	btn.draw.connect(func():
		btn.draw_arc(Vector2.ZERO, 68.0, 0, TAU, 32, c, 3.5, false)
		if dir == "left":
			btn.draw_line(Vector2(16, -20), Vector2(-16, 0), c, 3.5, false)
			btn.draw_line(Vector2(-16, 0), Vector2(16, 20), c, 3.5, false)
		elif dir == "right":
			btn.draw_line(Vector2(-16, -20), Vector2(16, 0), c, 3.5, false)
			btn.draw_line(Vector2(16, 0), Vector2(-16, 20), c, 3.5, false)
		elif dir == "up":
			btn.draw_line(Vector2(-20, 14), Vector2(0, -18), c, 3.5, false)
			btn.draw_line(Vector2(0, -18), Vector2(20, 14), c, 3.5, false)
	)
	parent.add_child(btn)

func _style_btn(btn: Button) -> void:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.93, 0.96, 1.0, 0.65)
	st.border_color = PEN_COLOR
	st.anti_aliasing = false
	st.set_border_width_all(3)
	st.set_corner_radius_all(8)
	st.set_content_margin_all(12)
	var pr := st.duplicate()
	pr.bg_color = Color(0.82, 0.89, 0.98, 0.9)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", st)
	btn.add_theme_stylebox_override("pressed", pr)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_color_override("font_color", PEN_COLOR)
	btn.add_theme_color_override("font_hover_color", PEN_COLOR)
	btn.add_theme_color_override("font_pressed_color", Color("#0f2459"))

func _clear() -> void:
	for child in get_children():
		if not (child is AudioStreamPlayer):
			child.queue_free()
