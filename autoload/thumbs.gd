extends Node
## Renders small pictures off-screen: an icon for every part (for the
## palette, so kids pick by look, not by reading) and gallery thumbnails.

signal updated

var icons := {}
var _vp: SubViewport
var _cam: Camera3D
var _holder: Node3D
var _busy := false


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_vp = SubViewport.new()
	_vp.size = Vector2i(128, 128)
	_vp.transparent_bg = true
	_vp.own_world_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	_vp.add_child(sun)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_vp.add_child(_cam)
	_holder = Node3D.new()
	_vp.add_child(_holder)
	_make_icons.call_deferred()


func icon(part: String) -> Texture2D:
	return icons.get(part)


func _make_icons() -> void:
	for part in Parts.ORDER:
		var img := await render([[0, 0, 0, part, Parts.INFO[part]["icon"], 0]], 128)
		if img != null and not img.is_empty():
			icons[part] = ImageTexture.create_from_image(img)
	updated.emit()


## Renders blocks [x, y, z, part, color, rot] to an Image (null when there is no screen).
func render(blocks: Array, px := 256) -> Image:
	if _vp == null or blocks.is_empty():
		return null
	while _busy:
		await get_tree().process_frame
	_busy = true
	for c in _holder.get_children():
		c.free()
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	for b in blocks:
		var pos := Vector3(float(b[0]), float(b[1]), float(b[2]))
		var n := Parts.build(str(b[3]), str(b[4]))
		n.position = pos
		n.rotation.y = int(b[5]) * PI / 2.0
		_holder.add_child(n)
		lo = lo.min(pos)
		hi = hi.max(pos)
	var center := (lo + hi) / 2.0
	var ext := (hi - lo) + Vector3.ONE
	_cam.size = maxf(ext.length() * 0.95, 1.6)
	_cam.position = center + Vector3(1.0, 0.85, 1.35).normalized() * 30.0
	_cam.look_at(center, Vector3.UP)
	_vp.size = Vector2i(px, px)
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := _vp.get_texture().get_image()
	_busy = false
	return img
