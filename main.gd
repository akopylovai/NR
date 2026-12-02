extends Node2D

const PEN_COLOR := Color("#1a3a8a")
var score_label: Label
var swap_controls: bool = false

func _ready() -> void:
	show_menu()

func show_menu() -> void:
	_clear()
	var ui := CanvasLayer.new()
	add_child(ui)
	
	var bg := Control.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.draw.connect(func(): NotebookLevel.draw_sheet(bg, Vector2(2400, 1400)))
	ui.add_child(bg)
	
	var title := Label.new()
	title.text = "ТЕТРАДНЫЙ БЕГУН"
	title.position = Vector2(340, 140)
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", PEN_COLOR)
	ui.add_child(title)
	
	var play_btn := Button.new()
	play_btn.text = "  ИГРАТЬ  "
	play_btn.position = Vector2(510, 300)
	play_btn.add_theme_font_size_override("font_size", 44)
	_style_btn(play_btn)
	play_btn.pressed.connect(start_game)
	ui.add_child(play_btn)
	
	var swap_btn := Button.new()
	swap_btn.text = " Кнопки: Наоборот " if swap_controls else " Кнопки: Обычные "
	swap_btn.position = Vector2(465, 430)
	swap_btn.add_theme_font_size_override("font_size", 32)
	_style_btn(swap_btn)
	swap_btn.pressed.connect(func():
		swap_controls = !swap_controls
		swap_btn.text = " Кнопки: Наоборот " if swap_controls else " Кнопки: Обычные "
	)
	ui.add_child(swap_btn)

func start_game() -> void:
	_clear()
	var level := NotebookLevel.new()
	add_child(level)
	
	var hud := CanvasLayer.new()
	add_child(hud)
	
	score_label = Label.new()
	score_label.text = "Звёзды: 0 / %d" % level.total_stars
	score_label.position = Vector2(40, 30)
	score_label.add_theme_font_size_override("font_size", 32)
	score_label.add_theme_color_override("font_color", PEN_COLOR)
	hud.add_child(score_label)
	
	var menu_btn := Button.new()
	menu_btn.text = " Меню "
	menu_btn.position = Vector2(1110, 25)
	menu_btn.add_theme_font_size_override("font_size", 28)
	_style_btn(menu_btn)
	menu_btn.pressed.connect(show_menu)
	hud.add_child(menu_btn)
	
	if swap_controls:
		_touch_btn(hud, Vector2(130, 600), "jump", "up")
		_touch_btn(hud, Vector2(1020, 600), "move_left", "left")
		_touch_btn(hud, Vector2(1170, 600), "move_right", "right")
	else:
		_touch_btn(hud, Vector2(110, 600), "move_left", "left")
		_touch_btn(hud, Vector2(260, 600), "move_right", "right")
		_touch_btn(hud, Vector2(1150, 600), "jump", "up")
	
	level.star_collected.connect(func(c, t):
		RetroSFX.play(self, "star")
		score_label.text = "Звёзды: %d / %d" % [c, t]
	)
	level.level_failed.connect(func():
		RetroSFX.play(self, "die")
		call_deferred("start_game")
	)
	level.level_won.connect(func(c, t):
		RetroSFX.play(self, "win")
		score_label.text = "ПОБЕДА! Звёзды: %d / %d" % [c, t]
		await get_tree().create_timer(1.8).timeout
		show_menu()
	)


func _touch_btn(parent: Node, pos: Vector2, action: String, dir: String) -> void:
	var btn := TouchScreenButton.new()
	btn.position = pos
	btn.action = action
	var sh := CircleShape2D.new()
	sh.radius = 55.0
	btn.shape = sh
	var c := Color(0.1, 0.23, 0.54, 0.7)
	btn.draw.connect(func():
		btn.draw_arc(Vector2.ZERO, 50.0, 0, TAU, 32, c, 3.0, false)
		if dir == "left":
			btn.draw_line(Vector2(12, -15), Vector2(-12, 0), c, 3.0, false)
			btn.draw_line(Vector2(-12, 0), Vector2(12, 15), c, 3.0, false)
		elif dir == "right":
			btn.draw_line(Vector2(-12, -15), Vector2(12, 0), c, 3.0, false)
			btn.draw_line(Vector2(12, 0), Vector2(-12, 15), c, 3.0, false)
		elif dir == "up":
			btn.draw_line(Vector2(-15, 10), Vector2(0, -14), c, 3.0, false)
			btn.draw_line(Vector2(0, -14), Vector2(15, 10), c, 3.0, false)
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
