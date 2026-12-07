class_name MascotView
extends SubViewportContainer
## Shows the mascot in its own little 3D stage that can sit anywhere in the UI.
## Emits `tapped` when a child taps or clicks it.

signal tapped

var mascot: Mascot


func _init(min_size := Vector2(260, 300)) -> void:
	custom_minimum_size = min_size
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_2X
	add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#fff8f0")
	env.ambient_light_energy = 0.4
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 25, 0)
	vp.add_child(sun)
	mascot = Mascot.new()
	vp.add_child(mascot)
	var cam := Camera3D.new()
	cam.fov = 34
	vp.add_child(cam)
	cam.position = Vector3(0, 1.15, 4.4)
	cam.rotation.x = -0.06


func _gui_input(event: InputEvent) -> void:
	# Touch screens also send an emulated mouse click, so mouse alone covers both.
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		tapped.emit()
		accept_event()
