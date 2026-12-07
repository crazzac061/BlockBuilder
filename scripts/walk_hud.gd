class_name WalkHud
extends Control
## First-person walking controls over the 3D world.
## Touch: thumb stick (bottom left) walks forward/back and turns; drag anywhere
## else to look around; big Jump button; Done to go back to building.
## Keys: W/S or Up/Down walk, A/D step sideways, Left/Right turn, Space jump, Esc done.

signal done
signal message(text: String)

const STICK_R := 78.0
const DEAD_ZONE := 0.15
const LOOK_SPEED := 0.006
const STEP_EVERY := 0.55

var world: BuildWorld
var walker: Walker
var _stick := Vector2.ZERO      # -1..1, +y = forward, +x = turn right
var _stick_touch := -1
var _look_touch := -1
var _jump_queued := false
var _buttons: Array[Control] = []
var _eye_y := 0.0
var _next_step := STEP_EVERY
var _was_inside := false
var _old_fov := 50.0
var _lamp: OmniLight3D


func setup(p_world: BuildWorld) -> WalkHud:
	world = p_world
	walker = Walker.new(world)
	return self


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var done_btn := UiKit.color_button("Done", Color("#16a34a"), Vector2(150, 70), 30)
	done_btn.pressed.connect(func(): done.emit())
	add_child(done_btn)
	done_btn.position = Vector2(16, 16)
	_buttons.append(done_btn)
	var jump := UiKit.color_button("Jump", Color("#f97316"), Vector2(150, 150), 36)
	jump.button_down.connect(func(): _jump_queued = true)
	add_child(jump)
	jump.anchor_left = 1.0
	jump.anchor_top = 1.0
	jump.anchor_right = 1.0
	jump.anchor_bottom = 1.0
	jump.offset_left = -186
	jump.offset_top = -186
	jump.offset_right = -36
	jump.offset_bottom = -36
	_buttons.append(jump)

	world.set_hover(null, "")
	world.walking = true
	_old_fov = world.cam.fov
	world.cam.fov = 72.0
	# A soft light that travels with you, so rooms with a roof aren't gloomy.
	_lamp = OmniLight3D.new()
	_lamp.light_energy = 1.1
	_lamp.omni_range = 6.0
	_lamp.omni_attenuation = 1.2
	_lamp.light_color = Color("#fff6e8")
	_lamp.light_specular = 0.1
	world.cam.add_child(_lamp)
	walker.start(world.yaw)
	_eye_y = walker.feet.y + Walker.EYE
	_place_camera(0.0)
	message.emit("Walk with the stick. Drag to look around!")
	Game.speak("Walk with the stick. Drag to look around!")


func _exit_tree() -> void:
	if is_instance_valid(_lamp):
		_lamp.queue_free()
	world.walking = false
	world.cam.fov = _old_fov


func stick_center() -> Vector2:
	return Vector2(36 + STICK_R, size.y - 36 - STICK_R)


# ---------------------------------------------------------------- input

func _over_button(pos: Vector2) -> bool:
	for b in _buttons:
		if b.get_global_rect().has_point(pos):
			return true
	return false


func _input(event: InputEvent) -> void:
	# Mouse drags arrive as touches too (emulate_touch_from_mouse), so touch covers both.
	if event is InputEventScreenTouch:
		if event.pressed:
			if _over_button(event.position):
				return
			if _stick_touch < 0 and event.position.distance_to(stick_center()) <= STICK_R * 1.7:
				_stick_touch = event.index
				_set_stick(event.position)
			elif _look_touch < 0:
				_look_touch = event.index
		else:
			if event.index == _stick_touch:
				_stick_touch = -1
				_stick = Vector2.ZERO
				queue_redraw()
			if event.index == _look_touch:
				_look_touch = -1
	elif event is InputEventScreenDrag:
		if event.index == _stick_touch:
			_set_stick(event.position)
		elif event.index == _look_touch:
			look(event.relative)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			done.emit()
		elif event.keycode == KEY_SPACE:
			_jump_queued = true


func _set_stick(pos: Vector2) -> void:
	var v := (pos - stick_center()) / STICK_R
	if v.length() > 1.0:
		v = v.normalized()
	_stick = Vector2(v.x, -v.y)
	queue_redraw()


## Turns the view by a finger/mouse drag (in pixels).
func look(rel: Vector2) -> void:
	walker.yaw -= rel.x * LOOK_SPEED
	walker.pitch = clampf(walker.pitch - rel.y * LOOK_SPEED, -1.1, 1.1)


# ---------------------------------------------------------------- every frame

func _process(delta: float) -> void:
	var fwd := 0.0
	var side := 0.0
	var turn := 0.0
	if _stick.length() > DEAD_ZONE:
		fwd = _stick.y
		turn = _stick.x * 0.85
	if _key(KEY_W) or _key(KEY_UP):
		fwd += 1.0
	if _key(KEY_S) or _key(KEY_DOWN):
		fwd -= 1.0
	if _key(KEY_D):
		side += 1.0
	if _key(KEY_A):
		side -= 1.0
	if _key(KEY_RIGHT):
		turn += 1.0
	if _key(KEY_LEFT):
		turn -= 1.0
	var ev := walker.step(delta, Vector2(side, clampf(fwd, -1.0, 1.0)), clampf(turn, -1.0, 1.0), _jump_queued)
	_jump_queued = false
	match ev:
		"jump":
			Sfx.play("jump")
		"land":
			Sfx.play("land")
		"fell":
			Sfx.play("boing")
			message.emit("Whoops! You fell off the island!")
			_eye_y = walker.feet.y + Walker.EYE
	if walker.walked >= _next_step:
		_next_step = walker.walked + STEP_EVERY
		Sfx.play("step")
	var inside := walker.under_roof()
	if inside and not _was_inside:
		message.emit("You're inside! So cozy!")
	_was_inside = inside
	_place_camera(delta)


func _key(k: Key) -> bool:
	return Input.is_physical_key_pressed(k)


func _place_camera(delta: float) -> void:
	var target := walker.feet.y + Walker.EYE
	# Ease over steps and ramps, but keep up with jumps and falls.
	if absf(target - _eye_y) > 0.7 or not walker.on_floor:
		_eye_y = target
	else:
		_eye_y = lerpf(_eye_y, target, 1.0 - exp(-18.0 * delta))
	var bob := sin(walker.walked * 9.0) * 0.02 if walker.on_floor else 0.0
	world.cam.position = Vector3(walker.feet.x, _eye_y + bob, walker.feet.z)
	world.cam.rotation = Vector3(walker.pitch, walker.yaw, 0.0)


func _draw() -> void:
	var c := stick_center()
	draw_circle(c, STICK_R, Color(1, 1, 1, 0.28))
	draw_arc(c, STICK_R, 0, TAU, 48, Color(1, 1, 1, 0.85), 5.0, true)
	var knob := c + Vector2(_stick.x, -_stick.y) * STICK_R * 0.6
	draw_circle(knob, STICK_R * 0.42, Color(1, 1, 1, 0.92))
	draw_arc(knob, STICK_R * 0.42, 0, TAU, 32, Color(UiKit.INK, 0.35), 3.0, true)
