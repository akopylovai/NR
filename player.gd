class_name StickmanPlayer
extends CharacterBody2D

const SPEED := 390.0
const JUMP_VELOCITY := -420.0
const PEN_COLOR := Color("#1a3a8a")

var visuals: Node2D
var body_line: Line2D
var leg_l: Line2D
var leg_r: Line2D
var arm_l: Line2D
var arm_r: Line2D

var anim_time: float = 0.0
var was_on_floor: bool = true
var land_squash: float = 0.0
var jumps_left: int = 2
var is_flipping: bool = false
var flip_progress: float = 0.0
var gravity_scale: float = 1.0

func _ready() -> void:
	var col := CollisionShape2D.new()
	var shape := CapsuleShape2D.new()
	shape.radius = 11.0
	shape.height = 76.0
	col.shape = shape
	add_child(col)
	
	var cam := Camera2D.new()
	cam.zoom = Vector2(2.0, 2.0)
	cam.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	add_child(cam)
	cam.make_current()
	
	visuals = Node2D.new()
	visuals.draw.connect(func():
		visuals.draw_arc(Vector2(0, -27), 9.0, 0, TAU, 24, PEN_COLOR, 4.0, false)
	)
	add_child(visuals)
	
	body_line = _make_line()
	leg_l = _make_line()
	leg_r = _make_line()
	arm_l = _make_line()
	arm_r = _make_line()
	for l in [body_line, leg_l, leg_r, arm_l, arm_r]:
		visuals.add_child(l)

func bounce(force: float) -> void:
	velocity.y = force
	jumps_left = 1
	is_flipping = true
	flip_progress = 0.0
	RetroSFX.play(self, "double_jump")

func _make_line() -> Line2D:
	var line := Line2D.new()
	line.width = 4.0
	line.default_color = PEN_COLOR
	line.antialiased = false
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	return line

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * gravity_scale * delta
	else:
		jumps_left = 2
		is_flipping = false
		flip_progress = 0.0

	if is_on_floor() and not was_on_floor:
		land_squash = 6.0
	was_on_floor = is_on_floor()
	land_squash = lerp(land_squash, 0.0, 10.0 * delta)

	if Input.is_action_just_pressed("jump") and jumps_left > 0:
		velocity.y = JUMP_VELOCITY
		jumps_left -= 1
		if jumps_left == 0:
			is_flipping = true
			flip_progress = 0.0
			RetroSFX.play(self, "double_jump")
		else:
			RetroSFX.play(self, "jump")

	var dir := Input.get_axis("move_left", "move_right")
	if dir != 0:
		velocity.x = dir * SPEED
		visuals.scale.x = sign(dir)
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)

	move_and_slide()
	_animate(delta, dir)

func _animate(delta: float, dir: float) -> void:
	var hip_y := 8.0 + land_squash
	var sh_y := -12.0 + land_squash * 0.7
	body_line.points = PackedVector2Array([Vector2(0, -18.0 + land_squash * 0.8), Vector2(0, hip_y)])

	if is_flipping:
		flip_progress += delta * 2.6
		if flip_progress >= 1.0:
			is_flipping = false
			visuals.rotation = 0.0
		else:
			visuals.rotation = flip_progress * TAU * visuals.scale.x
			leg_l.points = PackedVector2Array([Vector2(0, hip_y), Vector2(10, 14), Vector2(2, 24)])
			leg_r.points = PackedVector2Array([Vector2(0, hip_y), Vector2(12, 12), Vector2(4, 22)])
			arm_l.points = PackedVector2Array([Vector2(0, sh_y), Vector2(7, -8), Vector2(9, 4)])
			arm_r.points = PackedVector2Array([Vector2(0, sh_y), Vector2(9, -8), Vector2(11, 4)])
			return

	if not is_on_floor():
		leg_l.points = PackedVector2Array([Vector2(0, hip_y), Vector2(4, 21), Vector2(-6, 33)])
		leg_r.points = PackedVector2Array([Vector2(0, hip_y), Vector2(12, 18), Vector2(7, 31)])
		arm_l.points = PackedVector2Array([Vector2(0, sh_y), Vector2(-9, -16), Vector2(-14, -22)])
		arm_r.points = PackedVector2Array([Vector2(0, sh_y), Vector2(9, -16), Vector2(14, -24)])
		visuals.rotation = lerp(visuals.rotation, 0.1 * visuals.scale.x, 12 * delta)
	elif dir != 0:
		anim_time += delta * 15.0
		var s1 := sin(anim_time)
		var c1 := cos(anim_time)
		var s2 := sin(anim_time + PI)
		var c2 := cos(anim_time + PI)
		leg_l.points = PackedVector2Array([Vector2(0, hip_y), Vector2(s1 * 9 + 4, 23 - max(0.0, c1) * 4), Vector2(s1 * 14 - max(0.0, c1) * 4, 38 - max(0.0, c1) * 6)])
		leg_r.points = PackedVector2Array([Vector2(0, hip_y), Vector2(s2 * 9 + 4, 23 - max(0.0, c2) * 4), Vector2(s2 * 14 - max(0.0, c2) * 4, 38 - max(0.0, c2) * 6)])
		arm_l.points = PackedVector2Array([Vector2(0, sh_y), Vector2(s2 * 7 - 2, -2), Vector2(s2 * 11 + 3, 4)])
		arm_r.points = PackedVector2Array([Vector2(0, sh_y), Vector2(s1 * 7 - 2, -2), Vector2(s1 * 11 + 3, 4)])
		visuals.rotation = lerp(visuals.rotation, 0.15 * visuals.scale.x, 12 * delta)
	else:
		anim_time += delta * 3.5
		var br := sin(anim_time) * 1.5
		var sq: float = land_squash + max(0.0, br * 0.4)
		body_line.points = PackedVector2Array([Vector2(0, -18.0 + sq), Vector2(0, 8.0 + sq)])
		leg_l.points = PackedVector2Array([Vector2(0, 8 + sq), Vector2(-2 - sq * 0.4, 23 + sq * 0.4), Vector2(-4, 38)])
		leg_r.points = PackedVector2Array([Vector2(0, 8 + sq), Vector2(4 + sq * 0.4, 23 + sq * 0.4), Vector2(4, 38)])
		arm_l.points = PackedVector2Array([Vector2(0, -12 + sq * 0.7), Vector2(-6, -2 + br * 0.5), Vector2(-8, 8 + br)])
		arm_r.points = PackedVector2Array([Vector2(0, -12 + sq * 0.7), Vector2(6, -2 + br * 0.5), Vector2(8, 8 + br)])
		visuals.rotation = lerp(visuals.rotation, 0.0, 12 * delta)
